-- Fixes from the full app audit before the Play Store release (22-12-2026).
--
-- 1. Farm join codes are 6 digits. Limit wrong tries (10 an hour per
--    account) so nobody can guess their way into another planter's farm.
-- 2. Public photo buckets take only images up to 10 MB (the app sends JPEGs
--    of 1-2 MB). Post and support files: up to 10 MB.
-- 3. AI photo check: the diagnose function now reserves the scan before it
--    calls the model (begin_scan) and gives it back only if the model gave
--    no answer (cancel_scan, server only). Before, several requests sent at
--    the same moment could all pass the daily limit.

-- 1. Join code tries -------------------------------------------------------

create table if not exists join_attempts (
  user_id uuid not null references profiles(id) on delete cascade,
  at timestamptz not null default now()
);
create index if not exists join_attempts_user_at on join_attempts (user_id, at);
alter table join_attempts enable row level security;
-- No policies: only join_farm (security definer) reads and writes it.
revoke all on join_attempts from anon, authenticated;

create or replace function join_farm(code text, name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  f uuid;
  v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'not signed in'; end if;
  delete from join_attempts where user_id = v_uid and at < now() - interval '1 day';
  if (select count(*) from join_attempts
       where user_id = v_uid and at > now() - interval '1 hour') >= 10 then
    raise exception 'too many tries';
  end if;
  select id into f from farms where join_code = trim(code);
  if f is null then
    insert into join_attempts (user_id) values (v_uid);
    return null;
  end if;
  insert into farm_workers (farm_id, worker_id, worker_name) values (f, v_uid, name)
    on conflict (farm_id, worker_id) do update set worker_name = excluded.worker_name;
  return f;
end $$;

revoke execute on function join_farm(text, text) from public, anon;
grant execute on function join_farm(text, text) to authenticated, service_role;

-- 2. Storage limits --------------------------------------------------------

update storage.buckets
   set file_size_limit = 10485760,
       allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
 where id in ('lot-photos', 'case-photos', 'dryer-photos');

update storage.buckets
   set file_size_limit = 10485760
 where id in ('post-files', 'support-files');

-- 3. AI photo check: reserve, then give back on failure ---------------------

-- Returns {ok, status, ticket, follow_up}. ok=false means the daily limit is
-- used up; status is the same {limit, used, left, allowed} as scan_status.
create or replace function begin_scan(p_follow_up boolean default false)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_open bigint;
  v_id bigint;
begin
  if v_uid is null then raise exception 'not signed in'; end if;
  perform pg_advisory_xact_lock(hashtext('scan:' || v_uid::text));
  if p_follow_up then
    v_open := _open_follow_up(v_uid);
    if v_open is not null then
      update photo_scans set follow_up_used = true where id = v_open;
      return jsonb_build_object('ok', true, 'ticket', v_open,
        'follow_up', true, 'status', scan_status(false));
    end if;
  end if;
  if scans_today(v_uid) >= coalesce(scan_daily_limit(v_uid), 1) then
    return jsonb_build_object('ok', false, 'status', scan_status(false));
  end if;
  insert into photo_scans (user_id) values (v_uid) returning id into v_id;
  return jsonb_build_object('ok', true, 'ticket', v_id,
    'follow_up', false, 'status', scan_status(false));
end $$;

-- Gives a reserved scan back when the model gave no answer. Only the
-- diagnose function (service role) may call it, so users cannot wipe their
-- own count.
create or replace function cancel_scan(p_user uuid, p_ticket bigint, p_follow_up boolean)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_follow_up then
    update photo_scans set follow_up_used = false
     where id = p_ticket and user_id = p_user;
  else
    delete from photo_scans
     where id = p_ticket and user_id = p_user
       and created_at > now() - interval '15 minutes';
  end if;
end $$;

revoke all on function begin_scan(boolean) from public, anon;
grant execute on function begin_scan(boolean) to authenticated, service_role;
revoke all on function cancel_scan(uuid, bigint, boolean) from public, anon, authenticated;
grant execute on function cancel_scan(uuid, bigint, boolean) to service_role;
