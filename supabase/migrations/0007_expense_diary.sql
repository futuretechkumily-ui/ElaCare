-- Planter's expense and income diary.
create table if not exists diary_entries (
  id uuid primary key default gen_random_uuid(),
  planter_id uuid not null references profiles(id) on delete cascade,
  day date not null default current_date,
  is_income boolean not null default false,
  category text not null,
  amount numeric(12,2) not null check (amount > 0),
  crop crop_type,
  note text,
  created_at timestamptz not null default now()
);
create index if not exists diary_entries_planter_day on diary_entries (planter_id, day desc);

alter table diary_entries enable row level security;
create policy "planter manages own diary" on diary_entries
  for all using (planter_id = auth.uid()) with check (planter_id = auth.uid());
