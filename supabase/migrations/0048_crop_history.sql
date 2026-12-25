-- Cardamom growth history (Jinu, 2026-12-24), phase 1: photos of one plant
-- or plot over time, with sprays, fertiliser, diseases and results on one
-- timeline. No AI here.
--
-- 1. crop_histories and crop_history_entries, private to the owner.
-- 2. Private bucket history-photos: <owner>/<entry id>_<slot>.jpg
-- 3. 6 AM reminder on the day a photo is due, and once more 3 days later.

create table if not exists crop_histories (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  farm_id uuid references farms(id) on delete set null,
  name text not null check (length(trim(name)) between 1 and 60),
  -- planting: followed from land preparation; existing: plants already there
  kind text not null check (kind in ('planting', 'existing')),
  started_on date not null,
  planted_on date,
  -- Worked out by the app after each photo (lib/history/crop_history.dart).
  next_photo_on date,
  created_at timestamptz not null default now()
);
create index if not exists crop_histories_owner on crop_histories (owner_id);
create index if not exists crop_histories_due on crop_histories (next_photo_on)
  where next_photo_on is not null;

create table if not exists crop_history_entries (
  id uuid primary key default gen_random_uuid(),
  history_id uuid not null references crop_histories(id) on delete cascade,
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  day date not null,
  kind text not null
    check (kind in ('photo', 'spray', 'fertilizer', 'disease', 'result', 'note', 'advice', 'water')),
  stage text check (stage is null or length(stage) <= 30),
  title text not null default '' check (length(title) <= 300),
  -- Problem id of the app's guide (cd_...), so the name shows in any language.
  code text check (code is null or length(code) <= 60),
  -- Dose per litre or per plant; one line per medicine when mixed.
  quantity text not null default '' check (length(quantity) <= 500),
  -- Spray mix, drench or irrigation water in all, and the plants it was for.
  water_l numeric(9,1) check (water_l > 0),
  plants int check (plants > 0),
  -- Irrigation run by the hour instead of litres.
  hours numeric(5,1) check (hours > 0),
  -- Fertiliser put in the soil or sprayed on the leaves.
  method text check (method in ('soil', 'leaf')),
  note text not null default '' check (length(note) <= 2000),
  outcome text check (outcome in ('better', 'same', 'worse')),
  -- For a result: the spray, fertiliser or disease it is about.
  about_id uuid references crop_history_entries(id) on delete cascade,
  -- Written from the daily sheet; goes away with that line.
  work_day_id uuid references work_days(id) on delete cascade,
  photos text[] not null default '{}' check (cardinality(photos) <= 6),
  created_at timestamptz not null default now(),
  unique (history_id, work_day_id)
);
create index if not exists crop_history_entries_day
  on crop_history_entries (history_id, day);
create index if not exists crop_history_entries_work
  on crop_history_entries (work_day_id) where work_day_id is not null;

alter table crop_histories enable row level security;
alter table crop_history_entries enable row level security;

drop policy if exists "own histories" on crop_histories;
create policy "own histories" on crop_histories for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid()
    and (farm_id is null or exists (
      select 1 from farms f where f.id = farm_id and f.owner_id = auth.uid())));

drop policy if exists "own history entries" on crop_history_entries;
create policy "own history entries" on crop_history_entries for all to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid()
    and exists (select 1 from crop_histories h
      where h.id = history_id and h.owner_id = auth.uid())
    and (work_day_id is null or exists (select 1 from work_days w
      where w.id = work_day_id and w.owner_id = auth.uid())));

grant select, insert, update, delete on crop_histories, crop_history_entries to authenticated;
grant all on crop_histories, crop_history_entries to service_role;

-- How many histories a user may keep: 5 in the trial or a paid plan, else 1.
-- Histories made before the plan ended stay and can still be added to.
create or replace function history_limit() returns int
language sql stable security definer set search_path = public as $$
  select case when coalesce(scan_daily_limit(auth.uid()), 1) >= 4 then 5 else 1 end
$$;
revoke all on function history_limit() from public, anon;
grant execute on function history_limit() to authenticated, service_role;

create or replace function trg_history_limit() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if; -- service role
  perform pg_advisory_xact_lock(hashtext('history:' || new.owner_id::text));
  -- An upsert of a history that is already there is not a new one.
  if exists (select 1 from crop_histories where id = new.id) then return new; end if;
  if (select count(*) from crop_histories where owner_id = new.owner_id) >= history_limit() then
    raise exception 'history_limit';
  end if;
  return new;
end $$;
drop trigger if exists history_limit on crop_histories;
create trigger history_limit before insert on crop_histories
  for each row execute function trg_history_limit();

-- 2. Photos ----------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('history-photos', 'history-photos', false, 10485760,
  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- The owner, or their family helper, in the owner's folder only.
drop policy if exists "read own history photos" on storage.objects;
create policy "read own history photos" on storage.objects for select to authenticated
  using (bucket_id = 'history-photos'
    and ((storage.foldername(name))[1] = auth.uid()::text
      or public.can_act_for((storage.foldername(name))[1])));
drop policy if exists "upload own history photos" on storage.objects;
create policy "upload own history photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'history-photos'
    and ((storage.foldername(name))[1] = auth.uid()::text
      or public.can_act_for((storage.foldername(name))[1])));
drop policy if exists "delete own history photos" on storage.objects;
create policy "delete own history photos" on storage.objects for delete to authenticated
  using (bucket_id = 'history-photos'
    and ((storage.foldername(name))[1] = auth.uid()::text
      or public.can_act_for((storage.foldername(name))[1])));

-- 3. Reminder ----------------------------------------------------------------
create or replace function history_morning() returns int
language plpgsql security definer set search_path = public as $$
declare
  today date := (now() at time zone 'Asia/Kolkata')::date;
  n int;
begin
  insert into notifications (user_id, kind, data)
    select h.owner_id, 'history_photo', jsonb_build_object(
      'n', count(*), 'names', left(string_agg(h.name, ', ' order by h.name), 200))
    from crop_histories h
    join profiles p on p.id = h.owner_id and not p.blocked
    where h.next_photo_on in (today, today - 3)
    group by h.owner_id;
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function history_morning() from public, anon, authenticated;

do $$
begin
  if to_regclass('cron.job') is null then
    raise notice 'pg_cron not installed; run select history_morning() yourself';
    return;
  end if;
  -- 06:00 IST = 00:30 UTC.
  execute 'select cron.schedule($1, $2, $3)'
    using 'history-morning', '30 0 * * *', 'select history_morning()';
end $$;

create or replace function notify_category(k text) returns text
language sql immutable as $$
  select case
    when k in ('lot_new', 'lot_new_pepper') then 'lots'
    when k like 'quote%' or k in ('lot_sold_price', 'lot_closing', 'lot_auto_closed') then 'deals'
    when k like 'booking%' or k like 'group%' then 'store'
    when k like 'labour%' then 'labour'
    when k like 'dryer%' then 'dryer'
    when k in ('task_new', 'worker_reply') then 'workers'
    when k in ('advisor_reply', 'case_new') then 'advisor'
    when k in ('announcement', 'post_new') then 'news'
    when k like 'price%' then 'prices'
    when k in ('todo_today', 'history_photo') then 'todo'
    when k = 'weather_alert' then 'weather'
    when k like 'staff%' then 'staff'
    else null  -- account, payment, GST, support and complaint messages always come
  end
$$;
