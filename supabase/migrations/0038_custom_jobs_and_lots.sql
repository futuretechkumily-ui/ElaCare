-- Batch 5 (19-12-2026).

-- 1. Labour: a job can be "other work" with the planter's own name for it.
insert into labour_work_types (code, names, pay_basis, min_wage, sort) values
  ('other', '{"ml":"മറ്റ് ജോലി (ടൈപ്പ് ചെയ്യുക)","ta":"வேறு வேலை (தட்டச்சு செய்க)","hi":"अन्य काम (लिखें)","en":"Other work (type it)","or":"ଅନ୍ୟ କାମ (ଲେଖନ୍ତୁ)","bn":"অন্য কাজ (লিখুন)"}', 'day', 410, 99)
on conflict (code) do nothing;

alter table labour_jobs add column if not exists custom_work text
  check (custom_work is null or length(trim(custom_work)) between 2 and 60);

-- 2. Lots: an open lot with no new quote, answer or edit for 3 days closes
--    by itself. The planter is told 12 hours before, and when it closes.
alter table lots add column if not exists last_activity_at timestamptz not null default now();
alter table lots add column if not exists auto_closed boolean not null default false;
alter table lots add column if not exists warned_at timestamptz;

-- Planter edits or reopens: counts as activity (but not the closing job).
create or replace function trg_lot_activity() returns trigger
language plpgsql as $$
begin
  if coalesce(current_setting('elacare.lot_job', true), '') = 'on' then
    return new;
  end if;
  if new.status = 'open' then
    new.last_activity_at := now();
    new.warned_at := null;
    new.auto_closed := false;
  end if;
  return new;
end $$;

drop trigger if exists lots_activity on lots;
create trigger lots_activity before update on lots
  for each row execute function trg_lot_activity();

-- New quote or a change to a quote: activity on its lot.
create or replace function trg_quote_lot_activity() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update lots set last_activity_at = now(), warned_at = null
   where id = new.lot_id and status = 'open';
  return new;
end $$;

drop trigger if exists quotes_lot_activity on quotes;
create trigger quotes_lot_activity after insert or update on quotes
  for each row execute function trg_quote_lot_activity();

create or replace function lots_auto_close() returns int
language plpgsql security definer set search_path = public as $$
declare
  l record;
  closed int := 0;
begin
  perform set_config('elacare.lot_job', 'on', true);

  for l in
    select id, code, planter_id from lots
     where status = 'open' and warned_at is null
       and last_activity_at <= now() - interval '60 hours'
       and last_activity_at > now() - interval '72 hours'
  loop
    perform notify(l.planter_id, 'lot_closing', jsonb_build_object('lot', l.code, 'hours', 12));
    update lots set warned_at = now() where id = l.id;
  end loop;

  for l in
    select id, code, planter_id from lots
     where status = 'open' and last_activity_at <= now() - interval '72 hours'
  loop
    update lots set status = 'withdrawn', auto_closed = true where id = l.id;
    perform notify(l.planter_id, 'lot_auto_closed', jsonb_build_object('lot', l.code));
    closed := closed + 1;
  end loop;

  perform set_config('elacare.lot_job', 'off', true);
  return closed;
end $$;

revoke all on function lots_auto_close() from public, anon, authenticated;

-- Every hour, when pg_cron is installed (it is on Supabase).
do $$
begin
  if to_regclass('cron.job') is null then
    raise notice 'pg_cron not installed; run select lots_auto_close() yourself';
    return;
  end if;
  execute 'select cron.schedule($1, $2, $3)'
    using 'lots-auto-close', '15 * * * *', 'select lots_auto_close()';
end $$;
