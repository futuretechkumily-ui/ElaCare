-- Supabase Security Advisor warnings (export of 30-12-2026).

-- 1. Trigger functions run by themselves when a row changes; nobody needs to
--    call them through the API (/rest/v1/rpc/trg_...). A trigger still fires
--    without EXECUTE, so take it away from everyone but the owner.
do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.prorettype = 'trigger'::regtype
      and not exists (select 1 from pg_depend d
                      where d.objid = p.oid and d.deptype = 'e')
  loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
  end loop;
end $$;

-- 2. Fixed search_path on the helper functions that had none.
do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = any (array[
        'acting_whoami', 'advisor_max_planters', 'geo_metres', 'gstin_valid',
        'km_between', 'lots_mark_sold_at', 'notify_category', 'phone10',
        'plan_play_product', 'plan_price', 'plan_trial_days', 'real_uid',
        'storage_folder', 'trg_lot_activity', 'trg_media_touch'])
      and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c
                      where c like 'search_path=%')
  loop
    execute format('alter function %s set search_path = public, extensions', f.sig);
  end loop;
end $$;

-- 3. Public photo buckets: a picture opens by its public link without any
--    policy, so the open SELECT policies only let anyone list every file.
--    The app never lists these buckets.
drop policy if exists "lot photos readable" on storage.objects;
drop policy if exists "dryer photos readable" on storage.objects;
drop policy if exists "post files readable" on storage.objects;

-- Left as they are, on purpose:
--  * is_admin, is_staff, is_officer, can_post, can_act_for,
--    my_helped_accounts, my_invite: used inside table rules, so every
--    signed-in or anonymous request must be able to run them; they only
--    answer about the caller.
--  * elacare_pre_request: runs before every API request, anonymous too.
--  * the other signed-in functions are the app's own actions (RPC).
--  * st_estimatedextent, postgis in public, spatial_ref_sys: PostGIS.
--  * leaked password protection: the app logs in with OTP, no passwords.
