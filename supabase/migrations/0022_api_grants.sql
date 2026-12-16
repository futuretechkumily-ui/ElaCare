-- Supabase stopped giving new tables automatic Data API grants
-- (changelog 45329: new projects from 30 May 2026, all projects from
-- 30 Oct 2026). Our tables were created without explicit grants, so the
-- app and the Edge Functions got "permission denied". Grant access the
-- way Supabase used to, minus the anonymous role: every app screen that
-- reads data is behind login. Row Level Security still decides which
-- rows each signed-in user can see or change.

grant usage on schema public to authenticated, service_role;

grant select, insert, update, delete on all tables in schema public
  to authenticated, service_role;
grant usage, select on all sequences in schema public
  to authenticated, service_role;

-- Tables made by later migrations get the same grants.
alter default privileges in schema public
  grant select, insert, update, delete on tables to authenticated, service_role;
alter default privileges in schema public
  grant usage, select on sequences to authenticated, service_role;

-- Helper functions used inside policies and by the app.
grant execute on function is_admin(), is_staff(), phone10(text),
  plan_price(text), plan_trial_days(text), plan_play_product(text),
  join_farm(text, text)
  to authenticated, service_role;

-- Three early tables had no Row Level Security. With the grants above
-- they would be open to every user, so lock them down.
alter table diseases enable row level security;
alter table schedule_templates enable row level security;
alter table scheduled_tasks enable row level security;

create policy "read diseases" on diseases for select to authenticated using (true);
create policy "staff edit diseases" on diseases for all to authenticated
  using (is_staff()) with check (is_staff());
create policy "read schedule templates" on schedule_templates for select to authenticated using (true);
create policy "staff edit schedule templates" on schedule_templates for all to authenticated
  using (is_staff()) with check (is_staff());
create policy "own scheduled tasks" on scheduled_tasks for all to authenticated
  using (plot_id in (select p.id from plots p join farms f on f.id = p.farm_id where f.owner_id = auth.uid()))
  with check (plot_id in (select p.id from plots p join farms f on f.id = p.farm_id where f.owner_id = auth.uid()));
