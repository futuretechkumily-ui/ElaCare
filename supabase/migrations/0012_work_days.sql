-- Daily work sheet: attendance, wages, picking weight, sprays and reminders.
-- Private to the farm owner (picking weight is income data).
create table if not exists work_days (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  day date not null default current_date,
  work_type text not null check (work_type in ('picking','spraying','soilWork','other')),
  workers text[] not null default '{}',
  wage numeric(10,2) not null default 0 check (wage >= 0),
  green_kg numeric(10,2) check (green_kg >= 0),
  dry_kg numeric(10,2) check (dry_kg >= 0),
  products text[] not null default '{}',
  remind_days int check (remind_days between 1 and 365),
  note text,
  created_at timestamptz not null default now()
);
create index if not exists work_days_owner_day on work_days (owner_id, day desc);

alter table work_days enable row level security;
create policy "owner manages own work sheet" on work_days
  for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());
