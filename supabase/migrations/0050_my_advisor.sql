-- "My advisor" (Jinu, 2026-12-24).
--
-- 1. Soil tests belong to a farm.
-- 2. A planter keeps one advisor, who sees the chosen farms until the planter
--    stops it: histories, soil tests and, only when switched on, picking
--    weight. Never wages, workers, phone numbers or the map point.
-- 3. The advisor sends suggestions at any time; the planter answers done /
--    not doing, or asks. What was done goes into the history.
-- 4. Photos of questions to an advisor are private.
-- All writes of 2 and 3 go through the functions below.

-- 1. Soil tests ----------------------------------------------------------
alter table soil_tests add column if not exists farm_id uuid references farms(id) on delete set null;
drop policy if exists "planter manages own soil tests" on soil_tests;
create policy "planter manages own soil tests" on soil_tests for all
  using (planter_id = auth.uid())
  with check (planter_id = auth.uid() and (farm_id is null or exists (
    select 1 from farms f where f.id = farm_id and f.owner_id = auth.uid())));

-- 2. The link ------------------------------------------------------------
create table if not exists advisor_links (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references profiles(id) on delete cascade,
  advisor_id uuid not null references profiles(id) on delete cascade,
  advisor_name text not null default '',
  -- Every farm, also later ones and records without a farm; or only farm_ids.
  all_farms boolean not null default true,
  farm_ids uuid[] not null default '{}',
  share_yield boolean not null default false,
  status text not null default 'pending' check (status in ('pending', 'active')),
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  -- When the advisor last opened this planter.
  seen_at timestamptz,
  check (all_farms or cardinality(farm_ids) > 0),
  -- The daily sheet has no farm, so its weights can't be split by farm.
  check (all_farms or not share_yield)
);
create index if not exists advisor_links_advisor on advisor_links (advisor_id);
alter table advisor_links enable row level security;
drop policy if exists "both sides read link" on advisor_links;
create policy "both sides read link" on advisor_links for select to authenticated
  using (owner_id = auth.uid() or advisor_id = auth.uid());
revoke all on advisor_links from anon, authenticated;
grant select on advisor_links to authenticated;
grant all on advisor_links to service_role;

-- True when the signed-in advisor is this planter's advisor now.
create or replace function advisor_linked(p_owner uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select (is_staff() or is_officer()) and exists (select 1 from advisor_links
    where owner_id = p_owner and advisor_id = auth.uid() and status = 'active')
$$;

-- The same for one farm of the planter.
create or replace function advisor_sees(p_owner uuid, p_farm uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select (is_staff() or is_officer()) and exists (select 1 from advisor_links
    where owner_id = p_owner and advisor_id = auth.uid() and status = 'active'
      and (all_farms or p_farm = any (farm_ids)))
$$;

-- Histories, entries and photos (0049) open through this one function.
create or replace function history_shared(p_history uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select (is_staff() or is_officer()) and exists (
    select 1 from crop_histories h
    where h.id = p_history and (
      advisor_sees(h.owner_id, h.farm_id)
      or exists (select 1 from history_shares s
        where s.owner_id = h.owner_id and s.advisor_id = auth.uid()
          and (s.history_id = h.id or s.farm_id = h.farm_id))))
$$;

create or replace function shared_histories() returns table (
  history jsonb, planter_name text, note text, shared_at timestamptz,
  farm_name text, place text, acres numeric, plants int)
language sql stable security definer set search_path = public as $$
  select distinct on (h.id) to_jsonb(h), p.full_name, s.note, s.at,
    f.name::text, f.panchayat::text, pl.acres::numeric, pl.plants
  from (
    select owner_id, history_id, farm_id, false as every, note, created_at as at
      from history_shares where advisor_id = auth.uid()
    union all
    select l.owner_id, null, x.farm, l.all_farms, '', l.accepted_at
      from advisor_links l
      left join lateral unnest(l.farm_ids) x(farm) on not l.all_farms
      where l.advisor_id = auth.uid() and l.status = 'active'
  ) s
  join crop_histories h on h.owner_id = s.owner_id
   and (s.every or s.history_id = h.id or s.farm_id = h.farm_id)
  join profiles p on p.id = h.owner_id
  left join farms f on f.id = h.farm_id
  left join lateral (select x.acres, x.plants from plots x
    where x.farm_id = f.id and x.crop::text = 'cardamom' limit 1) pl on true
  where is_staff() or is_officer()
  order by h.id, (s.note <> '') desc, s.at desc
$$;

drop policy if exists "advisor reads linked soil tests" on soil_tests;
create policy "advisor reads linked soil tests" on soil_tests for select to authenticated
  using (advisor_sees(planter_id, farm_id));

-- Most planters one advisor takes.
create or replace function advisor_max_planters() returns int
language sql immutable as $$ select 50 $$;

create or replace function link_advisors() returns table (id uuid, name text, is_full boolean)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name,
    (select count(*) from advisor_links l where l.advisor_id = p.id) >= advisor_max_planters()
  from profiles p
  where p.role::text = 'advisor' and not p.blocked and auth.uid() is not null
    and p.id <> auth.uid()
  order by p.full_name
$$;

-- Asks an advisor, or changes what the present advisor may see.
create or replace function set_my_advisor(
  p_advisor uuid, p_all boolean, p_farms uuid[] default '{}', p_yield boolean default false)
returns void language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  a profiles;
  l advisor_links;
  v_farms uuid[] := '{}';
begin
  if me is null then raise exception 'not signed in'; end if;
  perform pg_advisory_xact_lock(hashtext('advisor:' || p_advisor::text));
  if not p_all then
    select coalesce(array_agg(id), '{}') into v_farms from farms
      where owner_id = me and id = any (coalesce(p_farms, '{}'));
    if cardinality(v_farms) = 0 then raise exception 'no_farm'; end if;
  end if;
  select * into l from advisor_links where owner_id = me;
  if found then
    if l.advisor_id <> p_advisor then raise exception 'one_advisor'; end if;
    update advisor_links set all_farms = p_all, farm_ids = v_farms,
      share_yield = p_all and coalesce(p_yield, false) where id = l.id;
    return;
  end if;
  select * into a from profiles where id = p_advisor and role::text = 'advisor' and not blocked;
  if not found or a.id = me then raise exception 'not an advisor'; end if;
  -- Part of the yearly plan and the trial.
  if coalesce(scan_daily_limit(me), 1) < 4 then raise exception 'plan_needed'; end if;
  if (select count(*) from advisor_links where advisor_id = a.id) >= advisor_max_planters() then
    raise exception 'advisor_full';
  end if;
  insert into advisor_links (owner_id, advisor_id, advisor_name, all_farms, farm_ids, share_yield)
    values (me, a.id, a.full_name, p_all, v_farms, p_all and coalesce(p_yield, false));
  perform notify(a.id, 'my_advisor_new', jsonb_build_object(
    'name', (select full_name from profiles where id = me)));
end $$;

create or replace function accept_planter(p_owner uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not (is_staff() or is_officer()) then raise exception 'staff only'; end if;
  update advisor_links set status = 'active', accepted_at = now()
    where owner_id = p_owner and advisor_id = auth.uid() and status = 'pending';
  if found then
    perform notify(p_owner, 'my_advisor_ok', jsonb_build_object(
      'name', (select full_name from profiles where id = auth.uid())));
  end if;
end $$;

-- Either side ends it, at once. A planter who takes back a question that was
-- not answered yet tells nobody.
create or replace function end_advisor_link(p_link uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  l advisor_links;
  n text;
begin
  delete from advisor_links
    where id = p_link and (owner_id = auth.uid() or advisor_id = auth.uid())
    returning * into l;
  if l.id is null then return; end if;
  select full_name into n from profiles where id = auth.uid();
  if auth.uid() = l.advisor_id then
    perform notify(l.owner_id, case when l.status = 'pending'
      then 'my_advisor_no' else 'my_advisor_end' end, jsonb_build_object('name', n));
  elsif l.status = 'active' then
    perform notify(l.advisor_id, 'my_advisor_end', jsonb_build_object('name', n));
  end if;
end $$;

-- 3. Suggestions ---------------------------------------------------------
-- When the planter did it, the history entry gets the suggestion's own id,
-- so the two stay together and nothing is written twice.
create table if not exists advisor_suggestions (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  advisor_id uuid references profiles(id) on delete set null,
  advisor_name text not null default '',
  farm_id uuid references farms(id) on delete set null,
  history_id uuid references crop_histories(id) on delete set null,
  kind text not null check (kind in ('spray', 'fertilizer', 'soil', 'water', 'other')),
  title text not null check (length(trim(title)) between 1 and 200),
  dose text not null default '' check (length(dose) <= 200),
  water_l numeric(9,1) check (water_l > 0),
  due_on date,
  reason text not null default '' check (length(reason) <= 2000),
  status text not null default 'open' check (status in ('open', 'done', 'declined', 'withdrawn')),
  answered_at timestamptz,
  outcome text check (outcome in ('better', 'same', 'worse')),
  created_at timestamptz not null default now()
);
create index if not exists advisor_suggestions_owner on advisor_suggestions (owner_id, created_at desc);
create index if not exists advisor_suggestions_advisor on advisor_suggestions (advisor_id);

create table if not exists suggestion_messages (
  id uuid primary key default gen_random_uuid(),
  suggestion_id uuid not null references advisor_suggestions(id) on delete cascade,
  from_advisor boolean not null,
  text text not null check (length(trim(text)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists suggestion_messages_of on suggestion_messages (suggestion_id, created_at);

alter table advisor_suggestions enable row level security;
alter table suggestion_messages enable row level security;
drop policy if exists "planter and present advisor read" on advisor_suggestions;
create policy "planter and present advisor read" on advisor_suggestions for select to authenticated
  using (owner_id = auth.uid() or (advisor_id = auth.uid() and advisor_linked(owner_id)));
drop policy if exists "read with the suggestion" on suggestion_messages;
create policy "read with the suggestion" on suggestion_messages for select to authenticated
  using (exists (select 1 from advisor_suggestions s where s.id = suggestion_id));
revoke all on advisor_suggestions, suggestion_messages from anon, authenticated;
grant select on advisor_suggestions, suggestion_messages to authenticated;
grant all on advisor_suggestions, suggestion_messages to service_role;

create or replace function send_suggestion(
  p_owner uuid, p_kind text, p_title text, p_farm uuid default null,
  p_history uuid default null, p_dose text default '', p_water numeric default null,
  p_due date default null, p_reason text default '')
returns uuid language plpgsql security definer set search_path = public as $$
declare
  h crop_histories;
  v_farm uuid := p_farm;
  v_id uuid;
  n text;
begin
  if not advisor_linked(p_owner) then raise exception 'not linked'; end if;
  if p_history is not null then
    select * into h from crop_histories where id = p_history and owner_id = p_owner;
    if not found or not advisor_sees(p_owner, h.farm_id) then raise exception 'not shared'; end if;
    v_farm := h.farm_id;
  elsif p_farm is not null and not (advisor_sees(p_owner, p_farm)
      and exists (select 1 from farms where id = p_farm and owner_id = p_owner)) then
    raise exception 'not shared';
  end if;
  if (select count(*) from advisor_suggestions where owner_id = p_owner
      and advisor_id = auth.uid() and status = 'open') >= 30 then
    raise exception 'too_many_open';
  end if;
  select full_name into n from profiles where id = auth.uid();
  insert into advisor_suggestions (owner_id, advisor_id, advisor_name, farm_id, history_id,
      kind, title, dose, water_l, due_on, reason)
    values (p_owner, auth.uid(), n, v_farm, p_history, p_kind, trim(p_title),
      trim(coalesce(p_dose, '')), p_water, p_due, trim(coalesce(p_reason, '')))
    returning id into v_id;
  -- With a day, it is also in the planter's work plan (same id).
  if p_due is not null then
    begin
      insert into farm_tasks (id, owner_id, farm_id, title, note, start_day)
        values (v_id, p_owner, v_farm, left(trim(p_title), 120),
          nullif(left(concat_ws(' · ', n, nullif(trim(coalesce(p_dose, '')), '')), 1000), ''), p_due);
    exception when raise_exception then null; -- The work plan is full.
    end;
  end if;
  perform notify(p_owner, 'suggestion_new', jsonb_build_object('name', n, 'what', trim(p_title)));
  return v_id;
end $$;

-- The planter: done or not doing.
create or replace function answer_suggestion(p_id uuid, p_done boolean, p_note text default '')
returns void language plpgsql security definer set search_path = public as $$
declare
  s advisor_suggestions;
  today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  update advisor_suggestions
    set status = case when p_done then 'done' else 'declined' end, answered_at = now()
    where id = p_id and owner_id = auth.uid() and status = 'open' returning * into s;
  if s.id is null then return; end if;
  if length(trim(coalesce(p_note, ''))) > 0 then
    insert into suggestion_messages (suggestion_id, from_advisor, text)
      values (s.id, false, left(trim(p_note), 2000));
  end if;
  if p_done then
    update farm_tasks set done_days = array[today]
      where id = s.id and owner_id = s.owner_id and cardinality(done_days) = 0;
  else
    delete from farm_tasks where id = s.id and owner_id = s.owner_id;
  end if;
  if exists (select 1 from advisor_links where owner_id = s.owner_id
      and advisor_id = s.advisor_id and status = 'active') then
    perform notify(s.advisor_id, case when p_done then 'suggestion_done' else 'suggestion_no' end,
      jsonb_build_object('name', (select full_name from profiles where id = s.owner_id), 'what', s.title));
  end if;
end $$;

-- A question or an answer about a suggestion, from either side.
create or replace function say_on_suggestion(p_id uuid, p_text text) returns void
language plpgsql security definer set search_path = public as $$
declare
  s advisor_suggestions;
  by_advisor boolean;
begin
  select * into s from advisor_suggestions where id = p_id;
  if s.id is null then raise exception 'not found'; end if;
  by_advisor := s.advisor_id = auth.uid() and advisor_linked(s.owner_id);
  if not coalesce(by_advisor, false) and s.owner_id <> auth.uid() then raise exception 'not found'; end if;
  by_advisor := coalesce(by_advisor, false);
  if not by_advisor and not exists (select 1 from advisor_links where owner_id = s.owner_id
      and advisor_id = s.advisor_id and status = 'active') then
    raise exception 'ended';
  end if;
  insert into suggestion_messages (suggestion_id, from_advisor, text)
    values (s.id, by_advisor, trim(p_text));
  perform notify(case when by_advisor then s.owner_id else s.advisor_id end, 'suggestion_msg',
    jsonb_build_object('name', (select full_name from profiles where id = auth.uid()), 'what', s.title));
end $$;

-- The advisor takes back a suggestion not acted on yet. It stays readable.
create or replace function withdraw_suggestion(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare s advisor_suggestions;
begin
  update advisor_suggestions set status = 'withdrawn', answered_at = now()
    where id = p_id and advisor_id = auth.uid() and status = 'open'
      and advisor_linked(owner_id) returning * into s;
  if s.id is null then return; end if;
  delete from farm_tasks where id = s.id and owner_id = s.owner_id;
  perform notify(s.owner_id, 'suggestion_off', jsonb_build_object('name', s.advisor_name, 'what', s.title));
end $$;

-- "How did it go?" of a suggestion goes back to the advisor.
create or replace function trg_suggestion_outcome() returns trigger
language plpgsql security definer set search_path = public as $$
declare s advisor_suggestions;
begin
  update advisor_suggestions set outcome = new.outcome
    where id = new.about_id and owner_id = new.owner_id returning * into s;
  if s.id is not null and exists (select 1 from advisor_links where owner_id = s.owner_id
      and advisor_id = s.advisor_id and status = 'active') then
    perform notify(s.advisor_id, 'suggestion_result', jsonb_build_object(
      'name', (select full_name from profiles where id = s.owner_id), 'what', s.title));
  end if;
  return new;
end $$;
drop trigger if exists suggestion_outcome on crop_history_entries;
create trigger suggestion_outcome after insert on crop_history_entries
  for each row when (new.kind = 'result' and new.about_id is not null and new.outcome is not null)
  execute function trg_suggestion_outcome();

-- The advisor's planters, those with something new first. Before accepting,
-- only the name is given.
create or replace function my_planters() returns table (
  link_id uuid, owner_id uuid, name text, status text, all_farms boolean,
  share_yield boolean, farms jsonb, unseen int, last_at timestamptz)
language sql stable security definer set search_path = public as $$
  select l.id, l.owner_id, p.full_name, l.status, l.all_farms, l.share_yield,
    case when l.status = 'active' then f.list else '[]'::jsonb end,
    case when l.status = 'active' then n.unseen else 0 end,
    case when l.status = 'active' then n.last_at end
  from advisor_links l
  join profiles p on p.id = l.owner_id
  left join lateral (
    select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name, 'place', x.panchayat,
      'acres', pl.acres, 'plants', pl.plants) order by x.created_at), '[]') as list
    from farms x
    left join lateral (select y.acres, y.plants from plots y
      where y.farm_id = x.id and y.crop::text = 'cardamom' limit 1) pl on true
    where x.owner_id = l.owner_id and (l.all_farms or x.id = any (l.farm_ids))) f on true
  left join lateral (
    select count(*) filter (where t.at > coalesce(l.seen_at, '-infinity'))::int as unseen,
      max(t.at) as last_at
    from (
      select e.created_at as at from crop_history_entries e
        join crop_histories h on h.id = e.history_id
        where h.owner_id = l.owner_id and e.kind <> 'advice'
          and (l.all_farms or h.farm_id = any (l.farm_ids))
      union all
      select s.created_at from soil_tests s where s.planter_id = l.owner_id
        and (l.all_farms or s.farm_id = any (l.farm_ids))
      union all
      select s.answered_at from advisor_suggestions s where s.owner_id = l.owner_id
        and s.advisor_id = l.advisor_id and s.status in ('done', 'declined')
      union all
      select m.created_at from suggestion_messages m
        join advisor_suggestions s on s.id = m.suggestion_id
        where s.owner_id = l.owner_id and s.advisor_id = l.advisor_id and not m.from_advisor
    ) t) n on true
  where l.advisor_id = auth.uid() and (is_staff() or is_officer())
  order by (l.status = 'pending') desc, 8 desc, 9 desc nulls last, 3
$$;

create or replace function planter_seen(p_owner uuid) returns void
language sql security definer set search_path = public as $$
  update advisor_links set seen_at = now()
    where owner_id = p_owner and advisor_id = auth.uid() and status = 'active'
$$;

-- Kilos picked per month, only when the planter switched it on.
create or replace function planter_yield(p_owner uuid) returns table (
  month date, green_kg numeric, dry_kg numeric)
language sql stable security definer set search_path = public as $$
  select date_trunc('month', w.day)::date, sum(w.green_kg), sum(w.dry_kg)
  from work_days w
  where w.owner_id = p_owner and w.work_type = 'picking'
    and w.day > current_date - 366 and (w.green_kg is not null or w.dry_kg is not null)
    and advisor_linked(p_owner)
    and exists (select 1 from advisor_links l where l.owner_id = p_owner and l.share_yield)
  group by 1 order by 1 desc
$$;

revoke all on function advisor_linked(uuid), advisor_sees(uuid, uuid), link_advisors(),
  set_my_advisor(uuid, boolean, uuid[], boolean), accept_planter(uuid), end_advisor_link(uuid),
  send_suggestion(uuid, text, text, uuid, uuid, text, numeric, date, text),
  answer_suggestion(uuid, boolean, text), say_on_suggestion(uuid, text),
  withdraw_suggestion(uuid), my_planters(), planter_seen(uuid), planter_yield(uuid)
  from public, anon;
grant execute on function advisor_linked(uuid), advisor_sees(uuid, uuid), link_advisors(),
  set_my_advisor(uuid, boolean, uuid[], boolean), accept_planter(uuid), end_advisor_link(uuid),
  send_suggestion(uuid, text, text, uuid, uuid, text, numeric, date, text),
  answer_suggestion(uuid, boolean, text), say_on_suggestion(uuid, text),
  withdraw_suggestion(uuid), my_planters(), planter_seen(uuid), planter_yield(uuid)
  to authenticated, service_role;

-- Every six months: "this advisor still sees your farm".
create or replace function advisor_link_reminder() returns int
language plpgsql security definer set search_path = public as $$
declare
  today date := (now() at time zone 'Asia/Kolkata')::date;
  n int;
begin
  insert into notifications (user_id, kind, data)
    select owner_id, 'my_advisor_still', jsonb_build_object('name', advisor_name)
    from advisor_links
    where status = 'active' and today > (accepted_at at time zone 'Asia/Kolkata')::date
      and (today - (accepted_at at time zone 'Asia/Kolkata')::date) % 182 = 0;
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function advisor_link_reminder() from public, anon, authenticated;
do $$
begin
  if to_regclass('cron.job') is null then
    raise notice 'pg_cron not installed; run select advisor_link_reminder() yourself';
    return;
  end if;
  -- 10:00 IST = 04:30 UTC.
  execute 'select cron.schedule($1, $2, $3)'
    using 'advisor-link-reminder', '30 4 * * *', 'select advisor_link_reminder()';
end $$;

-- 4. Question photos -----------------------------------------------------
-- They could be opened by anyone with the link. Now only the planter (or
-- their helper), advisors, officers and admins.
update storage.buckets set public = false where id = 'case-photos';
drop policy if exists "case photos readable" on storage.objects;
create policy "case photos readable" on storage.objects for select to authenticated
  using (bucket_id = 'case-photos'
    and ((storage.foldername(name))[1] = auth.uid()::text
      or public.can_act_for((storage.foldername(name))[1])
      or public.is_staff() or public.is_officer()));

create or replace function notify_category(k text) returns text
language sql immutable as $$
  select case
    when k in ('lot_new', 'lot_new_pepper') then 'lots'
    when k like 'quote%' or k in ('lot_sold_price', 'lot_closing', 'lot_auto_closed') then 'deals'
    when k like 'booking%' or k like 'group%' then 'store'
    when k like 'labour%' then 'labour'
    when k like 'dryer%' then 'dryer'
    when k in ('task_new', 'worker_reply') then 'workers'
    -- Access to the farm's records and a medicine taken back always come.
    when k in ('my_advisor_still', 'suggestion_off') then null
    when k in ('advisor_reply', 'case_new', 'history_request', 'history_shared', 'history_advice')
      or k like 'my_advisor%' or k like 'suggestion%' then 'advisor'
    when k in ('announcement', 'post_new') then 'news'
    when k like 'price%' then 'prices'
    when k in ('todo_today', 'history_photo') then 'todo'
    when k = 'weather_alert' then 'weather'
    when k like 'staff%' then 'staff'
    else null  -- account, payment, GST, support and complaint messages always come
  end
$$;
