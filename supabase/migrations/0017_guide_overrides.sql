-- Advisor / admin corrections to the disease guide and the Plant Protection
-- Code products, read by every phone at start-up, so a change needs no new
-- app release. Every save is also kept in guide_override_history.

create table if not exists guide_overrides (
  kind text not null check (kind in ('disease', 'product')),
  id text not null,
  data jsonb not null,
  updated_by uuid references profiles(id) on delete set null,
  updated_at timestamptz not null default now(),
  primary key (kind, id)
);

create table if not exists guide_override_history (
  hid bigint generated always as identity primary key,
  kind text not null,
  id text not null,
  data jsonb not null,
  updated_by uuid references profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);

alter table guide_overrides enable row level security;
alter table guide_override_history enable row level security;

drop policy if exists "guide read" on guide_overrides;
create policy "guide read" on guide_overrides for select to authenticated using (true);
drop policy if exists "guide staff insert" on guide_overrides;
create policy "guide staff insert" on guide_overrides for insert to authenticated
  with check (is_staff());
drop policy if exists "guide staff update" on guide_overrides;
create policy "guide staff update" on guide_overrides for update to authenticated
  using (is_staff()) with check (is_staff());
drop policy if exists "guide history staff read" on guide_override_history;
create policy "guide history staff read" on guide_override_history for select
  to authenticated using (is_staff());

create or replace function guide_override_stamp() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.updated_by := auth.uid();
  new.updated_at := now();
  insert into guide_override_history (kind, id, data, updated_by)
    values (new.kind, new.id, new.data, auth.uid());
  return new;
end;
$$;

drop trigger if exists guide_override_stamp on guide_overrides;
create trigger guide_override_stamp before insert or update on guide_overrides
  for each row execute function guide_override_stamp();
