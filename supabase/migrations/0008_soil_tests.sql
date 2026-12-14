-- Soil test reports entered by the planter.
create table if not exists soil_tests (
  id uuid primary key default gen_random_uuid(),
  planter_id uuid not null references profiles(id) on delete cascade,
  tested_on date not null,
  crop crop_type not null default 'cardamom',
  ph numeric(3,1) not null check (ph between 2 and 10),
  organic_carbon_pct numeric(4,2),
  phosphorus_kg_ha numeric(7,1),
  potassium_kg_ha numeric(7,1),
  lab text,
  created_at timestamptz not null default now()
);
alter table soil_tests enable row level security;
create policy "planter manages own soil tests" on soil_tests
  for all using (planter_id = auth.uid()) with check (planter_id = auth.uid());
