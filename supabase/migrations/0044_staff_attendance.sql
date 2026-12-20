-- Batch 9A: agri-store staff attendance.
-- Owner (store_owner) adds branches (GPS point + radius) and staff (by phone).
-- Staff sign in with their own number (any self-signup role, usually
-- "worker"), punch in/out with a selfie inside the branch circle. The owner
-- sees the day board, fixes the month calendar, approves leave, posts
-- notices and gets a push on each punch. Location is read only at punch time.

-- Last 10 digits of the signed-in user's phone.
create or replace function my_phone10() returns text
language sql stable security definer set search_path = public as $$
  select phone10(phone) from profiles where id = auth.uid()
$$;
revoke all on function my_phone10() from public, anon;
grant execute on function my_phone10() to authenticated;

create or replace function is_store_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles
    where id = auth.uid() and role::text = 'store_owner' and not blocked)
$$;
revoke all on function is_store_owner() from public, anon;
grant execute on function is_store_owner() to authenticated;

-- Metres between two GPS points (haversine).
create or replace function geo_metres(lat1 double precision, lon1 double precision,
  lat2 double precision, lon2 double precision) returns double precision
language sql immutable as $$
  select 2 * 6371000 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lon2 - lon1) / 2), 2)))
$$;

-- ---------------------------------------------------------------- branches
create table if not exists store_branches (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 60),
  lat double precision not null check (lat between -90 and 90),
  lon double precision not null check (lon between -180 and 180),
  radius_m int not null default 100 check (radius_m between 30 and 1000),
  created_at timestamptz not null default now()
);
create index if not exists store_branches_owner on store_branches (owner_id);
alter table store_branches enable row level security;
drop policy if exists "owner branches" on store_branches;
create policy "owner branches" on store_branches for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid() and is_store_owner());

-- ------------------------------------------------------------------- staff
create table if not exists store_staff (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  branch_id uuid references store_branches(id) on delete set null,
  name text not null check (length(trim(name)) between 1 and 60),
  phone text not null check (phone ~ '^[6-9][0-9]{9}$'),
  shift_start time not null default '09:00',
  shift_end time not null default '18:00',
  late_after_min int not null default 10 check (late_after_min between 0 and 180),
  half_day_hours numeric(4,2) not null default 4 check (half_day_hours between 1 and 12),
  -- 1 = Monday ... 7 = Sunday (Dart DateTime.weekday); null = no weekly off.
  weekly_off smallint check (weekly_off between 1 and 7),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (owner_id, phone)
);
create index if not exists store_staff_phone on store_staff (phone);
alter table store_staff enable row level security;
drop policy if exists "owner staff" on store_staff;
create policy "owner staff" on store_staff for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid() and is_store_owner());

-- Limits, and a branch must belong to the same owner.
create or replace function trg_store_staff_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.phone := phone10(new.phone);
  if tg_op = 'UPDATE' then new.owner_id := old.owner_id; end if;
  if new.branch_id is not null and not exists (select 1 from store_branches b
      where b.id = new.branch_id and b.owner_id = new.owner_id) then
    raise exception 'bad_branch';
  end if;
  if tg_op = 'INSERT' and (select count(*) from store_staff
      where owner_id = new.owner_id) >= 100 then
    raise exception 'staff_limit';
  end if;
  if new.phone = (select phone10(phone) from profiles where id = new.owner_id) then
    raise exception 'own_phone';
  end if;
  return new;
end $$;
drop trigger if exists store_staff_guard on store_staff;
create trigger store_staff_guard before insert or update on store_staff
  for each row execute function trg_store_staff_guard();

create or replace function trg_branch_limit() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from store_branches where owner_id = new.owner_id) >= 20 then
    raise exception 'branch_limit';
  end if;
  return new;
end $$;
drop trigger if exists branch_limit on store_branches;
create trigger branch_limit before insert on store_branches
  for each row execute function trg_branch_limit();

-- Is this staff row mine (the signed-in phone)?
create or replace function is_my_staff_row(p_staff uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from store_staff s
    where s.id = p_staff and s.phone = my_phone10())
$$;
revoke all on function is_my_staff_row(uuid) from public, anon;
grant execute on function is_my_staff_row(uuid) to authenticated;

-- Same, for a storage folder name (text, so other buckets never fail a cast).
create or replace function is_my_staff_folder(p_folder text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from store_staff s
    where s.id::text = p_folder and s.phone = my_phone10())
$$;
revoke all on function is_my_staff_folder(text) from public, anon;
grant execute on function is_my_staff_folder(text) to authenticated;

-- Profile of a staff member (by phone), for notifications.
create or replace function staff_user(p_phone text) returns uuid
language sql stable security definer set search_path = public as $$
  select id from profiles where phone10(phone) = p_phone and not blocked
  order by created_at limit 1
$$;
revoke all on function staff_user(text) from public, anon, authenticated;

-- Stores where I work (as staff), with the branch to punch at.
create or replace function my_staff_jobs()
returns table (staff_id uuid, owner_id uuid, store_name text, staff_name text,
  branch_id uuid, branch_name text, lat double precision, lon double precision,
  radius_m int, shift_start time, shift_end time, late_after_min int,
  half_day_hours numeric, weekly_off smallint)
language sql stable security definer set search_path = public as $$
  select s.id, s.owner_id,
         coalesce((select st.name from stores st where st.owner_id = s.owner_id
                   order by st.created_at limit 1), p.full_name),
         s.name, b.id, b.name, b.lat, b.lon, b.radius_m,
         s.shift_start, s.shift_end, s.late_after_min, s.half_day_hours, s.weekly_off
  from store_staff s
  join profiles p on p.id = s.owner_id
  left join store_branches b on b.id = s.branch_id
  where s.phone = my_phone10() and s.active and not p.blocked
  order by s.created_at
$$;
revoke all on function my_staff_jobs() from public, anon;
grant execute on function my_staff_jobs() to authenticated;

-- ----------------------------------------------------------------- punches
create table if not exists staff_punches (
  id uuid primary key default gen_random_uuid(),
  seq bigint generated always as identity,
  staff_id uuid not null references store_staff(id) on delete cascade,
  owner_id uuid not null references profiles(id) on delete cascade,
  branch_id uuid references store_branches(id) on delete set null,
  kind text not null check (kind in ('in', 'out')),
  at timestamptz not null default now(),
  day date not null default (now() at time zone 'Asia/Kolkata')::date,
  lat double precision,
  lon double precision,
  distance_m int,
  selfie_path text,
  late boolean not null default false,
  by_owner boolean not null default false,
  note text check (note is null or length(note) <= 200)
);
create index if not exists staff_punches_staff_day on staff_punches (staff_id, day);
create index if not exists staff_punches_owner_day on staff_punches (owner_id, day);
alter table staff_punches enable row level security;
drop policy if exists "owner reads punches" on staff_punches;
create policy "owner reads punches" on staff_punches for select to authenticated
  using (owner_id = auth.uid());
drop policy if exists "owner deletes punches" on staff_punches;
create policy "owner deletes punches" on staff_punches for delete to authenticated
  using (owner_id = auth.uid());
drop policy if exists "staff reads own punches" on staff_punches;
create policy "staff reads own punches" on staff_punches for select to authenticated
  using (is_my_staff_row(staff_id));
-- No insert policy: punches go through punch() below.

-- Staff punch in / out. p_accuracy is the phone's GPS accuracy in metres
-- (up to 50 m of it is forgiven).
create or replace function punch(p_staff uuid, p_kind text, p_lat double precision,
  p_lon double precision, p_accuracy double precision, p_selfie text)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  s store_staff;
  b store_branches;
  v_dist double precision;
  v_day date := (now() at time zone 'Asia/Kolkata')::date;
  v_time time := (now() at time zone 'Asia/Kolkata')::time;
  v_last text;
  v_n int;
  v_late boolean := false;
  v_first_in boolean;
begin
  select * into s from store_staff where id = p_staff and active;
  if s.id is null or s.phone is distinct from my_phone10() then
    raise exception 'not_staff';
  end if;
  if p_kind not in ('in', 'out') then raise exception 'bad_kind'; end if;
  select * into b from store_branches where id = s.branch_id;
  if b.id is null then raise exception 'no_branch'; end if;
  if p_lat is null or p_lon is null then raise exception 'no_location'; end if;
  if p_selfie is null or position(p_staff::text || '/' in p_selfie) <> 1 then
    raise exception 'selfie_needed';
  end if;
  v_dist := geo_metres(b.lat, b.lon, p_lat, p_lon);
  if v_dist - least(greatest(coalesce(p_accuracy, 0), 0), 50) > b.radius_m then
    raise exception 'too_far %', round(v_dist)::int;
  end if;
  select kind into v_last from staff_punches
    where staff_id = s.id and day = v_day order by at desc, seq desc limit 1;
  if p_kind = 'in' and v_last = 'in' then raise exception 'already_in'; end if;
  if p_kind = 'out' and v_last is distinct from 'in' then raise exception 'not_in'; end if;
  select count(*) into v_n from staff_punches where staff_id = s.id and day = v_day;
  if v_n >= 12 then raise exception 'punch_limit'; end if;
  v_first_in := p_kind = 'in' and v_last is null;
  if v_first_in and v_time > s.shift_start + make_interval(mins => s.late_after_min) then
    v_late := true;
  end if;
  insert into staff_punches (staff_id, owner_id, branch_id, kind, at, day, lat, lon,
      distance_m, selfie_path, late)
    values (s.id, s.owner_id, b.id, p_kind, clock_timestamp(), v_day, p_lat, p_lon,
      round(v_dist)::int, p_selfie, v_late);
  insert into notifications (user_id, kind, data)
    values (s.owner_id,
      case when p_kind = 'out' then 'staff_out' when v_late then 'staff_late' else 'staff_in' end,
      jsonb_build_object('name', s.name, 'time', to_char(v_time, 'HH24:MI'),
        'branch', b.name, 'staff', s.id));
  return jsonb_build_object('late', v_late, 'distance', round(v_dist)::int,
    'time', to_char(v_time, 'HH24:MI'));
end $$;
revoke all on function punch(uuid, text, double precision, double precision,
  double precision, text) from public, anon;
grant execute on function punch(uuid, text, double precision, double precision,
  double precision, text) to authenticated;

-- Owner adds a missed punch by hand (no selfie, marked "by owner").
create or replace function owner_add_punch(p_staff uuid, p_kind text, p_at timestamptz,
  p_note text default null)
returns void
language plpgsql security definer set search_path = public as $$
declare s store_staff;
begin
  select * into s from store_staff where id = p_staff and owner_id = auth.uid();
  if s.id is null then raise exception 'not_owner'; end if;
  if p_kind not in ('in', 'out') then raise exception 'bad_kind'; end if;
  if p_at > now() + interval '5 minutes' then raise exception 'future'; end if;
  insert into staff_punches (staff_id, owner_id, branch_id, kind, at, day, by_owner, note)
    values (s.id, s.owner_id, s.branch_id, p_kind, p_at,
      (p_at at time zone 'Asia/Kolkata')::date, true, left(p_note, 200));
end $$;
revoke all on function owner_add_punch(uuid, text, timestamptz, text) from public, anon;
grant execute on function owner_add_punch(uuid, text, timestamptz, text) to authenticated;

-- -------------------------------------------------------- calendar marks
-- The owner's correction for one day; wins over punches.
create table if not exists staff_day_marks (
  staff_id uuid not null references store_staff(id) on delete cascade,
  day date not null,
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  status text not null check (status in ('present', 'half', 'absent', 'leave', 'off')),
  note text check (note is null or length(note) <= 200),
  updated_at timestamptz not null default now(),
  primary key (staff_id, day)
);
alter table staff_day_marks enable row level security;
drop policy if exists "owner marks" on staff_day_marks;
create policy "owner marks" on staff_day_marks for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid() and exists (select 1 from store_staff s
    where s.id = staff_id and s.owner_id = auth.uid()));
drop policy if exists "staff reads own marks" on staff_day_marks;
create policy "staff reads own marks" on staff_day_marks for select to authenticated
  using (is_my_staff_row(staff_id));

-- ------------------------------------------------------------------ leave
create table if not exists staff_leaves (
  id uuid primary key default gen_random_uuid(),
  staff_id uuid not null references store_staff(id) on delete cascade,
  owner_id uuid not null references profiles(id) on delete cascade,
  from_day date not null,
  to_day date not null,
  kind text not null default 'casual' check (kind in ('casual', 'sick', 'other')),
  reason text check (reason is null or length(reason) <= 300),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  owner_note text check (owner_note is null or length(owner_note) <= 200),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  check (to_day >= from_day and to_day - from_day <= 30)
);
create index if not exists staff_leaves_owner on staff_leaves (owner_id, status);
alter table staff_leaves enable row level security;
drop policy if exists "owner reads leaves" on staff_leaves;
create policy "owner reads leaves" on staff_leaves for select to authenticated
  using (owner_id = auth.uid());
drop policy if exists "staff reads own leaves" on staff_leaves;
create policy "staff reads own leaves" on staff_leaves for select to authenticated
  using (is_my_staff_row(staff_id));

create or replace function request_leave(p_staff uuid, p_from date, p_to date,
  p_kind text, p_reason text)
returns uuid
language plpgsql security definer set search_path = public as $$
declare s store_staff; v_id uuid;
begin
  select * into s from store_staff where id = p_staff and active;
  if s.id is null or s.phone is distinct from my_phone10() then
    raise exception 'not_staff';
  end if;
  if p_to < p_from or p_to - p_from > 30 then raise exception 'bad_days'; end if;
  if p_from < (now() at time zone 'Asia/Kolkata')::date - 7 then raise exception 'bad_days'; end if;
  if (select count(*) from staff_leaves where staff_id = s.id and status = 'pending') >= 5 then
    raise exception 'leave_limit';
  end if;
  insert into staff_leaves (staff_id, owner_id, from_day, to_day, kind, reason)
    values (s.id, s.owner_id, p_from, p_to, coalesce(p_kind, 'casual'),
      nullif(left(trim(coalesce(p_reason, '')), 300), ''))
    returning id into v_id;
  insert into notifications (user_id, kind, data)
    values (s.owner_id, 'staff_leave_new', jsonb_build_object(
      'name', s.name, 'from', to_char(p_from, 'DD/MM'), 'to', to_char(p_to, 'DD/MM'),
      'staff', s.id));
  return v_id;
end $$;
revoke all on function request_leave(uuid, date, date, text, text) from public, anon;
grant execute on function request_leave(uuid, date, date, text, text) to authenticated;

create or replace function decide_leave(p_id uuid, p_ok boolean, p_note text default null)
returns void
language plpgsql security definer set search_path = public as $$
declare l staff_leaves; s store_staff; v_user uuid;
begin
  select * into l from staff_leaves where id = p_id and owner_id = auth.uid();
  if l.id is null then raise exception 'not_owner'; end if;
  update staff_leaves set status = case when p_ok then 'approved' else 'rejected' end,
    owner_note = nullif(left(trim(coalesce(p_note, '')), 200), ''), decided_at = now()
    where id = p_id;
  select * into s from store_staff where id = l.staff_id;
  v_user := staff_user(s.phone);
  if v_user is not null then
    insert into notifications (user_id, kind, data)
      values (v_user, case when p_ok then 'staff_leave_ok' else 'staff_leave_no' end,
        jsonb_build_object('from', to_char(l.from_day, 'DD/MM'),
          'to', to_char(l.to_day, 'DD/MM')));
  end if;
end $$;
revoke all on function decide_leave(uuid, boolean, text) from public, anon;
grant execute on function decide_leave(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------- notices
create table if not exists staff_notices (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  branch_id uuid references store_branches(id) on delete cascade,
  body text not null check (length(trim(body)) between 1 and 500),
  created_at timestamptz not null default now()
);
create index if not exists staff_notices_owner on staff_notices (owner_id, created_at desc);
alter table staff_notices enable row level security;
drop policy if exists "owner notices" on staff_notices;
create policy "owner notices" on staff_notices for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid() and is_store_owner()
    and (branch_id is null or exists (select 1 from store_branches b
      where b.id = branch_id and b.owner_id = auth.uid())));
drop policy if exists "staff read notices" on staff_notices;
create policy "staff read notices" on staff_notices for select to authenticated
  using (exists (select 1 from store_staff s
    where s.owner_id = staff_notices.owner_id and s.active
      and s.phone = my_phone10()
      and (staff_notices.branch_id is null or staff_notices.branch_id = s.branch_id)));

create or replace function trg_staff_notice_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record; v_store text;
begin
  select coalesce((select st.name from stores st where st.owner_id = new.owner_id
                   order by st.created_at limit 1), p.full_name)
    into v_store from profiles p where p.id = new.owner_id;
  for r in select distinct staff_user(s.phone) as uid from store_staff s
      where s.owner_id = new.owner_id and s.active
        and (new.branch_id is null or s.branch_id = new.branch_id) loop
    if r.uid is not null then
      insert into notifications (user_id, kind, data)
        values (r.uid, 'staff_notice', jsonb_build_object(
          'store', v_store, 'text', left(new.body, 120)));
    end if;
  end loop;
  return new;
end $$;
drop trigger if exists staff_notice_notify on staff_notices;
create trigger staff_notice_notify after insert on staff_notices
  for each row execute function trg_staff_notice_notify();

-- --------------------------------------------------------------- selfies
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('staff-selfies', 'staff-selfies', false, 2097152,
  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Path: <staff_id>/<file>. Staff upload into their own folder; the owner
-- and the staff member can read.
drop policy if exists "staff upload selfies" on storage.objects;
create policy "staff upload selfies" on storage.objects for insert to authenticated
  with check (bucket_id = 'staff-selfies'
    and is_my_staff_folder((storage.foldername(name))[1]));
drop policy if exists "read staff selfies" on storage.objects;
create policy "read staff selfies" on storage.objects for select to authenticated
  using (bucket_id = 'staff-selfies' and (
    is_my_staff_folder((storage.foldername(name))[1])
    or exists (select 1 from store_staff s
      where s.id::text = (storage.foldername(objects.name))[1]
        and s.owner_id = auth.uid())));

-- ------------------------------------------------------ notify categories
create or replace function notify_category(k text) returns text
language sql immutable as $$
  select case
    when k in ('lot_new') then 'lots'
    when k like 'quote%' or k in ('lot_sold_price', 'lot_closing', 'lot_auto_closed') then 'deals'
    when k like 'booking%' or k like 'group%' then 'store'
    when k like 'labour%' then 'labour'
    when k like 'dryer%' then 'dryer'
    when k in ('task_new', 'worker_reply') then 'workers'
    when k in ('advisor_reply', 'case_new') then 'advisor'
    when k in ('announcement', 'post_new') then 'news'
    when k like 'price%' then 'prices'
    when k = 'todo_today' then 'todo'
    when k = 'weather_alert' then 'weather'
    when k like 'staff%' then 'staff'
    else null  -- account, payment, GST, support and complaint messages always come
  end
$$;
