-- Crop doctor cases, worker join codes and worker messaging rules.

create table if not exists advisory_cases (
  id uuid primary key default gen_random_uuid(),
  planter_id uuid not null references profiles(id) on delete cascade,
  crop text not null,
  part text,
  note text,
  photos text[] not null default '{}',
  status text not null default 'open' check (status in ('open', 'answered')),
  reply text,
  answered_at timestamptz,
  created_at timestamptz not null default now()
);
alter table advisory_cases enable row level security;
create policy "planter own cases" on advisory_cases for all using (planter_id = auth.uid());

insert into storage.buckets (id, name, public) values ('case-photos', 'case-photos', true)
on conflict (id) do nothing;
create policy "case photos readable" on storage.objects for select using (bucket_id = 'case-photos');
create policy "upload own case photos" on storage.objects for insert
  with check (bucket_id = 'case-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- Workers join a farm with a 6-digit code the planter shares
alter table farms add column if not exists join_code text unique
  default lpad((floor(random() * 1000000))::text, 6, '0');
alter table farm_workers add column if not exists worker_name text;

alter table farm_workers enable row level security;
alter table worker_messages enable row level security;
alter table attendance enable row level security;

create policy "planter sees own workers" on farm_workers for select using (
  farm_id in (select id from farms where owner_id = auth.uid()));
create policy "worker sees own membership" on farm_workers for select using (worker_id = auth.uid());

-- Joining checks the code on the server
create or replace function join_farm(code text, name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare f uuid;
begin
  select id into f from farms where join_code = code;
  if f is null then return null; end if;
  insert into farm_workers (farm_id, worker_id, worker_name) values (f, auth.uid(), name)
    on conflict (farm_id, worker_id) do update set worker_name = excluded.worker_name;
  return f;
end $$;

create policy "farm members read messages" on worker_messages for select using (
  farm_id in (select id from farms where owner_id = auth.uid())
  or farm_id in (select farm_id from farm_workers where worker_id = auth.uid()));
create policy "farm members send messages" on worker_messages for insert with check (
  sender_id = auth.uid() and (
    farm_id in (select id from farms where owner_id = auth.uid())
    or farm_id in (select farm_id from farm_workers where worker_id = auth.uid())));
create policy "farm members mark done" on worker_messages for update using (
  farm_id in (select id from farms where owner_id = auth.uid())
  or farm_id in (select farm_id from farm_workers where worker_id = auth.uid()));

create policy "worker own attendance" on attendance for all using (worker_id = auth.uid());
create policy "planter reads attendance" on attendance for select using (
  farm_id in (select id from farms where owner_id = auth.uid()));
