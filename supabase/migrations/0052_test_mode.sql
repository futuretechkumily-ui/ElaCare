-- Admin test mode (Jinu, 2026-12-25): the admin opens the app as a test
-- account of any role, to check that each role and plan gets its features.
--
-- 1. profiles.is_test. Test accounts are made by the Edge Function
--    test-accounts (phones +91 50000000xx, which no SIM has); only an admin
--    or the service role can set the flag.
-- 2. The admin opens a test account with the family-helper header x-act-as
--    (0040): can_act_for() now also lets an admin act for a test account,
--    never for a real one. Every RLS rule and plan limit then applies as for
--    that account. Each open is logged.
-- 3. Test accounts and real accounts do not see each other's lots, stores,
--    dryers, jobs, groups, posts, questions or group orders, and a test
--    account's actions never notify a real account.
-- 4. The admin sets a test account's plan: trial, paid or expired.
-- 5. A checklist per role (test_checks) for what was tried.

alter table profiles add column if not exists is_test boolean not null default false;
create index if not exists profiles_test on profiles (role) where is_test;

-- Only an admin (or the service role) may set or clear the flag.
create or replace function trg_profile_test_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    if new.is_test and not is_admin() then new.is_test := false; end if;
  elsif new.is_test is distinct from old.is_test and not is_admin() then
    raise exception 'Only an admin can mark a test account';
  end if;
  return new;
end $$;
drop trigger if exists profile_test_guard on profiles;
create trigger profile_test_guard before insert or update on profiles
  for each row execute function trg_profile_test_guard();

create or replace function is_test_account(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_test from profiles where id = p), false)
$$;

-- True when the caller may see a row owned by p_owner: same world (test or
-- real), their own row, or an admin who is not acting for a test account.
create or replace function same_world(p_owner uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select p_owner is null
      or p_owner = auth.uid()
      or is_test_account(p_owner) = is_test_account(auth.uid())
      or is_admin()
$$;

-- A real admin or officer (their notices reach everyone).
create or replace function is_official(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles a where a.id = p
                   and a.role::text in ('admin', 'officer') and not a.is_test)
$$;

revoke all on function is_test_account(uuid), same_world(uuid), is_official(uuid)
  from public, anon;
grant execute on function is_test_account(uuid), same_world(uuid), is_official(uuid)
  to authenticated, service_role;

-- 2. Acting -----------------------------------------------------------------
-- As in 0043, plus: an admin (the real signed-in user) may act for a test
-- account that is not an admin.
create or replace function can_act_for(p_owner text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare
  me_phone text;
begin
  if p_owner is null or p_owner !~ '^[0-9a-f-]{36}$' then return false; end if;
  if exists (select 1 from profiles me where me.id = real_uid()
               and me.role::text = 'admin' and not coalesce(me.blocked, false))
     and exists (select 1 from profiles t where t.id = p_owner::uuid
               and t.is_test and t.role::text <> 'admin') then
    return true;
  end if;
  select phone10(phone) into me_phone from auth.users where id = real_uid();
  if me_phone is null or me_phone = '' then return false; end if;
  return exists (
    select 1 from account_helpers h join profiles p on p.id = h.owner_id
     where h.owner_id = p_owner::uuid
       and h.helper_phone = me_phone
       and p.role::text not in ('advisor', 'admin', 'officer')
       and not coalesce(p.blocked, false)
  );
end $$;

create table if not exists test_mode_log (
  id bigint generated always as identity primary key,
  admin_id uuid not null references profiles(id) on delete cascade,
  account_id uuid not null references profiles(id) on delete cascade,
  action text not null check (length(action) <= 40),
  at timestamptz not null default now()
);
alter table test_mode_log enable row level security;
drop policy if exists "admin reads test log" on test_mode_log;
create policy "admin reads test log" on test_mode_log for select to authenticated
  using (is_admin());
grant select on test_mode_log to authenticated;
grant all on test_mode_log to service_role;

-- Test accounts with their plan, for the admin's Test mode screen.
create or replace function admin_test_accounts()
returns table (id uuid, name text, phone text, role text,
  trial_ends_at timestamptz, paid_until timestamptz, has_plan boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return query
    select p.id, p.full_name, p.phone, p.role::text, s.trial_ends_at, s.paid_until,
           plan_price(p.role::text) is not null
      from profiles p left join subscriptions s on s.user_id = p.id
     where p.is_test
     order by p.role::text, p.full_name;
end $$;

create or replace function admin_test_log(p_user uuid, p_action text)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if not is_test_account(p_user) then raise exception 'not a test account'; end if;
  insert into test_mode_log (admin_id, account_id, action)
  values (auth.uid(), p_user, left(coalesce(p_action, 'open'), 40));
end $$;

-- 4. Plan of a test account: 'trial' (30 days left), 'paid' (a year),
-- 'expired' (trial over, not paid).
create or replace function admin_set_test_plan(p_user uuid, p_state text)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if not is_test_account(p_user) then raise exception 'not a test account'; end if;
  if p_state not in ('trial', 'paid', 'expired') then raise exception 'bad plan state'; end if;
  insert into subscriptions (user_id, trial_ends_at, paid_until)
  values (p_user,
    case when p_state = 'expired' then now() - interval '1 day' else now() + interval '30 days' end,
    case when p_state = 'paid' then now() + interval '365 days' end)
  on conflict (user_id) do update
    set trial_ends_at = excluded.trial_ends_at, paid_until = excluded.paid_until;
  insert into test_mode_log (admin_id, account_id, action)
  values (auth.uid(), p_user, 'plan:' || p_state);
end $$;

revoke all on function admin_test_accounts(), admin_test_log(uuid, text),
  admin_set_test_plan(uuid, text) from public, anon;
grant execute on function admin_test_accounts(), admin_test_log(uuid, text),
  admin_set_test_plan(uuid, text) to authenticated, service_role;

-- 3. Separate worlds ----------------------------------------------------------
-- Restrictive: added to every existing read rule of these tables.
drop policy if exists "test sandbox" on lots;
create policy "test sandbox" on lots as restrictive for select to authenticated
  using (same_world(planter_id));
drop policy if exists "test sandbox" on stores;
create policy "test sandbox" on stores as restrictive for select to authenticated
  using (same_world(owner_id));
drop policy if exists "test sandbox" on store_products;
create policy "test sandbox" on store_products as restrictive for select to authenticated
  using (same_world((select s.owner_id from stores s where s.id = store_id)));
drop policy if exists "test sandbox" on dryers;
create policy "test sandbox" on dryers as restrictive for select to authenticated
  using (same_world(owner_id));
drop policy if exists "test sandbox" on labour_jobs;
create policy "test sandbox" on labour_jobs as restrictive for select to authenticated
  using (same_world(planter_id));
drop policy if exists "test sandbox" on labour_groups;
create policy "test sandbox" on labour_groups as restrictive for select to authenticated
  using (same_world(leader_id));
drop policy if exists "test sandbox" on advisory_cases;
create policy "test sandbox" on advisory_cases as restrictive for select to authenticated
  using (same_world(planter_id));
drop policy if exists "test sandbox" on group_orders;
create policy "test sandbox" on group_orders as restrictive for select to authenticated
  using (same_world(creator_id));
-- Notices from real admins and officers reach test accounts too.
drop policy if exists "test sandbox" on posts;
create policy "test sandbox" on posts as restrictive for select to authenticated
  using (same_world(author_id) or is_official(author_id));

-- Lists made by functions that skip the rules above.
create or replace function dryer_finder(p_lat double precision default null, p_lon double precision default null)
returns table (id uuid, name text, place text, lat double precision, lon double precision,
  phone text, capacity_kg numeric, free_kg numeric, free_on date, rate_per_kg numeric,
  methods text[], services text[], hours text, km double precision)
language sql stable security definer set search_path = public as $$
  select d.id, d.name, d.place, d.lat, d.lon,
         coalesce(nullif(d.phone, ''), p.phone), d.capacity_kg,
         case when d.free_on = (now() at time zone 'Asia/Kolkata')::date then d.free_kg end,
         d.free_on, d.rate_per_kg, d.methods, d.services, d.hours,
         case when p_lat is null then null else
           6371 * 2 * asin(sqrt(power(sin(radians(d.lat - p_lat) / 2), 2)
             + cos(radians(p_lat)) * cos(radians(d.lat)) * power(sin(radians(d.lon - p_lon) / 2), 2))) end
  from dryers d join profiles p on p.id = d.owner_id
  where d.approved and auth.uid() is not null and same_world(d.owner_id)
  order by 14 nulls last, d.name;
$$;

create or replace function link_advisors() returns table (id uuid, name text, is_full boolean)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name,
    (select count(*) from advisor_links l where l.advisor_id = p.id) >= advisor_max_planters()
  from profiles p
  where p.role::text = 'advisor' and not p.blocked and auth.uid() is not null
    and p.id <> auth.uid() and p.is_test = is_test_account(auth.uid())
  order by p.full_name
$$;

create or replace function history_advisors() returns table (id uuid, name text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name from profiles p
  where p.role::text = 'advisor' and not p.blocked and auth.uid() is not null
    and p.is_test = is_test_account(auth.uid())
  order by p.full_name
$$;

create or replace function advisor_contacts()
returns table (name text, phone text)
language sql stable security definer set search_path = public as $$
  select p.full_name, p.phone from profiles p
  where p.role::text = 'advisor' and not p.blocked and auth.uid() is not null
    and p.is_test = is_test_account(auth.uid())
  order by p.full_name;
$$;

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
    and p.is_test = is_test_account(auth.uid())
    and (p_km is null or p.lat is null or p_lat is null
         or km_between(p_lat, p_lon, p.lat, p.lon) <= p_km)
  order by km nulls last, p.full_name
  limit 200
$$;

-- A test account's actions never notify a real account (new lots, quotes,
-- posts, bookings ...). Jobs without a user (cron) are not affected.
create or replace function trg_notification_test_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and is_test_account(auth.uid())
     and not is_test_account(new.user_id) then
    return null;
  end if;
  return new;
end $$;
drop trigger if exists notification_test_guard on notifications;
create trigger notification_test_guard before insert on notifications
  for each row execute function trg_notification_test_guard();

-- 5. Checklist ----------------------------------------------------------------
create table if not exists test_checks (
  role text not null check (length(role) <= 20),
  item text not null check (length(item) <= 60),
  ok boolean,
  note text not null default '' check (length(note) <= 500),
  updated_at timestamptz not null default now(),
  updated_by uuid references profiles(id) on delete set null,
  primary key (role, item)
);
alter table test_checks enable row level security;
drop policy if exists "admin checks" on test_checks;
create policy "admin checks" on test_checks for all to authenticated
  using (is_admin()) with check (is_admin());
grant select, insert, update, delete on test_checks to authenticated;
grant all on test_checks to service_role;
