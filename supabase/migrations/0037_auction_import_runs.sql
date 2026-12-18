-- Auction prices: run the daily import three times (7 PM, 10 PM and next
-- morning 9 AM IST) so a late Spices Board update is still picked up, and
-- let an admin start an import from the app.
--
-- Both reuse the command of the existing cron job 'import-auction-prices'
-- (README "Automatic auction prices"), so the project URL and the secret
-- stay where they are.

create or replace function admin_import_auction() returns boolean
language plpgsql security definer set search_path = public as $$
declare
  cmd text;
begin
  if not is_admin() then
    raise exception 'admins only';
  end if;
  if to_regclass('cron.job') is null then
    return false;
  end if;
  execute 'select command from cron.job where jobname = $1'
    into cmd using 'import-auction-prices';
  if cmd is null then
    return false;
  end if;
  execute cmd;
  return true;
end $$;

revoke all on function admin_import_auction() from public;
grant execute on function admin_import_auction() to authenticated;

do $$
declare
  cmd text;
begin
  if to_regclass('cron.job') is null then
    raise notice 'pg_cron not installed; extra auction runs not scheduled';
    return;
  end if;
  execute 'select command from cron.job where jobname = $1'
    into cmd using 'import-auction-prices';
  if cmd is null then
    raise notice 'job import-auction-prices not found; extra runs not scheduled';
    return;
  end if;
  -- 22:00 IST and 09:00 IST (cron runs in UTC).
  execute 'select cron.schedule($1, $2, $3)'
    using 'import-auction-prices-night', '30 16 * * *', cmd;
  execute 'select cron.schedule($1, $2, $3)'
    using 'import-auction-prices-morning', '30 3 * * *', cmd;
end $$;
