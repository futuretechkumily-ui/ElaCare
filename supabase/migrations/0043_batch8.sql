-- Batch 8 (Jinu, 2026-12-20; built the same night):
--  1. Officer login (Spices Board / Krishi Bhavan) and B2B buyer login.
--  2. Knowledge posts and official notices (with a push).
--  3. Work plan / to-do for planters, with a 6 AM "today's work" push.
--  4. Price alerts and the auction schedule.
--  5. B2B lots: dealers sell to verified buyers from other states.
--  6. Ratings, complaints to the admin, GST tax invoice for B2B deals.
--  7. Admin dashboard numbers; weather warning log (sent by weather-alerts).

-- ---------------------------------------------------------------------
-- 1. Roles
create or replace function is_officer() returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return exists (select 1 from profiles
    where id = auth.uid() and role::text = 'officer' and not blocked);
end $$;
grant execute on function is_officer() to authenticated;

-- Staff may post knowledge; officers and admins may post official notices.
create or replace function can_post() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles
    where id = auth.uid() and role::text in ('admin', 'advisor', 'officer') and not blocked);
$$;
grant execute on function can_post() to authenticated;

-- Officer and admin roles are never self-chosen; family helpers cannot
-- open staff accounts.
create or replace function trg_profile_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  inv staff_invites;
  real_phone text;
begin
  if auth.uid() is not null then
    select phone into real_phone from auth.users where id = auth.uid();
    if tg_op = 'INSERT' and new.id is distinct from auth.uid() then
      raise exception 'A profile can only be made for yourself';
    end if;
    if real_phone is null or real_phone = '' then
      raise exception 'Sign in with your phone number first';
    end if;
    new.phone := real_phone;
  end if;

  if tg_op = 'INSERT' then
    select * into inv from staff_invites where phone = phone10(new.phone);
    if found then
      new.role := inv.role;
      delete from staff_invites where phone = inv.phone;
    elsif new.role::text in ('advisor', 'admin', 'officer') and auth.uid() is not null then
      raise exception 'Advisor, admin and officer roles are given by an admin';
    end if;
    if auth.uid() is not null then new.blocked := false; end if;
  elsif (new.role is distinct from old.role or new.blocked is distinct from old.blocked)
        and auth.uid() is not null and not is_admin() then
    raise exception 'Only an admin can change role or block status';
  end if;
  return new;
end $$;

create or replace function can_act_for(p_owner text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare
  me_phone text;
begin
  if p_owner is null or p_owner !~ '^[0-9a-f-]{36}$' then return false; end if;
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

create or replace function my_helped_accounts()
returns table (owner_id uuid, full_name text, role text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.role::text
    from account_helpers h join profiles p on p.id = h.owner_id
   where h.helper_phone = phone10((select phone from auth.users where id = real_uid()))
     and p.role::text not in ('advisor', 'admin', 'officer')
     and not coalesce(p.blocked, false)
   order by p.full_name
$$;

create or replace function admin_add_staff(p_phone text, p_name text, p_role text)
returns text
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if p_role not in ('advisor', 'admin', 'officer') then raise exception 'bad role'; end if;
  update profiles
     set role = p_role::user_role,
         full_name = coalesce(nullif(trim(p_name), ''), full_name)
   where phone10(phone) = phone10(p_phone);
  if found then return 'updated'; end if;
  insert into staff_invites (phone, role, full_name, invited_by)
  values (phone10(p_phone), p_role::user_role, nullif(trim(p_name), ''), auth.uid())
  on conflict (phone) do update
    set role = excluded.role, full_name = excluded.full_name, invited_by = excluded.invited_by;
  return 'invited';
end $$;

-- Office of an officer (shown on their notices), e.g. "Spices Board, Puttady".
alter table profiles add column if not exists office text
  check (office is null or length(office) <= 80);

-- B2B buyer pays the same as a dealer: Rs 2,999 a year, 30-day trial.
create or replace function plan_price(p_role text) returns int
language sql immutable as $$
  select case p_role
    when 'planter' then 399
    when 'store_owner' then 1999
    when 'buyer' then 2999
    when 'dryer' then 1000
    when 'b2b' then 2999
  end
$$;

create or replace function plan_trial_days(p_role text) returns int
language sql immutable as $$
  select case p_role
    when 'planter' then 60
    when 'store_owner' then 30
    when 'buyer' then 30
    when 'dryer' then 60
    when 'b2b' then 30
  end
$$;

create or replace function plan_play_product(p_role text) returns text
language sql immutable as $$
  select case p_role
    when 'planter' then 'elacare_planter_yearly'
    when 'store_owner' then 'elacare_store_yearly'
    when 'buyer' then 'elacare_buyer_yearly'
    when 'dryer' then 'elacare_dryer_yearly'
    when 'b2b' then 'elacare_b2b_yearly'
  end
$$;

-- Officers answer farmers' questions like advisors do.
drop policy if exists "officer read cases" on advisory_cases;
create policy "officer read cases" on advisory_cases for select using (is_officer());
drop policy if exists "officer answer cases" on advisory_cases;
create policy "officer answer cases" on advisory_cases for update
  using (is_officer()) with check (is_officer());

create or replace function trg_case_fill() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    select full_name, panchayat into new.planter_name, new.place
      from profiles where id = new.planter_id;
  elsif new.status = 'answered' and old.status <> 'answered'
        and (is_staff() or is_officer()) then
    new.answered_by := auth.uid();
  end if;
  return new;
end $$;

create or replace function trg_case_new_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare s record;
begin
  for s in select id from profiles
           where role::text in ('advisor', 'admin', 'officer') and not blocked loop
    perform notify(s.id, 'case_new', jsonb_build_object('name', coalesce(new.planter_name, '')));
  end loop;
  return new;
end $$;

-- Officer: how many questions came from each place in the last days.
-- Counts only; no names or phone numbers.
create or replace function officer_case_counts(p_days int default 30)
returns table (place text, crop text, part text, n bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if not (is_officer() or is_staff()) then raise exception 'staff only'; end if;
  return query
    select coalesce(nullif(trim(c.place), ''), '-'), c.crop, coalesce(c.part, ''), count(*)
    from advisory_cases c
    where c.created_at > now() - make_interval(days => greatest(1, least(coalesce(p_days, 30), 365)))
    group by 1, 2, 3
    order by 4 desc, 1;
end $$;
revoke all on function officer_case_counts(int) from public, anon;
grant execute on function officer_case_counts(int) to authenticated;

-- ---------------------------------------------------------------------
-- 2. Knowledge posts ("tip") and official notices ("official").
create table if not exists posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid references profiles(id) on delete set null default auth.uid(),
  author_name text,
  office text,
  kind text not null default 'tip' check (kind in ('tip', 'official')),
  source text not null default 'elacare'
    check (source in ('elacare', 'spices_board', 'krishi_bhavan', 'other')),
  title text not null check (length(trim(title)) between 3 and 140),
  body text not null default '' check (length(body) <= 6000),
  link text check (link is null or link ~ '^https?://'),
  file_path text,
  file_name text,
  -- Panchayat / district the notice is for; null = everyone.
  area text check (area is null or length(area) <= 60),
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists posts_created_idx on posts (created_at desc);
alter table posts enable row level security;
drop policy if exists "read posts" on posts;
create policy "read posts" on posts for select to authenticated
  using (not hidden or author_id = auth.uid() or is_admin());
drop policy if exists "staff add posts" on posts;
create policy "staff add posts" on posts for insert to authenticated
  with check (author_id = auth.uid() and can_post()
              and (kind = 'tip' or is_admin() or is_officer()));
drop policy if exists "author edits posts" on posts;
create policy "author edits posts" on posts for update to authenticated
  using (author_id = auth.uid() or is_admin())
  with check (author_id = auth.uid() or is_admin());
drop policy if exists "author deletes posts" on posts;
create policy "author deletes posts" on posts for delete to authenticated
  using (author_id = auth.uid() or is_admin());
grant select, insert, update, delete on posts to authenticated;
grant all on posts to service_role;

create or replace function trg_post_fill() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null then
    select full_name, office into new.author_name, new.office
      from profiles where id = auth.uid();
    if tg_op = 'UPDATE' then
      new.author_id := old.author_id;
      new.created_at := old.created_at;
    end if;
  end if;
  new.area := nullif(trim(coalesce(new.area, '')), '');
  return new;
end $$;
drop trigger if exists post_fill on posts;
create trigger post_fill before insert or update on posts
  for each row execute function trg_post_fill();

-- New post -> farmers, dealers, stores and dryers (only those in the area
-- when an area is given). Workers and staff are left out.
create or replace function trg_post_notify() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.hidden then return null; end if;
  insert into notifications (user_id, kind, data)
    select p.id, 'post_new', jsonb_build_object('title', new.title,
      'official', new.kind = 'official', 'source', new.source)
    from profiles p
    where not p.blocked and p.id is distinct from new.author_id
      and p.role::text in ('planter', 'buyer', 'store_owner', 'dryer', 'b2b')
      and (new.area is null or coalesce(p.panchayat, '') ilike '%' || new.area || '%'
           or exists (select 1 from farms f where f.owner_id = p.id
                      and coalesce(f.panchayat, '') ilike '%' || new.area || '%'));
  return null;
end $$;
drop trigger if exists post_notify on posts;
create trigger post_notify after insert on posts
  for each row execute function trg_post_notify();

-- Photos / PDFs for posts: public, in a folder named after the author.
insert into storage.buckets (id, name, public) values ('post-files', 'post-files', true)
on conflict (id) do nothing;
drop policy if exists "post files readable" on storage.objects;
create policy "post files readable" on storage.objects for select
  using (bucket_id = 'post-files');
drop policy if exists "staff upload post files" on storage.objects;
create policy "staff upload post files" on storage.objects for insert to authenticated
  with check (bucket_id = 'post-files' and public.can_post()
              and (storage.foldername(name))[1] = auth.uid()::text);

-- ---------------------------------------------------------------------
-- 3. Work plan / to-do. A task covers `days` days from its start. A task
-- with `after_id` starts the day after that task's last day, so making
-- one task longer (rain) moves every task after it.
--   once   one job over the days; ticked once (done_days holds that day)
--   daily  every day of the span; ticked day by day
--   weekly every 7th day of the span from the start; ticked per day
create table if not exists farm_tasks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  farm_id uuid references farms(id) on delete set null,
  block text check (block is null or length(block) <= 40),
  title text not null check (length(trim(title)) between 1 and 120),
  note text check (note is null or length(note) <= 1000),
  start_day date not null,
  days int not null default 1 check (days between 1 and 366),
  repeat text not null default 'once' check (repeat in ('once', 'daily', 'weekly')),
  after_id uuid references farm_tasks(id) on delete set null,
  done_days date[] not null default '{}',
  color int not null default 0 check (color between 0 and 7),
  created_at timestamptz not null default now(),
  check (after_id is null or after_id <> id)
);
create index if not exists farm_tasks_owner_idx on farm_tasks (owner_id);
alter table farm_tasks enable row level security;
drop policy if exists "own farm tasks" on farm_tasks;
create policy "own farm tasks" on farm_tasks for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
grant select, insert, update, delete on farm_tasks to authenticated;
grant all on farm_tasks to service_role;

-- The task it follows must be the same owner's, and chains may not loop.
create or replace function trg_farm_task_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  cur uuid := new.after_id;
  steps int := 0;
begin
  if (select count(*) from farm_tasks where owner_id = new.owner_id) >= 300
     and tg_op = 'INSERT' then
    raise exception 'task_limit';
  end if;
  if new.farm_id is not null and not exists (
      select 1 from farms where id = new.farm_id and owner_id = new.owner_id) then
    raise exception 'task_farm';
  end if;
  while cur is not null loop
    if cur = new.id then raise exception 'task_loop'; end if;
    steps := steps + 1;
    if steps > 60 then raise exception 'task_loop'; end if;
    if not exists (select 1 from farm_tasks where id = cur and owner_id = new.owner_id) then
      raise exception 'task_after';
    end if;
    select after_id into cur from farm_tasks where id = cur;
  end loop;
  return new;
end $$;
drop trigger if exists farm_task_guard on farm_tasks;
create trigger farm_task_guard before insert or update on farm_tasks
  for each row execute function trg_farm_task_guard();

-- Each task with the day it really starts (after the chain is followed).
create or replace function farm_task_starts()
returns table (id uuid, owner_id uuid, title text, starts date, days int,
  repeat text, done_days date[])
language sql stable security definer set search_path = public as $$
  with recursive t as (
    select f.id, f.owner_id, f.title, f.start_day as starts, f.days, f.repeat,
           f.done_days, 0 as depth
      from farm_tasks f where f.after_id is null
    union all
    select c.id, c.owner_id, c.title, t.starts + t.days, c.days, c.repeat,
           c.done_days, t.depth + 1
      from farm_tasks c join t on c.after_id = t.id
     where t.depth < 60
  )
  select id, owner_id, title, starts, days, repeat, done_days from t
$$;
revoke all on function farm_task_starts() from public, anon, authenticated;

-- Tasks due on a day (not yet ticked).
create or replace function farm_tasks_due(p_day date)
returns table (owner_id uuid, title text)
language sql stable security definer set search_path = public as $$
  select owner_id, title from farm_task_starts()
   where p_day between starts and starts + days - 1
     and not (p_day = any(done_days))
     and case repeat
           when 'once' then cardinality(done_days) = 0
           when 'weekly' then (p_day - starts) % 7 = 0
           else true
         end
$$;
revoke all on function farm_tasks_due(date) from public, anon, authenticated;

-- 6 AM IST: one notification per planter with today's work.
create or replace function todo_morning() returns int
language plpgsql security definer set search_path = public as $$
declare
  today date := (now() at time zone 'Asia/Kolkata')::date;
  n int;
begin
  insert into notifications (user_id, kind, data)
    select d.owner_id, 'todo_today', jsonb_build_object(
      'n', count(*), 'titles', left(string_agg(d.title, ', ' order by d.title), 200))
    from farm_tasks_due(today) d
    join profiles p on p.id = d.owner_id and not p.blocked
    group by d.owner_id;
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function todo_morning() from public, anon, authenticated;

do $$
begin
  if to_regclass('cron.job') is null then
    raise notice 'pg_cron not installed; run select todo_morning() yourself';
    return;
  end if;
  -- 06:00 IST = 00:30 UTC.
  execute 'select cron.schedule($1, $2, $3)'
    using 'todo-morning', '30 0 * * *', 'select todo_morning()';
end $$;

-- ---------------------------------------------------------------------
-- 4a. Price alerts: "tell me when the auction average goes above / below".
create table if not exists price_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  crop crop_type not null default 'cardamom',
  above numeric(10,2) check (above is null or above > 0),
  below numeric(10,2) check (below is null or below > 0),
  active boolean not null default true,
  last_day date,
  created_at timestamptz not null default now(),
  check (above is not null or below is not null)
);
create index if not exists price_alerts_crop_idx on price_alerts (crop) where active;
alter table price_alerts enable row level security;
drop policy if exists "own price alerts" on price_alerts;
create policy "own price alerts" on price_alerts for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update, delete on price_alerts to authenticated;
grant all on price_alerts to service_role;

create or replace function trg_price_alert_limit() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from price_alerts where user_id = new.user_id) >= 5 then
    raise exception 'alert_limit';
  end if;
  return new;
end $$;
drop trigger if exists price_alert_limit on price_alerts;
create trigger price_alert_limit before insert on price_alerts
  for each row execute function trg_price_alert_limit();

-- New or corrected auction day -> alerts it meets (once per alert per day;
-- old days imported late do not ring).
create or replace function trg_price_alert_fire() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.day < (now() at time zone 'Asia/Kolkata')::date - 3 then return null; end if;
  with hit as (
    update price_alerts a set last_day = new.day
     where a.active and a.crop = new.crop
       and a.last_day is distinct from new.day
       and ((a.above is not null and new.avg_price >= a.above)
            or (a.below is not null and new.avg_price <= a.below))
       and exists (select 1 from profiles p where p.id = a.user_id and not p.blocked)
    returning a.user_id, a.above, a.below
  )
  insert into notifications (user_id, kind, data)
    select h.user_id, 'price_alert', jsonb_build_object(
      'crop', new.crop::text, 'price', new.avg_price, 'day', new.day,
      'dir', case when h.above is not null and new.avg_price >= h.above then 'above' else 'below' end,
      'limit', case when h.above is not null and new.avg_price >= h.above then h.above else h.below end)
    from hit h;
  return null;
end $$;
drop trigger if exists price_alert_fire on auction_prices;
create trigger price_alert_fire after insert or update of avg_price on auction_prices
  for each row execute function trg_price_alert_fire();

-- 4b. Coming auctions, entered by the admin from the Spices Board list.
create table if not exists auction_schedule (
  id uuid primary key default gen_random_uuid(),
  day date not null,
  starts text check (starts is null or length(starts) <= 20),
  place text not null check (length(trim(place)) between 2 and 60),
  auctioneer text not null check (length(trim(auctioneer)) between 2 and 120),
  note text check (note is null or length(note) <= 200),
  created_at timestamptz not null default now()
);
create index if not exists auction_schedule_day_idx on auction_schedule (day);
alter table auction_schedule enable row level security;
drop policy if exists "read auction schedule" on auction_schedule;
create policy "read auction schedule" on auction_schedule for select to authenticated using (true);
drop policy if exists "admin edits auction schedule" on auction_schedule;
create policy "admin edits auction schedule" on auction_schedule for all to authenticated
  using (is_admin()) with check (is_admin());
grant select, insert, update, delete on auction_schedule to authenticated;
grant all on auction_schedule to service_role;

-- ---------------------------------------------------------------------
-- 5. B2B lots. A dealer (role buyer) with a GST number posts a lot of kind
-- 'b2b'; only B2B buyers whose GST the admin verified see and quote on it.
-- Planters' lots stay for local dealers only.
alter table lots add column if not exists kind text not null default 'planter'
  check (kind in ('planter', 'b2b'));
create index if not exists lots_kind_status_idx on lots (kind, status);

-- Spices Board dealer licence (B2B buyers give it with the GST number).
alter table business_gst add column if not exists licence_no text
  check (licence_no is null or length(licence_no) <= 40);

create or replace function gst_ok(p_user uuid, p_verified_only boolean) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from business_gst where user_id = p_user
    and status in ('verified', case when p_verified_only then 'verified' else 'pending' end));
$$;
revoke all on function gst_ok(uuid, boolean) from public, anon;
grant execute on function gst_ok(uuid, boolean) to authenticated;

drop policy if exists "buyers see open lots" on lots;
create policy "buyers see open lots" on lots for select using (
  status = 'open' and (
    (kind = 'planter' and exists (select 1 from profiles p
       where p.id = auth.uid() and p.role::text = 'buyer'))
    or (kind = 'b2b' and exists (select 1 from profiles p
       where p.id = auth.uid() and p.role::text = 'b2b' and not p.blocked)
       and gst_ok(auth.uid(), true))));

-- Only dealers with a GST number post B2B lots; the kind never changes.
create or replace function trg_lot_kind_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' then
    new.kind := old.kind;
    return new;
  end if;
  if new.kind = 'b2b' and auth.uid() is not null then
    if not exists (select 1 from profiles where id = new.planter_id and role::text = 'buyer') then
      raise exception 'b2b_dealer_only';
    end if;
    if not gst_ok(new.planter_id, false) then raise exception 'gst_required'; end if;
  end if;
  return new;
end $$;
drop trigger if exists lot_kind_guard on lots;
create trigger lot_kind_guard before insert or update on lots
  for each row execute function trg_lot_kind_guard();

-- New lot -> dealers (planter lots, by km) or verified B2B buyers (B2B lots).
create or replace function trg_lot_new_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_lat double precision;
  v_lon double precision;
begin
  if new.status <> 'open' then return null; end if;
  if new.kind = 'b2b' then
    insert into notifications (user_id, kind, data)
      select b.id, 'lot_new', jsonb_build_object(
        'lot', new.code, 'place', coalesce(new.place, ''),
        'kg', new.quantity_kg, 'grade', coalesce(new.size_grade, ''), 'b2b', true)
      from profiles b
      where b.role::text = 'b2b' and not b.blocked and b.id <> new.planter_id
        and gst_ok(b.id, true);
    return null;
  end if;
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

-- Quotes: never on your own lot; planter lots only from dealers with a GST
-- number; B2B lots only from B2B buyers with a verified GST number.
create or replace function trg_quote_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_kind text;
  v_owner uuid;
  v_role text;
begin
  if auth.uid() is null then return new; end if;  -- SQL editor / service role
  select kind, planter_id into v_kind, v_owner from lots where id = new.lot_id;
  if v_owner = new.buyer_id then raise exception 'own_lot'; end if;
  select role::text into v_role from profiles where id = new.buyer_id;
  if v_kind = 'b2b' then
    if v_role <> 'b2b' then raise exception 'wrong_market'; end if;
    if not gst_ok(new.buyer_id, true) then raise exception 'gst_required'; end if;
  else
    if v_role <> 'buyer' then raise exception 'wrong_market'; end if;
    if not gst_ok(new.buyer_id, false) then raise exception 'gst_required'; end if;
  end if;
  return new;
end $$;

-- GST number (+ Spices Board licence for B2B buyers).
drop function if exists submit_gstin(text, text);
create or replace function submit_gstin(p_gstin text, p_name text, p_licence text default null)
returns text
language plpgsql security definer set search_path = public as $$
declare
  g text := upper(regexp_replace(coalesce(p_gstin, ''), '\s', '', 'g'));
  lic text := nullif(trim(coalesce(p_licence, '')), '');
  v_old business_gst;
begin
  if auth.uid() is null then raise exception 'sign in first'; end if;
  if not gstin_valid(g) then raise exception 'gst_invalid'; end if;
  if exists (select 1 from business_gst where gstin = g and user_id <> auth.uid()
             and status <> 'rejected') then
    raise exception 'gst_taken';
  end if;
  select * into v_old from business_gst where user_id = auth.uid();
  if v_old.status = 'verified' and v_old.gstin = g
     and coalesce(lic, v_old.licence_no, '') = coalesce(v_old.licence_no, '') then
    return 'verified';
  end if;
  insert into business_gst (user_id, gstin, legal_name, licence_no, status, note,
      submitted_at, decided_at, decided_by)
    values (auth.uid(), g, nullif(trim(coalesce(p_name, '')), ''), lic, 'pending', null,
      now(), null, null)
    on conflict (user_id) do update set gstin = excluded.gstin,
      legal_name = excluded.legal_name,
      licence_no = coalesce(excluded.licence_no, business_gst.licence_no),
      status = 'pending', note = null,
      submitted_at = now(), decided_at = null, decided_by = null;
  insert into notifications (user_id, kind, data)
    select id, 'gst_new', jsonb_build_object('gstin', g,
      'name', coalesce((select full_name from profiles where id = auth.uid()), ''))
    from profiles where role::text = 'admin' and not blocked;
  return 'pending';
end $$;
revoke all on function submit_gstin(text, text, text) from public, anon;
grant execute on function submit_gstin(text, text, text) to authenticated;

drop function if exists admin_gst_list(text);
create or replace function admin_gst_list(p_status text default 'pending')
returns table (user_id uuid, name text, phone text, role text, gstin text,
  legal_name text, status text, note text, submitted_at timestamptz, licence_no text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return query
    select g.user_id, p.full_name, p.phone, p.role::text, g.gstin, g.legal_name,
      g.status, g.note, g.submitted_at, g.licence_no
    from business_gst g join profiles p on p.id = g.user_id
    where p_status is null or g.status = p_status
    order by g.submitted_at;
end $$;
revoke all on function admin_gst_list(text) from public, anon;
grant execute on function admin_gst_list(text) to authenticated;

-- ---------------------------------------------------------------------
-- 6a. Ratings (1-5 stars) after real business only:
--   deal     ref = accepted quote; dealer <-> planter (or dealer <-> B2B buyer)
--   booking  ref = booking that is not cancelled; planter <-> agri store
--   dryer    ref = dryer id; a planter with a receipt at that dryer rates it
-- One rating per person per deal / booking / dryer; giving it again changes it.
create table if not exists ratings (
  id uuid primary key default gen_random_uuid(),
  rater_id uuid not null references profiles(id) on delete cascade,
  ratee_id uuid not null references profiles(id) on delete cascade,
  context text not null check (context in ('deal', 'booking', 'dryer')),
  ref uuid not null,
  stars int not null check (stars between 1 and 5),
  comment text check (comment is null or length(comment) <= 300),
  created_at timestamptz not null default now(),
  unique (rater_id, context, ref),
  check (rater_id <> ratee_id)
);
create index if not exists ratings_ratee_idx on ratings (ratee_id);
alter table ratings enable row level security;
drop policy if exists "read own ratings" on ratings;
create policy "read own ratings" on ratings for select to authenticated
  using (rater_id = auth.uid() or ratee_id = auth.uid() or is_admin());
grant select on ratings to authenticated;
grant all on ratings to service_role;

create or replace function rate_user(p_context text, p_ref uuid, p_stars int, p_comment text)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  v_other uuid;
begin
  if me is null then raise exception 'sign in first'; end if;
  if p_stars is null or p_stars not between 1 and 5 then raise exception 'bad_stars'; end if;
  if p_context = 'deal' then
    select case when me = l.planter_id then q.buyer_id else l.planter_id end into v_other
      from quotes q join lots l on l.id = q.lot_id
     where q.id = p_ref and q.status = 'accepted' and me in (l.planter_id, q.buyer_id);
  elsif p_context = 'booking' then
    select case when me = b.planter_id then s.owner_id else b.planter_id end into v_other
      from bookings b
      join store_products sp on sp.id = b.product_id
      join stores s on s.id = sp.store_id
     where b.id = p_ref and b.status <> 'cancelled' and me in (b.planter_id, s.owner_id);
  elsif p_context = 'dryer' then
    select d.owner_id into v_other from dryers d
     where d.id = p_ref and exists (
       select 1 from dryer_receipts r
        where r.dryer_id = d.id and is_my_dryer_account(r.planter_ref));
  else
    raise exception 'bad_context';
  end if;
  if v_other is null or v_other = me then raise exception 'not_allowed'; end if;
  insert into ratings (rater_id, ratee_id, context, ref, stars, comment)
    values (me, v_other, p_context, p_ref, p_stars,
            nullif(left(trim(coalesce(p_comment, '')), 300), ''))
    on conflict (rater_id, context, ref) do update
      set stars = excluded.stars, comment = excluded.comment, created_at = now();
  return v_other;
end $$;
revoke all on function rate_user(text, uuid, int, text) from public, anon;
grant execute on function rate_user(text, uuid, int, text) to authenticated;

-- Average stars and count for some people (no names of who rated).
create or replace function rating_summary(p_users uuid[])
returns table (user_id uuid, stars numeric, n bigint)
language sql stable security definer set search_path = public as $$
  select ratee_id, round(avg(stars)::numeric, 1), count(*)
    from ratings
   where ratee_id = any(p_users) and auth.uid() is not null
   group by ratee_id
$$;
revoke all on function rating_summary(uuid[]) from public, anon;
grant execute on function rating_summary(uuid[]) to authenticated;

-- My own rating for one deal / booking / dryer (to show the stars I gave).
create or replace function my_rating(p_context text, p_ref uuid)
returns int
language sql stable security definer set search_path = public as $$
  select stars from ratings where rater_id = auth.uid() and context = p_context and ref = p_ref
$$;
revoke all on function my_rating(text, uuid) from public, anon;
grant execute on function my_rating(text, uuid) to authenticated;

-- ---------------------------------------------------------------------
-- 6b. Complaints to the admin about another user.
create table if not exists user_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references profiles(id) on delete cascade,
  target_id uuid references profiles(id) on delete set null,
  target_name text,
  context text not null check (context in ('deal', 'booking', 'dryer', 'labour', 'post', 'other')),
  ref text check (ref is null or length(ref) <= 60),
  reason text not null check (reason in ('fraud', 'no_show', 'quality', 'payment', 'abuse', 'other')),
  note text check (note is null or length(note) <= 1000),
  status text not null default 'open' check (status in ('open', 'closed')),
  admin_note text check (admin_note is null or length(admin_note) <= 500),
  created_at timestamptz not null default now(),
  closed_at timestamptz
);
create index if not exists user_reports_status_idx on user_reports (status, created_at);
alter table user_reports enable row level security;
drop policy if exists "read own reports" on user_reports;
create policy "read own reports" on user_reports for select to authenticated
  using (reporter_id = auth.uid() or is_admin());
grant select on user_reports to authenticated;
grant all on user_reports to service_role;

create or replace function report_user(p_target uuid, p_context text, p_ref text,
  p_reason text, p_note text)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_id uuid;
  v_name text;
  v_target uuid := p_target;
  v_ref uuid;
begin
  if auth.uid() is null then raise exception 'sign in first'; end if;
  -- The other side of a deal / booking / dryer, when the app gives only the ref.
  if v_target is null and coalesce(p_ref, '') ~ '^[0-9a-f]{8}-[0-9a-f-]{27}$' then
    v_ref := p_ref::uuid;
    if p_context = 'deal' then
      select case when auth.uid() = l.planter_id then q.buyer_id else l.planter_id end
        into v_target
        from quotes q join lots l on l.id = q.lot_id
       where q.id = v_ref and auth.uid() in (l.planter_id, q.buyer_id);
    elsif p_context = 'booking' then
      select case when auth.uid() = b.planter_id then s.owner_id else b.planter_id end
        into v_target
        from bookings b
        join store_products sp on sp.id = b.product_id
        join stores s on s.id = sp.store_id
       where b.id = v_ref and auth.uid() in (b.planter_id, s.owner_id);
    elsif p_context = 'dryer' then
      select owner_id into v_target from dryers where id = v_ref;
    end if;
  end if;
  if v_target = auth.uid() then raise exception 'not_allowed'; end if;
  if (select count(*) from user_reports where reporter_id = auth.uid()
      and created_at > now() - interval '1 day') >= 10 then
    raise exception 'report_limit';
  end if;
  if v_target is not null then
    select full_name into v_name from profiles where id = v_target;
    if v_name is null then raise exception 'not_allowed'; end if;
  end if;
  insert into user_reports (reporter_id, target_id, target_name, context, ref, reason, note)
    values (auth.uid(), v_target, v_name, p_context, nullif(trim(coalesce(p_ref, '')), ''),
            p_reason, nullif(left(trim(coalesce(p_note, '')), 1000), ''))
    returning id into v_id;
  insert into notifications (user_id, kind, data)
    select id, 'report_new', jsonb_build_object('reason', p_reason,
      'name', coalesce(v_name, ''),
      'by', coalesce((select full_name from profiles where id = auth.uid()), ''))
    from profiles where role::text = 'admin' and not blocked;
  return v_id;
end $$;
revoke all on function report_user(uuid, text, text, text, text) from public, anon;
grant execute on function report_user(uuid, text, text, text, text) to authenticated;

create or replace function admin_reports(p_status text default 'open')
returns table (id uuid, reporter_id uuid, reporter_name text, reporter_phone text,
  target_id uuid, target_name text, target_phone text, context text, ref text,
  reason text, note text, status text, admin_note text, created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return query
    select r.id, r.reporter_id, rp.full_name, rp.phone, r.target_id,
           coalesce(tp.full_name, r.target_name), tp.phone, r.context, r.ref,
           r.reason, r.note, r.status, r.admin_note, r.created_at
      from user_reports r
      left join profiles rp on rp.id = r.reporter_id
      left join profiles tp on tp.id = r.target_id
     where p_status is null or r.status = p_status
     order by r.created_at desc
     limit 300;
end $$;
revoke all on function admin_reports(text) from public, anon;
grant execute on function admin_reports(text) to authenticated;

create or replace function admin_close_report(p_id uuid, p_note text)
returns void
language plpgsql security definer set search_path = public as $$
declare v user_reports;
begin
  if not is_admin() then raise exception 'admin only'; end if;
  update user_reports set status = 'closed', closed_at = now(),
      admin_note = nullif(left(trim(coalesce(p_note, '')), 500), '')
   where id = p_id and status = 'open'
   returning * into v;
  if v.id is null then return; end if;
  perform notify(v.reporter_id, 'report_closed', jsonb_build_object(
    'name', coalesce(v.target_name, ''), 'note', coalesce(v.admin_note, '')));
end $$;
revoke all on function admin_close_report(uuid, text) from public, anon;
grant execute on function admin_close_report(uuid, text) to authenticated;

-- ---------------------------------------------------------------------
-- 6c. Tax invoice for a B2B deal (dealer sells to a B2B buyer). Numbers run
-- per dealer per financial year (April-March) and never change once given.
-- Small cardamom: HSN 0908 31, GST 5% (CGST 2.5 + SGST 2.5 in the same
-- state, IGST 5 between states).
create table if not exists deal_invoices (
  quote_id uuid primary key references quotes(id) on delete cascade,
  seller_id uuid not null references profiles(id) on delete cascade,
  fy text not null,
  seq int not null,
  number text not null,
  issued_on date not null default (now() at time zone 'Asia/Kolkata')::date,
  unique (seller_id, fy, seq)
);
alter table deal_invoices enable row level security;
drop policy if exists "read own invoices" on deal_invoices;
create policy "read own invoices" on deal_invoices for select to authenticated
  using (seller_id = auth.uid() or is_admin()
         or exists (select 1 from quotes q where q.id = quote_id and q.buyer_id = auth.uid()));
grant select on deal_invoices to authenticated;
grant all on deal_invoices to service_role;

create or replace function deal_invoice(p_quote uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  q quotes;
  l lots;
  inv deal_invoices;
  sg business_gst;
  bg business_gst;
  sp profiles;
  bp profiles;
  v_d date;
  v_fy text;
  taxable numeric;
  same_state boolean;
begin
  select * into q from quotes where id = p_quote;
  select * into l from lots where id = q.lot_id;
  if q.id is null or q.status <> 'accepted' or l.kind <> 'b2b'
     or auth.uid() is null or auth.uid() not in (l.planter_id, q.buyer_id) then
    raise exception 'not_allowed';
  end if;
  select * into sg from business_gst where user_id = l.planter_id;
  select * into bg from business_gst where user_id = q.buyer_id;
  if sg.gstin is null or bg.gstin is null then raise exception 'gst_required'; end if;
  select * into inv from deal_invoices where quote_id = q.id;
  if inv.quote_id is null then
    perform pg_advisory_xact_lock(hashtext('invoice:' || l.planter_id::text));
    v_d := (coalesce(l.sold_at, now()) at time zone 'Asia/Kolkata')::date;
    v_fy := case when extract(month from v_d) >= 4
               then to_char(v_d, 'YY') || '-' || to_char(v_d + interval '1 year', 'YY')
               else to_char(v_d - interval '1 year', 'YY') || '-' || to_char(v_d, 'YY') end;
    insert into deal_invoices (quote_id, seller_id, fy, seq, number, issued_on)
      select q.id, l.planter_id, v_fy, coalesce(max(di.seq), 0) + 1,
             'EC/' || v_fy || '/' || lpad((coalesce(max(di.seq), 0) + 1)::text, 4, '0'), v_d
        from deal_invoices di where di.seller_id = l.planter_id and di.fy = v_fy
      returning * into inv;
  end if;
  select * into sp from profiles where id = l.planter_id;
  select * into bp from profiles where id = q.buyer_id;
  taxable := round(q.price_per_kg * q.quantity_kg, 2);
  same_state := left(sg.gstin, 2) = left(bg.gstin, 2);
  return jsonb_build_object(
    'number', inv.number, 'date', inv.issued_on, 'lot', l.code,
    'grade', coalesce(l.size_grade, ''), 'kg', q.quantity_kg, 'rate', q.price_per_kg,
    'hsn', '0908 31', 'taxable', taxable,
    'cgst', case when same_state then round(taxable * 0.025, 2) else 0 end,
    'sgst', case when same_state then round(taxable * 0.025, 2) else 0 end,
    'igst', case when same_state then 0 else round(taxable * 0.05, 2) end,
    'total', taxable + case when same_state then 2 * round(taxable * 0.025, 2)
                            else round(taxable * 0.05, 2) end,
    'seller', jsonb_build_object('name', coalesce(sg.legal_name, sp.full_name),
       'gstin', sg.gstin, 'place', coalesce(l.place, ''), 'state', left(sg.gstin, 2)),
    'buyer', jsonb_build_object('name', coalesce(bg.legal_name, bp.full_name),
       'gstin', bg.gstin, 'state', left(bg.gstin, 2)));
end $$;
revoke all on function deal_invoice(uuid) from public, anon;
grant execute on function deal_invoice(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- 7a. Admin dashboard numbers (keeps the old keys, adds new ones).
create or replace function admin_stats() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return jsonb_build_object(
    'roles', (select coalesce(jsonb_object_agg(r, n), '{}'::jsonb) from
               (select role::text r, count(*) n from profiles where not blocked group by role) x),
    'blocked', (select count(*) from profiles where blocked),
    'open_cases', (select count(*) from advisory_cases where status = 'open'),
    'pending_stores', (select count(*) from stores where not approved),
    'invites', (select count(*) from staff_invites),
    'open_lots', (select count(*) from lots where status = 'open'),
    'new_today', (select count(*) from profiles
                   where (created_at at time zone 'Asia/Kolkata')::date = today),
    'new_7d', (select count(*) from profiles where created_at > now() - interval '7 days'),
    'new_30d', (select count(*) from profiles where created_at > now() - interval '30 days'),
    'paid', (select count(*) from subscriptions where paid_until > now()),
    'trial', (select count(*) from subscriptions
               where trial_ends_at > now() and (paid_until is null or paid_until <= now())),
    'lots_7d', (select count(*) from lots where created_at > now() - interval '7 days'),
    'deals_30d', (select count(*) from quotes q join lots l on l.id = q.lot_id
                   where q.status = 'accepted' and l.sold_at > now() - interval '30 days'),
    'deal_kg_30d', (select coalesce(sum(q.quantity_kg), 0) from quotes q join lots l on l.id = q.lot_id
                     where q.status = 'accepted' and l.sold_at > now() - interval '30 days'),
    'deal_value_30d', (select coalesce(sum(q.quantity_kg * q.price_per_kg), 0)
                        from quotes q join lots l on l.id = q.lot_id
                        where q.status = 'accepted' and l.sold_at > now() - interval '30 days'),
    'gst_pending', (select count(*) from business_gst where status = 'pending'),
    'support_open', (select count(*) from support_threads where status = 'open' and unread_staff > 0),
    'reports_open', (select count(*) from user_reports where status = 'open'),
    'dryers_pending', (select count(*) from dryers where not approved),
    'scans_today', (select count(*) from photo_scans where day = today),
    'posts_7d', (select count(*) from posts where created_at > now() - interval '7 days'));
end $$;

-- ---------------------------------------------------------------------
-- 7b. Weather warnings. The weather-alerts Edge Function (run daily at
-- 18:00 IST) reads tomorrow's forecast for each farm point and calls this
-- with the farm owners; each person gets at most one warning per day.
create table if not exists weather_alert_log (
  user_id uuid not null references profiles(id) on delete cascade,
  day date not null,
  primary key (user_id, day)
);
alter table weather_alert_log enable row level security;
grant all on weather_alert_log to service_role;

create or replace function weather_points()
returns table (lat numeric, lon numeric, users uuid[], place text)
language sql stable security definer set search_path = public as $$
  select round(f.lat::numeric, 1), round(f.lon::numeric, 1), array_agg(distinct f.owner_id),
         coalesce(min(nullif(trim(f.panchayat), '')), min(nullif(trim(f.name), '')), '')
    from farms f join profiles p on p.id = f.owner_id and not p.blocked
   where f.lat is not null and f.lon is not null
   group by 1, 2
$$;
revoke all on function weather_points() from public, anon, authenticated;
grant execute on function weather_points() to service_role;

create or replace function weather_notify(p_users uuid[], p_day date, p_rain numeric,
  p_gust numeric, p_place text)
returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  with fresh as (
    insert into weather_alert_log (user_id, day)
      select u, p_day from unnest(p_users) u
      on conflict do nothing
      returning user_id
  )
  insert into notifications (user_id, kind, data)
    select user_id, 'weather_alert', jsonb_build_object('day', p_day,
      'rain', round(coalesce(p_rain, 0)), 'gust', round(coalesce(p_gust, 0)),
      'place', coalesce(p_place, ''))
    from fresh;
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function weather_notify(uuid[], date, numeric, numeric, text) from public, anon, authenticated;
grant execute on function weather_notify(uuid[], date, numeric, numeric, text) to service_role;

-- Run weather-alerts with the same URL and secret as the auction import.
do $$
declare
  cmd text;
begin
  if to_regclass('cron.job') is null then
    raise notice 'pg_cron not installed; weather alerts not scheduled';
    return;
  end if;
  execute 'select command from cron.job where jobname = $1'
    into cmd using 'import-auction-prices';
  if cmd is null or position('import-auction' in cmd) = 0 then
    raise notice 'job import-auction-prices not found; weather alerts not scheduled';
    return;
  end if;
  -- 18:00 IST = 12:30 UTC.
  execute 'select cron.schedule($1, $2, $3)'
    using 'weather-alerts', '30 12 * * *', replace(cmd, 'import-auction', 'weather-alerts');
end $$;

-- ---------------------------------------------------------------------
-- Notification groups for the on/off switches (Batch 7) with the new kinds.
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
    else null  -- account, payment, GST, support and complaint messages always come
  end
$$;
