-- Labour marketplace (report 2026-12-16, built with Jinu's go-ahead):
-- planters post jobs with a wage, worker group leaders (often migrants from
-- Odisha, Bengal, Tamil Nadu) post their group, skills and expected wage.
-- Either side sends an offer, the other side accepts, declines or counters
-- once. An accepted offer becomes a booking; only then do both sides see
-- each other's phone number. ElaCare never handles the wage money.

-- Odia and Bengali for migrant workers. (A new enum value cannot be used in
-- the same transaction, so nothing below uses them.)
alter type app_lang add value if not exists 'or';
alter type app_lang add value if not exists 'bn';

-- Kinds of work. Admin edits names and the minimum daily wage here, so no
-- new APK is needed. Wages are placeholders from the Kerala agriculture
-- minimum (₹490 hard / ₹410 light work, 8 hours); the admin must check the
-- current plantation-sector rate with the district labour office.
create table if not exists labour_work_types (
  code text primary key check (code ~ '^[a-z_]{2,20}$'),
  names jsonb not null default '{}',
  pay_basis text not null default 'day' check (pay_basis in ('day', 'kg', 'contract')),
  min_wage int not null default 0 check (min_wage >= 0),
  sort int not null default 0,
  active boolean not null default true
);

insert into labour_work_types (code, names, pay_basis, min_wage, sort) values
  ('harvest', '{"ml":"ഏലക്ക എടുക്കൽ","ta":"காய் பறிப்பு","hi":"इलायची तुड़ाई","en":"Harvesting","or":"ଅଳେଇଚ ତୋଳା","bn":"এলাচ তোলা"}', 'day', 490, 1),
  ('manure', '{"ml":"മണ്ണിടൽ / വളമിടൽ","ta":"மண் / உரம் இடுதல்","hi":"मिट्टी / खाद डालना","en":"Manuring / earthing up","or":"ମାଟି / ସାର ଦେବା","bn":"মাটি / সার দেওয়া"}', 'day', 490, 2),
  ('shade', '{"ml":"ഷെയ്ഡ് വെട്ട്","ta":"நிழல் மரம் வெட்டுதல்","hi":"छाया पेड़ छँटाई","en":"Shade cutting","or":"ଛାଇ ଗଛ କଟା","bn":"ছায়া গাছ ছাঁটা"}', 'day', 490, 3),
  ('trash', '{"ml":"ചിമ്പ് വൃത്തിയാക്കൽ","ta":"தூர் சுத்தம்","hi":"पौधे की सफ़ाई","en":"Trashing / tiller cleaning","or":"ଗଛ ସଫା","bn":"গাছ পরিষ্কার"}', 'day', 490, 4),
  ('weed', '{"ml":"കളയെടുപ്പ്","ta":"களை எடுத்தல்","hi":"निराई","en":"Weeding","or":"ଘାସ ବଛା","bn":"আগাছা তোলা"}', 'day', 410, 5),
  ('spray', '{"ml":"മരുന്നടി","ta":"மருந்து தெளிப்பு","hi":"दवा छिड़काव","en":"Spraying","or":"ଔଷଧ ସିଞ୍ଚନ","bn":"ওষুধ স্প্রে"}', 'day', 490, 6),
  ('plant', '{"ml":"പുതിയ തൈ നടീൽ","ta":"நடவு","hi":"पौध रोपाई","en":"Planting","or":"ଚାରା ରୋପଣ","bn":"চারা রোপণ"}', 'day', 490, 7),
  ('dryer', '{"ml":"ഡ്രയർ / ഉണക്കൽ","ta":"உலர்த்தி","hi":"ड्रायर / सुखाई","en":"Dryer / curing","or":"ଡ୍ରାୟର / ଶୁଖାଇବା","bn":"ড্রায়ার / শুকানো"}', 'day', 410, 8)
on conflict (code) do nothing;

alter table labour_work_types enable row level security;
drop policy if exists "read work types" on labour_work_types;
create policy "read work types" on labour_work_types
  for select to authenticated using (true);
drop policy if exists "admin edits work types" on labour_work_types;
create policy "admin edits work types" on labour_work_types
  for all to authenticated using (is_admin()) with check (is_admin());

-- One group per leader (an Employee login).
create table if not exists labour_groups (
  id uuid primary key default gen_random_uuid(),
  leader_id uuid not null unique references profiles(id) on delete cascade,
  leader_name text not null default '',
  name text not null check (length(name) between 2 and 60),
  home_state text not null check (home_state in ('kerala', 'tamil_nadu', 'odisha', 'west_bengal', 'assam', 'jharkhand', 'bihar', 'other')),
  languages text[] not null default '{}',
  size int not null check (size between 1 and 500),
  skills text[] not null default '{}',
  expected_wage int not null check (expected_wage between 100 and 5000),
  needs_food boolean not null default false,
  needs_stay boolean not null default false,
  base_place text not null,
  lat double precision,
  lon double precision,
  travel_km int not null default 30 check (travel_km between 1 and 500),
  available_from date,
  available_to date,
  verified_at timestamptz,
  hidden boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (available_to is null or available_from is null or available_to >= available_from)
);

-- Only an admin may verify or hide a group.
create or replace function trg_labour_group_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then
    if tg_op = 'INSERT' then
      new.verified_at := null;
      new.hidden := false;
    else
      new.verified_at := old.verified_at;
      new.hidden := old.hidden;
      -- A changed team list must be checked again.
      if new.size <> old.size or new.name <> old.name then
        new.verified_at := null;
      end if;
    end if;
    select full_name into new.leader_name from profiles where id = new.leader_id;
  end if;
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists labour_group_guard on labour_groups;
create trigger labour_group_guard before insert or update on labour_groups
  for each row execute function trg_labour_group_guard();

-- Team list. Members are adults only (no child labour).
create table if not exists labour_group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references labour_groups(id) on delete cascade,
  name text not null check (length(name) between 2 and 60),
  home_state text,
  adult boolean not null check (adult),
  aadhaar_last4 text check (aadhaar_last4 is null or aadhaar_last4 ~ '^[0-9]{4}$'),
  athidhi_id text,
  created_at timestamptz not null default now()
);
create index if not exists labour_members_group_idx on labour_group_members (group_id);

create table if not exists labour_jobs (
  id uuid primary key default gen_random_uuid(),
  planter_id uuid not null references profiles(id) on delete cascade,
  planter_name text not null default '',
  work_type text not null references labour_work_types(code),
  workers_needed int not null check (workers_needed between 1 and 500),
  start_date date not null,
  days int not null check (days between 1 and 120),
  wage int not null check (wage between 100 and 5000),
  food boolean not null default false,
  stay boolean not null default false,
  transport boolean not null default false,
  place text not null,
  lat double precision,
  lon double precision,
  note text check (note is null or length(note) <= 300),
  status text not null default 'open' check (status in ('open', 'filled', 'closed')),
  created_at timestamptz not null default now()
);
create index if not exists labour_jobs_open_idx on labour_jobs (start_date) where status = 'open';

create table if not exists labour_offers (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references labour_jobs(id) on delete cascade,
  group_id uuid not null references labour_groups(id) on delete cascade,
  from_planter boolean not null,
  wage int not null check (wage between 100 and 5000),
  workers int not null check (workers between 1 and 500),
  counter_wage int check (counter_wage is null or counter_wage between 100 and 5000),
  status text not null default 'sent' check (status in ('sent', 'countered', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (job_id, group_id)
);

create table if not exists labour_bookings (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references labour_jobs(id) on delete cascade,
  group_id uuid not null references labour_groups(id) on delete cascade,
  offer_id uuid unique references labour_offers(id) on delete set null,
  wage int not null,
  workers int not null,
  status text not null default 'booked' check (status in ('booked', 'done', 'cancelled')),
  paid_marked_at timestamptz,
  paid_confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists labour_attendance (
  booking_id uuid not null references labour_bookings(id) on delete cascade,
  day date not null,
  present int not null check (present between 0 and 500),
  primary key (booking_id, day)
);

create table if not exists labour_ratings (
  booking_id uuid not null references labour_bookings(id) on delete cascade,
  rater_id uuid not null references profiles(id) on delete cascade,
  ratee_id uuid not null references profiles(id) on delete cascade,
  stars int not null check (stars between 1 and 5),
  note text check (note is null or length(note) <= 300),
  created_at timestamptz not null default now(),
  primary key (booking_id, rater_id)
);

create table if not exists labour_reports (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid references labour_bookings(id) on delete set null,
  reporter_id uuid not null references profiles(id) on delete cascade,
  target_id uuid references profiles(id) on delete set null,
  reason text not null check (length(reason) between 3 and 500),
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now()
);

-- Helpers -----------------------------------------------------------------

create or replace function labour_my_group() returns uuid
language sql stable security definer set search_path = public as $$
  select id from labour_groups where leader_id = auth.uid();
$$;

-- The caller is the planter of the job or the leader of the group.
create or replace function labour_party(p_job uuid, p_group uuid) returns text
language sql stable security definer set search_path = public as $$
  select case
    when exists (select 1 from labour_jobs where id = p_job and planter_id = auth.uid()) then 'planter'
    when exists (select 1 from labour_groups where id = p_group and leader_id = auth.uid()) then 'leader'
    else null end;
$$;

-- Open jobs a planter may have at once: 1 on trial, 3 with a paid plan.
create or replace function labour_job_limit(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select case when exists (
      select 1 from subscriptions where user_id = p_user and paid_until > now())
    or exists (select 1 from payments where user_id = p_user and status = 'pending')
  then 3 else 1 end;
$$;

-- Job rules: planters only, at or above the minimum wage, plan limit.
create or replace function trg_labour_job_check() returns trigger
language plpgsql security definer set search_path = public as $$
declare wt labour_work_types; open_count int;
begin
  select * into wt from labour_work_types where code = new.work_type;
  if wt.pay_basis = 'day' and new.wage < wt.min_wage then
    raise exception 'below_min_wage' using hint = wt.min_wage::text;
  end if;
  if tg_op = 'INSERT' then
    if not exists (select 1 from profiles where id = new.planter_id
                   and role::text = 'planter' and not blocked) then
      raise exception 'not_a_planter';
    end if;
    select count(*) into open_count from labour_jobs
      where planter_id = new.planter_id and status = 'open';
    if open_count >= labour_job_limit(new.planter_id) then
      raise exception 'job_limit' using hint = labour_job_limit(new.planter_id)::text;
    end if;
    select full_name into new.planter_name from profiles where id = new.planter_id;
  end if;
  return new;
end $$;
drop trigger if exists labour_job_check on labour_jobs;
create trigger labour_job_check before insert or update of wage, work_type on labour_jobs
  for each row execute function trg_labour_job_check();

-- Row Level Security --------------------------------------------------------

alter table labour_groups enable row level security;
alter table labour_group_members enable row level security;
alter table labour_jobs enable row level security;
alter table labour_offers enable row level security;
alter table labour_bookings enable row level security;
alter table labour_attendance enable row level security;
alter table labour_ratings enable row level security;
alter table labour_reports enable row level security;

drop policy if exists "see groups" on labour_groups;
create policy "see groups" on labour_groups for select to authenticated
  using (not hidden or leader_id = auth.uid() or is_admin());
drop policy if exists "leader writes group" on labour_groups;
create policy "leader writes group" on labour_groups for insert to authenticated
  with check (leader_id = auth.uid());
drop policy if exists "leader edits group" on labour_groups;
create policy "leader edits group" on labour_groups for update to authenticated
  using (leader_id = auth.uid() or is_admin())
  with check (leader_id = auth.uid() or is_admin());
drop policy if exists "leader deletes group" on labour_groups;
create policy "leader deletes group" on labour_groups for delete to authenticated
  using (leader_id = auth.uid());

-- Names of the team: the leader, admins, and planters who booked the group.
drop policy if exists "see members" on labour_group_members;
create policy "see members" on labour_group_members for select to authenticated
  using (
    group_id = labour_my_group() or is_admin() or exists (
      select 1 from labour_bookings b join labour_jobs j on j.id = b.job_id
      where b.group_id = labour_group_members.group_id
        and j.planter_id = auth.uid() and b.status <> 'cancelled'));
drop policy if exists "leader writes members" on labour_group_members;
create policy "leader writes members" on labour_group_members for all to authenticated
  using (group_id = labour_my_group()) with check (group_id = labour_my_group());

-- Jobs show the village, never the phone. Everyone signed in can see them.
drop policy if exists "see jobs" on labour_jobs;
create policy "see jobs" on labour_jobs for select to authenticated using (true);
drop policy if exists "planter posts job" on labour_jobs;
create policy "planter posts job" on labour_jobs for insert to authenticated
  with check (planter_id = auth.uid());
drop policy if exists "planter edits job" on labour_jobs;
create policy "planter edits job" on labour_jobs for update to authenticated
  using (planter_id = auth.uid() or is_admin())
  with check (planter_id = auth.uid() or is_admin());

drop policy if exists "parties see offers" on labour_offers;
create policy "parties see offers" on labour_offers for select to authenticated
  using (labour_party(job_id, group_id) is not null or is_admin());

drop policy if exists "parties see bookings" on labour_bookings;
create policy "parties see bookings" on labour_bookings for select to authenticated
  using (labour_party(job_id, group_id) is not null or is_admin());

drop policy if exists "parties see attendance" on labour_attendance;
create policy "parties see attendance" on labour_attendance for select to authenticated
  using (exists (select 1 from labour_bookings b where b.id = booking_id
                 and (labour_party(b.job_id, b.group_id) is not null or is_admin())));
drop policy if exists "planter writes attendance" on labour_attendance;
create policy "planter writes attendance" on labour_attendance for all to authenticated
  using (exists (select 1 from labour_bookings b join labour_jobs j on j.id = b.job_id
                 where b.id = booking_id and j.planter_id = auth.uid()))
  with check (exists (select 1 from labour_bookings b join labour_jobs j on j.id = b.job_id
                 where b.id = booking_id and j.planter_id = auth.uid()));

-- Ratings are read as averages through labour_rating_stats; written by RPC.
drop policy if exists "see own ratings" on labour_ratings;
create policy "see own ratings" on labour_ratings for select to authenticated
  using (rater_id = auth.uid() or ratee_id = auth.uid() or is_admin());

drop policy if exists "file report" on labour_reports;
create policy "file report" on labour_reports for insert to authenticated
  with check (reporter_id = auth.uid());
drop policy if exists "see reports" on labour_reports;
create policy "see reports" on labour_reports for select to authenticated
  using (reporter_id = auth.uid() or is_admin());
drop policy if exists "admin closes reports" on labour_reports;
create policy "admin closes reports" on labour_reports for update to authenticated
  using (is_admin()) with check (is_admin());

-- Average stars per person (planter or leader).
create or replace view labour_rating_stats as
  select ratee_id, round(avg(stars)::numeric, 1) as avg_stars, count(*)::int as ratings
  from labour_ratings group by ratee_id;

-- Actions -------------------------------------------------------------------

-- Send an offer: a planter to a group for their job, or a leader to a job
-- for their group.
create or replace function labour_make_offer(p_job uuid, p_group uuid, p_wage int, p_workers int)
returns uuid language plpgsql security definer set search_path = public as $$
declare who text; j labour_jobs; wt labour_work_types; oid uuid;
begin
  who := labour_party(p_job, p_group);
  if who is null then raise exception 'not_allowed'; end if;
  select * into j from labour_jobs where id = p_job;
  if j.status <> 'open' then raise exception 'job_closed'; end if;
  select * into wt from labour_work_types where code = j.work_type;
  if wt.pay_basis = 'day' and p_wage < wt.min_wage then
    raise exception 'below_min_wage' using hint = wt.min_wage::text;
  end if;
  if exists (select 1 from labour_groups where id = p_group and hidden) then
    raise exception 'not_allowed';
  end if;
  insert into labour_offers (job_id, group_id, from_planter, wage, workers)
  values (p_job, p_group, who = 'planter', p_wage, p_workers)
  on conflict (job_id, group_id) do update
    set from_planter = excluded.from_planter, wage = excluded.wage,
        workers = excluded.workers, counter_wage = null, status = 'sent',
        updated_at = now()
    where labour_offers.status = 'declined'
  returning id into oid;
  if oid is null then raise exception 'offer_exists'; end if;
  return oid;
end $$;

-- Reply to an offer: 'accept', 'decline' or 'counter' (once, by the side
-- that received it). After a counter, the sender accepts or declines.
create or replace function labour_respond_offer(p_offer uuid, p_action text, p_wage int default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare o labour_offers; who text; receiver text; final_wage int; bid uuid;
  booked int; j labour_jobs; wt labour_work_types;
begin
  select * into o from labour_offers where id = p_offer for update;
  if o.id is null then raise exception 'not_found'; end if;
  who := labour_party(o.job_id, o.group_id);
  receiver := case when o.status = 'sent'
                   then case when o.from_planter then 'leader' else 'planter' end
                   when o.status = 'countered'
                   then case when o.from_planter then 'planter' else 'leader' end
              end;
  if receiver is null or who is distinct from receiver then raise exception 'not_allowed'; end if;
  select * into j from labour_jobs where id = o.job_id;
  if p_action = 'decline' then
    update labour_offers set status = 'declined', updated_at = now() where id = p_offer;
    return null;
  elsif p_action = 'counter' then
    if o.status <> 'sent' then raise exception 'one_counter_only'; end if;
    select * into wt from labour_work_types where code = j.work_type;
    if p_wage is null or (wt.pay_basis = 'day' and p_wage < wt.min_wage) then
      raise exception 'below_min_wage' using hint = wt.min_wage::text;
    end if;
    update labour_offers set status = 'countered', counter_wage = p_wage, updated_at = now()
      where id = p_offer;
    return null;
  elsif p_action = 'accept' then
    if j.status <> 'open' then raise exception 'job_closed'; end if;
    final_wage := coalesce(o.counter_wage, o.wage);
    update labour_offers set status = 'accepted', updated_at = now() where id = p_offer;
    insert into labour_bookings (job_id, group_id, offer_id, wage, workers)
      values (o.job_id, o.group_id, o.id, final_wage, o.workers) returning id into bid;
    select coalesce(sum(workers), 0) into booked from labour_bookings
      where job_id = o.job_id and status <> 'cancelled';
    if booked >= j.workers_needed then
      update labour_jobs set status = 'filled' where id = o.job_id;
    end if;
    return bid;
  end if;
  raise exception 'bad_action';
end $$;

-- Booking steps: planter marks paid / done / cancelled, leader confirms pay.
create or replace function labour_booking_step(p_booking uuid, p_step text)
returns void language plpgsql security definer set search_path = public as $$
declare b labour_bookings; who text;
begin
  select * into b from labour_bookings where id = p_booking;
  who := labour_party(b.job_id, b.group_id);
  if who is null then raise exception 'not_allowed'; end if;
  if p_step = 'paid' and who = 'planter' then
    update labour_bookings set paid_marked_at = now(), status = 'done' where id = p_booking;
  elsif p_step = 'received' and who = 'leader' then
    update labour_bookings set paid_confirmed_at = now() where id = p_booking;
  elsif p_step = 'cancel' and b.status = 'booked' then
    update labour_bookings set status = 'cancelled' where id = p_booking;
    update labour_jobs set status = 'open' where id = b.job_id and status = 'filled';
  else
    raise exception 'not_allowed';
  end if;
end $$;

-- Rate the other side of a finished booking.
create or replace function labour_rate(p_booking uuid, p_stars int, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare b labour_bookings; who text; other uuid;
begin
  select * into b from labour_bookings where id = p_booking;
  who := labour_party(b.job_id, b.group_id);
  if who is null or b.status <> 'done' then raise exception 'not_allowed'; end if;
  if who = 'planter' then
    select leader_id into other from labour_groups where id = b.group_id;
  else
    select planter_id into other from labour_jobs where id = b.job_id;
  end if;
  insert into labour_ratings (booking_id, rater_id, ratee_id, stars, note)
  values (p_booking, auth.uid(), other, p_stars, p_note)
  on conflict (booking_id, rater_id) do update set stars = excluded.stars, note = excluded.note;
end $$;

-- The other side's name and phone, only for a live or finished booking.
create or replace function labour_contact(p_booking uuid)
returns table (name text, phone text)
language sql stable security definer set search_path = public as $$
  select p.full_name, p.phone
  from labour_bookings b
  join labour_jobs j on j.id = b.job_id
  join labour_groups g on g.id = b.group_id
  join profiles p on p.id = case when auth.uid() = j.planter_id then g.leader_id else j.planter_id end
  where b.id = p_booking and b.status <> 'cancelled'
    and auth.uid() in (j.planter_id, g.leader_id);
$$;

create or replace function admin_verify_labour_group(p_group uuid, p_verified boolean, p_hidden boolean default false)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not_allowed'; end if;
  update labour_groups
    set verified_at = case when p_verified then now() else null end, hidden = p_hidden
    where id = p_group;
end $$;

-- Notifications ---------------------------------------------------------------

create or replace function trg_labour_offer_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare j labour_jobs; g labour_groups; wname text; target uuid; k text; w int;
begin
  select * into j from labour_jobs where id = new.job_id;
  select * into g from labour_groups where id = new.group_id;
  select names->>'en' into wname from labour_work_types where code = j.work_type;
  if tg_op = 'INSERT' or (new.status = 'sent' and old.status = 'declined') then
    k := 'labour_offer';
    target := case when new.from_planter then g.leader_id else j.planter_id end;
    w := new.wage;
  elsif new.status = 'countered' and old.status <> 'countered' then
    k := 'labour_counter';
    target := case when new.from_planter then j.planter_id else g.leader_id end;
    w := new.counter_wage;
  elsif new.status in ('accepted', 'declined') and old.status <> new.status then
    k := 'labour_' || new.status;
    -- Tell whoever did not make the decision.
    target := case when auth.uid() = j.planter_id then g.leader_id else j.planter_id end;
    w := coalesce(new.counter_wage, new.wage);
  else
    return new;
  end if;
  perform notify(target, k, jsonb_build_object(
    'work', j.work_type, 'group', g.name, 'planter', j.planter_name,
    'place', j.place, 'workers', new.workers, 'price', w));
  return new;
end $$;
drop trigger if exists labour_offer_notify on labour_offers;
create trigger labour_offer_notify after insert or update of status on labour_offers
  for each row execute function trg_labour_offer_notify();

create or replace function trg_labour_paid_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare g labour_groups; j labour_jobs;
begin
  if new.paid_marked_at is not null and old.paid_marked_at is null then
    select * into g from labour_groups where id = new.group_id;
    select * into j from labour_jobs where id = new.job_id;
    perform notify(g.leader_id, 'labour_paid', jsonb_build_object(
      'planter', j.planter_name, 'place', j.place, 'price', new.wage));
  end if;
  return new;
end $$;
drop trigger if exists labour_paid_notify on labour_bookings;
create trigger labour_paid_notify after update of paid_marked_at on labour_bookings
  for each row execute function trg_labour_paid_notify();

-- Grants (Supabase no longer grants new objects automatically) -------------

grant select, insert, update, delete on labour_work_types, labour_groups,
  labour_group_members, labour_jobs, labour_offers, labour_bookings,
  labour_attendance, labour_ratings, labour_reports
  to authenticated, service_role;
grant select on labour_rating_stats to authenticated, service_role;

revoke all on function labour_my_group(), labour_party(uuid, uuid),
  labour_job_limit(uuid), labour_make_offer(uuid, uuid, int, int),
  labour_respond_offer(uuid, text, int), labour_booking_step(uuid, text),
  labour_rate(uuid, int, text), labour_contact(uuid),
  admin_verify_labour_group(uuid, boolean, boolean) from public, anon;
grant execute on function labour_my_group(), labour_party(uuid, uuid),
  labour_job_limit(uuid), labour_make_offer(uuid, uuid, int, int),
  labour_respond_offer(uuid, text, int), labour_booking_step(uuid, text),
  labour_rate(uuid, int, text), labour_contact(uuid),
  admin_verify_labour_group(uuid, boolean, boolean) to authenticated, service_role;
