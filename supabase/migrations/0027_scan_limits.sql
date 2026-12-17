-- AI photo check limit per user per day (India time): paid plan or trial 4,
-- otherwise 1; advisors and admins are not limited. The diagnose Edge
-- Function checks before calling the model and records only a scan that
-- got an answer. The one follow-up re-check with extra photos is part of
-- the same scan (once, within an hour).

create table if not exists photo_scans (
  id bigint generated always as identity primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  day date not null default (now() at time zone 'Asia/Kolkata')::date,
  follow_up_used boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists photo_scans_user_day on photo_scans (user_id, day);
alter table photo_scans enable row level security;
drop policy if exists "read own scans" on photo_scans;
create policy "read own scans" on photo_scans
  for select using (user_id = auth.uid() or is_admin());
revoke insert, update, delete on photo_scans from anon, authenticated;
grant select on photo_scans to authenticated;
grant all on photo_scans to service_role;

create or replace function scan_daily_limit(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select case
    when p.role::text in ('advisor', 'admin') then 1000
    when plan_price(p.role::text) is null then 1
    when s.user_id is null then 4 -- trial not started yet
    when s.paid_until > now() or s.trial_ends_at > now()
      or exists (select 1 from payments
                  where user_id = p_user and status = 'pending') then 4
    else 1
  end
  from profiles p
  left join subscriptions s on s.user_id = p.id
  where p.id = p_user
$$;

create or replace function scans_today(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from photo_scans
   where user_id = p_user
     and day = (now() at time zone 'Asia/Kolkata')::date
$$;

-- The user's latest scan, when it is from the last hour and its free
-- follow-up is unused.
create or replace function _open_follow_up(p_user uuid) returns bigint
language sql stable security definer set search_path = public as $$
  select id from (
    select id, follow_up_used, created_at from photo_scans
     where user_id = p_user
     order by created_at desc, id desc limit 1
  ) last
  where not last.follow_up_used
    and last.created_at > now() - interval '1 hour'
$$;

-- {limit, used, left, allowed} for the caller.
create or replace function scan_status(p_follow_up boolean default false)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  v_limit int := coalesce(scan_daily_limit(auth.uid()), 1);
  v_used int := scans_today(auth.uid());
begin
  return jsonb_build_object(
    'limit', v_limit,
    'used', v_used,
    'left', greatest(v_limit - v_used, 0),
    'allowed', v_used < v_limit
      or (p_follow_up and _open_follow_up(auth.uid()) is not null));
end $$;

-- Called after the model answered. A follow-up uses the open scan's
-- re-check instead of a new scan.
create or replace function record_scan(p_follow_up boolean default false)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_open bigint;
begin
  perform pg_advisory_xact_lock(hashtext('scan:' || auth.uid()::text));
  if p_follow_up then
    v_open := _open_follow_up(auth.uid());
    if v_open is not null then
      update photo_scans set follow_up_used = true where id = v_open;
      return scan_status(false);
    end if;
  end if;
  insert into photo_scans (user_id) values (auth.uid());
  return scan_status(false);
end $$;

revoke all on function scan_daily_limit(uuid) from public, anon, authenticated;
revoke all on function scans_today(uuid) from public, anon, authenticated;
revoke all on function _open_follow_up(uuid) from public, anon, authenticated;
revoke all on function scan_status(boolean) from public, anon;
revoke all on function record_scan(boolean) from public, anon;
grant execute on function scan_status(boolean) to authenticated, service_role;
grant execute on function record_scan(boolean) to authenticated, service_role;
