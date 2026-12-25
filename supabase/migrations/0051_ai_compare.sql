-- Cardamom history phase 2 (Jinu, 2026-12-25): AI says what changed between
-- two photo sets of the same plant or plot.
--
-- The app calls the Edge Function compare-photos. It reserves one compare
-- with begin_compare() as the signed-in user (so the plan and the owner are
-- checked here), reads the photos with the service role, asks the model and
-- writes the answer into the reserved row. A compare that gets no answer is
-- marked failed and does not count.
--
-- Limit: compare_limit() a calendar month (India time) in the trial or a
-- paid plan; none in the free plan.

create table if not exists history_ai_compares (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  history_id uuid not null references crop_histories(id) on delete cascade,
  then_id uuid not null references crop_history_entries(id) on delete cascade,
  now_id uuid not null references crop_history_entries(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'done', 'failed')),
  lang text not null default 'en' check (length(lang) <= 5),
  model text,
  result jsonb,
  created_at timestamptz not null default now()
);
create index if not exists history_ai_compares_owner
  on history_ai_compares (owner_id, created_at);
create index if not exists history_ai_compares_history
  on history_ai_compares (history_id, created_at);

alter table history_ai_compares enable row level security;

-- Read only: rows are written by begin_compare() and the Edge Function.
drop policy if exists "read own ai compares" on history_ai_compares;
create policy "read own ai compares" on history_ai_compares for select
  to authenticated using (owner_id = auth.uid());

grant select on history_ai_compares to authenticated;
grant all on history_ai_compares to service_role;

-- Compares a month: 2 in the trial or a paid plan, none in the free plan.
-- Advisors and admins (scan limit 1000) get 2 as well, for trying it out.
create or replace function compare_limit(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select case when coalesce(scan_daily_limit(p_user), 1) >= 4 then 2 else 0 end
$$;
revoke all on function compare_limit(uuid) from public, anon, authenticated;

-- Compares that count this month: answered ones, and ones still running
-- (for 10 minutes at most, so a crashed call does not use one up).
create or replace function compares_this_month(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from history_ai_compares
  where owner_id = p_user
    and created_at >= (date_trunc('month', now() at time zone 'Asia/Kolkata')
                       at time zone 'Asia/Kolkata')
    and (status = 'done'
         or (status = 'pending' and created_at > now() - interval '10 minutes'))
$$;
revoke all on function compares_this_month(uuid) from public, anon, authenticated;

create or replace function compare_status() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'used', compares_this_month(auth.uid()),
    'limit', compare_limit(auth.uid()))
$$;
revoke all on function compare_status() from public, anon;
grant execute on function compare_status() to authenticated, service_role;

-- Reserves one compare of two photo sets of the caller's own history.
-- Returns {ok, ticket, used, limit}; ok false with reason 'limit' when the
-- month's compares are used up.
create or replace function begin_compare(
  p_history uuid, p_then uuid, p_now uuid, p_lang text default 'en'
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  lim int;
  used int;
  ticket uuid;
begin
  if uid is null then raise exception 'not signed in'; end if;
  if p_then = p_now then raise exception 'same photo set'; end if;
  if not exists (select 1 from crop_histories
                 where id = p_history and owner_id = uid) then
    raise exception 'not your history';
  end if;
  if (select count(*) from crop_history_entries
      where id in (p_then, p_now) and history_id = p_history
        and owner_id = uid and kind = 'photo'
        and cardinality(photos) > 0) <> 2 then
    raise exception 'photo sets not found';
  end if;

  perform pg_advisory_xact_lock(hashtext('compare:' || uid::text));
  lim := compare_limit(uid);
  used := compares_this_month(uid);
  if used >= lim then
    return jsonb_build_object('ok', false, 'reason', 'limit',
      'used', used, 'limit', lim);
  end if;
  insert into history_ai_compares (owner_id, history_id, then_id, now_id, lang)
  values (uid, p_history, p_then, p_now, left(coalesce(p_lang, 'en'), 5))
  returning id into ticket;
  return jsonb_build_object('ok', true, 'ticket', ticket,
    'used', used + 1, 'limit', lim);
end $$;
revoke all on function begin_compare(uuid, uuid, uuid, text) from public, anon;
grant execute on function begin_compare(uuid, uuid, uuid, text)
  to authenticated, service_role;
