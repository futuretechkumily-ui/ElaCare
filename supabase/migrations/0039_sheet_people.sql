-- Daily sheet: workers' phone numbers and advances, for a WhatsApp
-- statement (days, wages, advances, balance) to each worker.
create table if not exists sheet_people (
  owner_id uuid not null references profiles(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 60),
  phone text check (phone is null or phone ~ '^[0-9+ ]{10,16}$'),
  created_at timestamptz not null default now(),
  primary key (owner_id, name)
);

create table if not exists sheet_advances (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  worker_name text not null check (length(trim(worker_name)) between 1 and 60),
  day date not null default current_date,
  amount numeric(10,2) not null check (amount > 0),
  note text not null default '' check (length(note) <= 200),
  created_at timestamptz not null default now()
);
create index if not exists sheet_advances_owner_idx on sheet_advances (owner_id, day desc);

alter table sheet_people enable row level security;
alter table sheet_advances enable row level security;

drop policy if exists "owner manages own sheet people" on sheet_people;
create policy "owner manages own sheet people" on sheet_people
  for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists "owner manages own advances" on sheet_advances;
create policy "owner manages own advances" on sheet_advances
  for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());

grant select, insert, update, delete on sheet_people, sheet_advances to authenticated;
grant all on sheet_people, sheet_advances to service_role;
