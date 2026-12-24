-- Sharing a cardamom history with an advisor (Jinu, 2026-12-24).
--
-- 1. The planter shares one history, or one farm (all its histories, also
--    those started later), with one advisor, and can stop at any time.
-- 2. An advisor can ask for a history, only from a planter who sent a
--    question. Nothing is visible until the planter agrees.
-- 3. The advisor can write advice into a shared history.
-- All writes go through the functions below.

create table if not exists history_shares (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  advisor_id uuid not null references profiles(id) on delete cascade,
  advisor_name text not null default '',
  history_id uuid references crop_histories(id) on delete cascade,
  farm_id uuid references farms(id) on delete cascade,
  note text not null default '' check (length(note) <= 1000),
  created_at timestamptz not null default now(),
  check (num_nonnulls(history_id, farm_id) = 1),
  unique (advisor_id, history_id),
  unique (advisor_id, farm_id)
);
create index if not exists history_shares_owner on history_shares (owner_id);
create index if not exists history_shares_history on history_shares (history_id);
create index if not exists history_shares_farm on history_shares (farm_id);

create table if not exists history_requests (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  advisor_id uuid not null references profiles(id) on delete cascade,
  advisor_name text not null default '',
  case_id uuid not null references advisory_cases(id) on delete cascade,
  note text not null default '' check (length(note) <= 1000),
  status text not null default 'open' check (status in ('open', 'shared', 'declined')),
  created_at timestamptz not null default now(),
  -- One request for one question: no repeated asking after a "no".
  unique (case_id, advisor_id)
);
create index if not exists history_requests_owner on history_requests (owner_id) where status = 'open';

alter table history_shares enable row level security;
alter table history_requests enable row level security;
drop policy if exists "both sides read shares" on history_shares;
create policy "both sides read shares" on history_shares for select to authenticated
  using (owner_id = auth.uid() or advisor_id = auth.uid());
drop policy if exists "owner stops sharing" on history_shares;
create policy "owner stops sharing" on history_shares for delete to authenticated
  using (owner_id = auth.uid());
drop policy if exists "both sides read requests" on history_requests;
create policy "both sides read requests" on history_requests for select to authenticated
  using (owner_id = auth.uid() or advisor_id = auth.uid());
revoke all on history_shares, history_requests from anon, authenticated;
grant select, delete on history_shares to authenticated;
grant select on history_requests to authenticated;
grant all on history_shares, history_requests to service_role;

-- True when the signed-in advisor may read this history now. Ends at once
-- when the planter stops sharing or the advisor loses the role.
create or replace function history_shared(p_history uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select (is_staff() or is_officer()) and exists (
    select 1 from crop_histories h
    join history_shares s on s.owner_id = h.owner_id and s.advisor_id = auth.uid()
     and (s.history_id = h.id or s.farm_id = h.farm_id)
    where h.id = p_history)
$$;

-- The same for a photo: it must belong to an entry of a shared history.
create or replace function history_photo_shared(p_name text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare e crop_history_entries;
begin
  if p_name !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}_[A-Za-z0-9]+\.jpg$' then return false; end if;
  select * into e from crop_history_entries
    where id = left(split_part(p_name, '/', 2), 36)::uuid;
  return found and e.owner_id::text = split_part(p_name, '/', 1)
    and p_name = any (e.photos) and history_shared(e.history_id);
end $$;

drop policy if exists "advisor reads shared histories" on crop_histories;
create policy "advisor reads shared histories" on crop_histories for select to authenticated
  using (history_shared(id));
drop policy if exists "advisor reads shared entries" on crop_history_entries;
create policy "advisor reads shared entries" on crop_history_entries for select to authenticated
  using (history_shared(history_id));
drop policy if exists "advisor reads shared history photos" on storage.objects;
create policy "advisor reads shared history photos" on storage.objects for select to authenticated
  using (bucket_id = 'history-photos' and public.history_photo_shared(name));

-- Advisors a planter can share with (no phone numbers here).
create or replace function history_advisors() returns table (id uuid, name text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name from profiles p
  where p.role::text = 'advisor' and not p.blocked and auth.uid() is not null
  order by p.full_name
$$;

create or replace function share_history(
  p_advisor uuid, p_history uuid default null, p_farm uuid default null, p_note text default '')
returns void language plpgsql security definer set search_path = public as $$
declare
  a profiles;
  what text;
begin
  if num_nonnulls(p_history, p_farm) <> 1 then raise exception 'one history or one farm'; end if;
  select * into a from profiles
    where id = p_advisor and role::text in ('advisor', 'officer', 'admin') and not blocked;
  if not found or a.id = auth.uid() then raise exception 'not an advisor'; end if;
  -- Officers and admins only when they asked for it.
  if a.role::text <> 'advisor' and not exists (select 1 from history_requests
      where owner_id = auth.uid() and advisor_id = a.id) then
    raise exception 'not an advisor';
  end if;
  if p_history is not null then
    select h.name into what from crop_histories h where h.id = p_history and h.owner_id = auth.uid();
  else
    select coalesce(nullif(trim(f.name), ''), f.panchayat, '') into what
      from farms f where f.id = p_farm and f.owner_id = auth.uid();
  end if;
  if what is null then raise exception 'not yours'; end if;
  update history_requests set status = 'shared'
    where owner_id = auth.uid() and advisor_id = a.id and status = 'open';
  -- Sharing the same thing again only renews the note.
  if exists (select 1 from history_shares where advisor_id = a.id
      and (history_id = p_history or farm_id = p_farm)) then
    update history_shares set note = left(trim(coalesce(p_note, '')), 1000)
      where advisor_id = a.id and (history_id = p_history or farm_id = p_farm);
    return;
  end if;
  insert into history_shares (owner_id, advisor_id, advisor_name, history_id, farm_id, note)
    values (auth.uid(), a.id, a.full_name, p_history, p_farm, left(trim(coalesce(p_note, '')), 1000));
  perform notify(a.id, 'history_shared', jsonb_build_object(
    'name', (select full_name from profiles where id = auth.uid()), 'plot', what));
end $$;

create or replace function request_history(p_case uuid, p_note text default '') returns void
language plpgsql security definer set search_path = public as $$
declare
  c advisory_cases;
  n text;
begin
  if not (is_staff() or is_officer()) then raise exception 'staff only'; end if;
  select * into c from advisory_cases where id = p_case;
  if not found or c.planter_id = auth.uid() then raise exception 'no such question'; end if;
  select full_name into n from profiles where id = auth.uid();
  insert into history_requests (owner_id, advisor_id, advisor_name, case_id, note)
    values (c.planter_id, auth.uid(), n, c.id, left(trim(coalesce(p_note, '')), 1000))
    on conflict (case_id, advisor_id) do nothing;
  if found then
    perform notify(c.planter_id, 'history_request', jsonb_build_object('name', n));
  end if;
end $$;

create or replace function decline_history_request(p_request uuid) returns void
language sql security definer set search_path = public as $$
  update history_requests set status = 'declined'
    where id = p_request and owner_id = auth.uid() and status = 'open'
$$;

-- Everything shared with the signed-in advisor, with the farm's crop
-- details. No GPS point, phone number, wages or work sheet.
create or replace function shared_histories() returns table (
  history jsonb, planter_name text, note text, shared_at timestamptz,
  farm_name text, place text, acres numeric, plants int)
language sql stable security definer set search_path = public as $$
  select distinct on (h.id) to_jsonb(h), p.full_name, s.note, s.created_at,
    f.name::text, f.panchayat::text, pl.acres::numeric, pl.plants
  from history_shares s
  join crop_histories h on h.owner_id = s.owner_id
   and (s.history_id = h.id or s.farm_id = h.farm_id)
  join profiles p on p.id = h.owner_id
  left join farms f on f.id = h.farm_id
  left join lateral (select x.acres, x.plants from plots x
    where x.farm_id = f.id and x.crop::text = 'cardamom' limit 1) pl on true
  where s.advisor_id = auth.uid() and (is_staff() or is_officer())
  order by h.id, s.created_at desc
$$;

create or replace function advise_history(p_history uuid, p_text text) returns void
language plpgsql security definer set search_path = public as $$
declare
  h crop_histories;
  n text;
begin
  if not history_shared(p_history) then raise exception 'not shared'; end if;
  if length(trim(coalesce(p_text, ''))) = 0 then raise exception 'empty'; end if;
  select * into h from crop_histories where id = p_history;
  select full_name into n from profiles where id = auth.uid();
  insert into crop_history_entries (history_id, owner_id, day, kind, title, note)
    values (h.id, h.owner_id, (now() at time zone 'Asia/Kolkata')::date, 'advice',
      left(n, 300), left(trim(p_text), 2000));
  perform notify(h.owner_id, 'history_advice', jsonb_build_object('name', n, 'plot', h.name));
end $$;

revoke all on function history_shared(uuid), history_photo_shared(text), history_advisors(),
  share_history(uuid, uuid, uuid, text), request_history(uuid, text),
  decline_history_request(uuid), shared_histories(), advise_history(uuid, text) from public, anon;
grant execute on function history_shared(uuid), history_photo_shared(text), history_advisors(),
  share_history(uuid, uuid, uuid, text), request_history(uuid, text),
  decline_history_request(uuid), shared_histories(), advise_history(uuid, text)
  to authenticated, service_role;

create or replace function notify_category(k text) returns text
language sql immutable as $$
  select case
    when k in ('lot_new', 'lot_new_pepper') then 'lots'
    when k like 'quote%' or k in ('lot_sold_price', 'lot_closing', 'lot_auto_closed') then 'deals'
    when k like 'booking%' or k like 'group%' then 'store'
    when k like 'labour%' then 'labour'
    when k like 'dryer%' then 'dryer'
    when k in ('task_new', 'worker_reply') then 'workers'
    when k in ('advisor_reply', 'case_new', 'history_request', 'history_shared', 'history_advice') then 'advisor'
    when k in ('announcement', 'post_new') then 'news'
    when k like 'price%' then 'prices'
    when k in ('todo_today', 'history_photo') then 'todo'
    when k = 'weather_alert' then 'weather'
    when k like 'staff%' then 'staff'
    else null  -- account, payment, GST, support and complaint messages always come
  end
$$;
