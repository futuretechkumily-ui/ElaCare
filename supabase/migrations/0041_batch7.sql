-- Batch 7 (Jinu, 2026-12-20):
--  1. New lot -> every cardamom dealer (optionally only within the dealer's
--     own km radius).
--  2. Notification on/off per category (muted categories are never stored).
--  3. GST number compulsory for cardamom dealers; admin verifies it.
--  4. Refer a friend: each referral that signs up gives the referrer 30 days.
--  5. Support chat between any user and the admins (text + attachments).
--  6. A dealer may also use the planter screens ("planter view"), so a
--     dealer can never quote on a lot of their own.

-- ---------------------------------------------------------------------
-- Distance in km between two points (haversine; good enough for lists).
create or replace function km_between(lat1 double precision, lon1 double precision,
  lat2 double precision, lon2 double precision) returns double precision
language sql immutable as $$
  select 2 * 6371 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lon2 - lon1) / 2), 2)))
$$;

-- ---------------------------------------------------------------------
-- 2. Notification settings (kept on the profile; the user edits their own row).
alter table profiles add column if not exists muted_kinds text[] not null default '{}';
-- Dealer: only tell me about new lots within this many km (null = all).
alter table profiles add column if not exists lot_alert_km int
  check (lot_alert_km is null or lot_alert_km between 1 and 500);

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
    when k = 'announcement' then 'news'
    when k like 'price%' then 'prices'
    else null  -- account, payment, GST and support messages are always sent
  end
$$;

create or replace function trg_notification_mute() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_cat text := notify_category(new.kind);
begin
  if v_cat is not null and exists (
    select 1 from profiles where id = new.user_id and v_cat = any(muted_kinds)) then
    return null;  -- muted: do not store, so no bell entry and no push
  end if;
  return new;
end $$;
drop trigger if exists notification_mute on notifications;
create trigger notification_mute before insert on notifications
  for each row execute function trg_notification_mute();

-- ---------------------------------------------------------------------
-- 1. New lot -> dealers. Uses the planter's farm point and the dealer's
-- map point when both are known; a dealer with a radius but no point of
-- their own still gets every lot (better too many than missing one).
create or replace function trg_lot_new_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_lat double precision;
  v_lon double precision;
begin
  if new.status <> 'open' then return null; end if;
  select pp.lat, pp.lon into v_lat, v_lon from planter_point(new.planter_id) pp;
  insert into notifications (user_id, kind, data)
    select b.id, 'lot_new', jsonb_build_object(
      'lot', new.code, 'place', coalesce(new.place, ''),
      'kg', new.quantity_kg, 'grade', coalesce(new.size_grade, ''))
    from profiles b
    where b.role::text = 'buyer' and not b.blocked and b.id <> new.planter_id
      and (b.lot_alert_km is null or v_lat is null or b.lat is null
           or km_between(v_lat, v_lon, b.lat, b.lon) <= b.lot_alert_km);
  return null;
end $$;
revoke all on function trg_lot_new_notify() from public;
drop trigger if exists lot_new_notify on lots;
create trigger lot_new_notify after insert on lots
  for each row execute function trg_lot_new_notify();

-- ---------------------------------------------------------------------
-- 3. GST verification. Kept in its own table so a user cannot mark
-- themselves verified by editing their profile; only the functions write.
create table if not exists business_gst (
  user_id uuid primary key references profiles(id) on delete cascade,
  gstin text not null check (gstin ~ '^[0-9]{2}[A-Z0-9]{13}$'),
  legal_name text,
  status text not null default 'pending'
    check (status in ('pending', 'verified', 'rejected')),
  note text,
  submitted_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by uuid references profiles(id) on delete set null
);
alter table business_gst enable row level security;
drop policy if exists "read own gst" on business_gst;
create policy "read own gst" on business_gst
  for select using (user_id = auth.uid() or is_admin());
grant select on business_gst to authenticated;
grant all on business_gst to service_role;

-- GSTIN check: 2-digit state code, PAN (5 letters, 4 digits, 1 letter),
-- entity number, 'Z', and a base-36 check character.
create or replace function gstin_valid(p text) returns boolean
language plpgsql immutable as $$
declare
  chars constant text := '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  g text := upper(coalesce(p, ''));
  total int := 0;
  v int;
  prod int;
  i int;
  st int;
begin
  if g !~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$' then
    return false;
  end if;
  st := substr(g, 1, 2)::int;
  if not (st between 1 and 38 or st = 97 or st = 99) then return false; end if;
  for i in 1..14 loop
    v := strpos(chars, substr(g, i, 1)) - 1;
    prod := v * (case when i % 2 = 0 then 2 else 1 end);
    total := total + (prod / 36) + (prod % 36);
  end loop;
  return substr(chars, ((36 - (total % 36)) % 36) + 1, 1) = substr(g, 15, 1);
end $$;

create or replace function submit_gstin(p_gstin text, p_name text) returns text
language plpgsql security definer set search_path = public as $$
declare
  g text := upper(regexp_replace(coalesce(p_gstin, ''), '\s', '', 'g'));
  v_old business_gst;
begin
  if auth.uid() is null then raise exception 'sign in first'; end if;
  if not gstin_valid(g) then raise exception 'gst_invalid'; end if;
  if exists (select 1 from business_gst where gstin = g and user_id <> auth.uid()
             and status <> 'rejected') then
    raise exception 'gst_taken';
  end if;
  select * into v_old from business_gst where user_id = auth.uid();
  if v_old.status = 'verified' and v_old.gstin = g then return 'verified'; end if;
  insert into business_gst (user_id, gstin, legal_name, status, note, submitted_at,
      decided_at, decided_by)
    values (auth.uid(), g, nullif(trim(coalesce(p_name, '')), ''), 'pending', null, now(),
      null, null)
    on conflict (user_id) do update set gstin = excluded.gstin,
      legal_name = excluded.legal_name, status = 'pending', note = null,
      submitted_at = now(), decided_at = null, decided_by = null;
  insert into notifications (user_id, kind, data)
    select id, 'gst_new', jsonb_build_object('gstin', g,
      'name', coalesce((select full_name from profiles where id = auth.uid()), ''))
    from profiles where role::text = 'admin' and not blocked;
  return 'pending';
end $$;

create or replace function admin_gst_list(p_status text default 'pending')
returns table (user_id uuid, name text, phone text, role text, gstin text,
  legal_name text, status text, note text, submitted_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return query
    select g.user_id, p.full_name, p.phone, p.role::text, g.gstin, g.legal_name,
      g.status, g.note, g.submitted_at
    from business_gst g join profiles p on p.id = g.user_id
    where p_status is null or g.status = p_status
    order by g.submitted_at;
end $$;

create or replace function admin_decide_gst(p_user uuid, p_ok boolean, p_note text)
returns void
language plpgsql security definer set search_path = public as $$
declare v business_gst;
begin
  if not is_admin() then raise exception 'admin only'; end if;
  update business_gst set status = case when p_ok then 'verified' else 'rejected' end,
      note = nullif(trim(coalesce(p_note, '')), ''), decided_at = now(),
      decided_by = auth.uid()
    where user_id = p_user
    returning * into v;
  if v.user_id is null then return; end if;
  insert into notifications (user_id, kind, data) values (p_user,
    case when p_ok then 'gst_verified' else 'gst_rejected' end,
    jsonb_build_object('gstin', v.gstin, 'note', coalesce(v.note, '')));
end $$;

revoke all on function submit_gstin(text, text) from public, anon;
revoke all on function admin_gst_list(text) from public, anon;
revoke all on function admin_decide_gst(uuid, boolean, text) from public, anon;
grant execute on function submit_gstin(text, text) to authenticated;
grant execute on function admin_gst_list(text) to authenticated;
grant execute on function admin_decide_gst(uuid, boolean, text) to authenticated;
grant execute on function gstin_valid(text) to authenticated;

-- A dealer must have given a GST number (pending or verified) to quote,
-- and nobody can quote on their own lot (dealers may post lots in planter view).
create or replace function trg_quote_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;  -- SQL editor / service role
  if exists (select 1 from lots where id = new.lot_id and planter_id = new.buyer_id) then
    raise exception 'own_lot';
  end if;
  if not exists (select 1 from business_gst where user_id = new.buyer_id
                 and status in ('pending', 'verified')) then
    raise exception 'gst_required';
  end if;
  return new;
end $$;
drop trigger if exists quote_guard on quotes;
create trigger quote_guard before insert on quotes
  for each row execute function trg_quote_guard();

-- ---------------------------------------------------------------------
-- 4. Refer a friend. The code is the first 8 characters of the user id
-- (upper case), so it needs no extra column and never changes.
create table if not exists referrals (
  referred_id uuid primary key references profiles(id) on delete cascade,
  referrer_id uuid not null references profiles(id) on delete cascade,
  bonus_days int not null default 0,
  created_at timestamptz not null default now()
);
alter table referrals enable row level security;
drop policy if exists "read own referrals" on referrals;
create policy "read own referrals" on referrals
  for select using (referrer_id = auth.uid() or referred_id = auth.uid() or is_admin());
grant select on referrals to authenticated;
grant all on referrals to service_role;

create or replace function my_referral_code() returns text
language sql stable security definer set search_path = public as $$
  select upper(left(replace(auth.uid()::text, '-', ''), 8))
$$;

-- Called once by a new user (within 7 days of sign-up) with a friend's code.
create or replace function claim_referral(p_code text) returns text
language plpgsql security definer set search_path = public as $$
declare
  c text := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
  v_ref profiles;
  v_me profiles;
  v_sub subscriptions;
  v_days int := 30;
begin
  select * into v_me from profiles where id = auth.uid();
  if v_me.id is null then raise exception 'no profile'; end if;
  if length(c) <> 8 then raise exception 'ref_bad'; end if;
  if exists (select 1 from referrals where referred_id = v_me.id) then
    raise exception 'ref_used';
  end if;
  if v_me.created_at < now() - interval '7 days' then raise exception 'ref_late'; end if;
  select * into v_ref from profiles
    where upper(left(replace(id::text, '-', ''), 8)) = c and not blocked;
  if v_ref.id is null then raise exception 'ref_bad'; end if;
  if v_ref.id = v_me.id or phone10(v_ref.phone) = phone10(v_me.phone) then
    raise exception 'ref_self';
  end if;
  -- 30 more days on the referrer's plan (paid year if paid, else the trial).
  if plan_price(v_ref.role::text) is not null then
    insert into subscriptions (user_id, trial_ends_at)
      values (v_ref.id, now() + make_interval(days => plan_trial_days(v_ref.role::text)))
      on conflict (user_id) do nothing;
    select * into v_sub from subscriptions where user_id = v_ref.id;
    if v_sub.paid_until is not null and v_sub.paid_until > now() then
      update subscriptions set paid_until = paid_until + make_interval(days => v_days)
        where user_id = v_ref.id;
    else
      update subscriptions
        set trial_ends_at = greatest(trial_ends_at, now()) + make_interval(days => v_days)
        where user_id = v_ref.id;
    end if;
  else
    v_days := 0;
  end if;
  insert into referrals (referred_id, referrer_id, bonus_days)
    values (v_me.id, v_ref.id, v_days);
  insert into notifications (user_id, kind, data) values (v_ref.id, 'referral_joined',
    jsonb_build_object('name', v_me.full_name, 'days', v_days));
  return v_ref.full_name;
end $$;

create or replace function my_referrals() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'code', upper(left(replace(auth.uid()::text, '-', ''), 8)),
    'count', (select count(*) from referrals where referrer_id = auth.uid()),
    'days', coalesce((select sum(bonus_days) from referrals where referrer_id = auth.uid()), 0),
    'claimed', exists (select 1 from referrals where referred_id = auth.uid()))
$$;

revoke all on function claim_referral(text) from public, anon;
revoke all on function my_referrals() from public, anon;
revoke all on function my_referral_code() from public, anon;
grant execute on function claim_referral(text) to authenticated;
grant execute on function my_referrals() to authenticated;
grant execute on function my_referral_code() to authenticated;

-- ---------------------------------------------------------------------
-- 5. Support chat. One conversation per user; admins answer. Phone numbers
-- are never shown, only names. Attachments go in the private bucket
-- support-files, in a folder named after the user's id.
create table if not exists support_threads (
  user_id uuid primary key references profiles(id) on delete cascade,
  status text not null default 'open' check (status in ('open', 'closed')),
  last_at timestamptz not null default now(),
  unread_staff int not null default 0,
  unread_user int not null default 0
);
create table if not exists support_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references support_threads(user_id) on delete cascade,
  from_staff boolean not null default false,
  sender_id uuid references profiles(id) on delete set null,
  sender_name text,
  body text not null default '' check (length(body) <= 4000),
  file_path text,
  file_name text,
  created_at timestamptz not null default now(),
  check (length(trim(body)) > 0 or file_path is not null)
);
create index if not exists support_messages_user_idx on support_messages (user_id, created_at);
alter table support_threads enable row level security;
alter table support_messages enable row level security;
drop policy if exists "own support thread" on support_threads;
create policy "own support thread" on support_threads
  for select using (user_id = auth.uid() or is_admin());
drop policy if exists "own support messages" on support_messages;
create policy "own support messages" on support_messages
  for select using (user_id = auth.uid() or is_admin());
grant select on support_threads, support_messages to authenticated;
grant all on support_threads, support_messages to service_role;

-- First folder of a storage path ('<uid>/file.jpg' -> '<uid>').
create or replace function storage_folder(p text) returns text
language sql immutable as $$ select split_part(coalesce(p, ''), '/', 1) $$;

-- p_user: null for the user themselves; an admin passes the user to answer.
create or replace function support_send(p_body text, p_file_path text default null,
  p_file_name text default null, p_user uuid default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_staff boolean := p_user is not null;
  v_owner uuid := coalesce(p_user, auth.uid());
  v_id uuid;
  v_name text;
begin
  if auth.uid() is null then raise exception 'sign in first'; end if;
  if v_staff and not is_admin() then raise exception 'admin only'; end if;
  if not v_staff and exists (select 1 from profiles where id = auth.uid() and blocked) then
    raise exception 'blocked';
  end if;
  if p_file_path is not null and (storage_folder(p_file_path) is distinct from v_owner::text) then
    raise exception 'bad file';
  end if;
  select full_name into v_name from profiles where id = auth.uid();
  insert into support_threads (user_id) values (v_owner) on conflict (user_id) do nothing;
  insert into support_messages (user_id, from_staff, sender_id, sender_name, body,
      file_path, file_name)
    values (v_owner, v_staff, auth.uid(), v_name, trim(coalesce(p_body, '')),
      p_file_path, p_file_name)
    returning id into v_id;
  update support_threads set last_at = now(), status = 'open',
      unread_staff = case when v_staff then 0 else unread_staff + 1 end,
      unread_user = case when v_staff then unread_user + 1 else 0 end
    where user_id = v_owner;
  if v_staff then
    insert into notifications (user_id, kind, data) values (v_owner, 'support_reply',
      jsonb_build_object('text', left(trim(coalesce(p_body, '')), 120)));
  else
    insert into notifications (user_id, kind, data)
      select id, 'support_new', jsonb_build_object('name', coalesce(v_name, ''),
        'text', left(trim(coalesce(p_body, '')), 120))
      from profiles where role::text = 'admin' and not blocked and id <> auth.uid();
  end if;
  return v_id;
end $$;

create or replace function support_mark_read(p_user uuid default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_user is null then
    update support_threads set unread_user = 0 where user_id = auth.uid();
  elsif is_admin() then
    update support_threads set unread_staff = 0 where user_id = p_user;
  end if;
end $$;

create or replace function admin_support_close(p_user uuid, p_closed boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  update support_threads set status = case when p_closed then 'closed' else 'open' end
    where user_id = p_user;
end $$;

create or replace function admin_support_threads()
returns table (user_id uuid, name text, role text, status text, last_at timestamptz,
  unread int, last_text text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return query
    select t.user_id, p.full_name, p.role::text, t.status, t.last_at, t.unread_staff,
      (select coalesce(nullif(m.body, ''), m.file_name, '') from support_messages m
        where m.user_id = t.user_id order by m.created_at desc limit 1)
    from support_threads t join profiles p on p.id = t.user_id
    order by (t.status = 'open') desc, t.last_at desc;
end $$;

revoke all on function support_send(text, text, text, uuid) from public, anon;
revoke all on function support_mark_read(uuid) from public, anon;
revoke all on function admin_support_close(uuid, boolean) from public, anon;
revoke all on function admin_support_threads() from public, anon;
grant execute on function support_send(text, text, text, uuid) to authenticated;
grant execute on function support_mark_read(uuid) to authenticated;
grant execute on function admin_support_close(uuid, boolean) to authenticated;
grant execute on function admin_support_threads() to authenticated;

insert into storage.buckets (id, name, public)
values ('support-files', 'support-files', false)
on conflict (id) do nothing;
drop policy if exists "support files read" on storage.objects;
create policy "support files read" on storage.objects for select to authenticated
  using (bucket_id = 'support-files'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()
         or public.can_act_for((storage.foldername(name))[1])));
drop policy if exists "support files upload" on storage.objects;
create policy "support files upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'support-files'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()
         or public.can_act_for((storage.foldername(name))[1])));

-- ---------------------------------------------------------------------
-- Planter radius lists: cardamom dealers near a point (names and place
-- only; a dealer's phone still opens only after an accepted quote).
create or replace function nearby_dealers(p_lat double precision, p_lon double precision,
  p_km int default null)
returns table (id uuid, name text, place text, km double precision, gst_verified boolean)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.panchayat,
    case when p.lat is null or p_lat is null then null
         else km_between(p_lat, p_lon, p.lat, p.lon) end as km,
    exists (select 1 from business_gst g where g.user_id = p.id and g.status = 'verified')
  from profiles p
  where p.role::text = 'buyer' and not p.blocked and p.id <> auth.uid()
    and (p_km is null or p.lat is null or p_lat is null
         or km_between(p_lat, p_lon, p.lat, p.lon) <= p_km)
  order by km nulls last, p.full_name
  limit 200
$$;
revoke all on function nearby_dealers(double precision, double precision, int) from public, anon;
grant execute on function nearby_dealers(double precision, double precision, int) to authenticated;

-- ---------------------------------------------------------------------
-- Minimum day wage is ₹570 for all day work (Jinu, 2026-12-20).
update labour_work_types set min_wage = 570 where pay_basis = 'day' and min_wage < 570;
