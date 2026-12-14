-- Group ordering: neighbouring planters pool one product for a bulk discount.
create table if not exists group_orders (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references store_products(id) on delete cascade,
  creator_id uuid not null references profiles(id) on delete cascade,
  creator_name text,
  deadline timestamptz not null,
  status text not null default 'open' check (status in ('open','placed','ready','cancelled')),
  created_at timestamptz not null default now()
);
create table if not exists group_order_members (
  group_id uuid references group_orders(id) on delete cascade,
  planter_id uuid references profiles(id) on delete cascade,
  planter_name text,
  quantity int not null check (quantity > 0),
  joined_at timestamptz not null default now(),
  primary key (group_id, planter_id)
);

alter table group_orders enable row level security;
alter table group_order_members enable row level security;

-- Any signed-in user may see groups (to find one to join) and their members.
create policy "signed-in users read groups" on group_orders
  for select using (auth.uid() is not null);
create policy "signed-in users read members" on group_order_members
  for select using (auth.uid() is not null);

create policy "planter creates group" on group_orders
  for insert with check (creator_id = auth.uid());
-- Creator places or cancels; the store owner marks it ready.
create policy "creator or store updates group" on group_orders
  for update using (
    creator_id = auth.uid()
    or exists (
      select 1 from store_products p join stores s on s.id = p.store_id
      where p.id = product_id and s.owner_id = auth.uid())
  );

-- Members manage only their own line, and only while the group is open.
create policy "member joins open group" on group_order_members
  for insert with check (
    planter_id = auth.uid()
    and exists (select 1 from group_orders g where g.id = group_id and g.status = 'open'));
create policy "member changes own line" on group_order_members
  for update using (
    planter_id = auth.uid()
    and exists (select 1 from group_orders g where g.id = group_id and g.status = 'open'));
create policy "member leaves" on group_order_members
  for delete using (
    planter_id = auth.uid()
    and exists (select 1 from group_orders g where g.id = group_id and g.status = 'open'));

-- Notifications: placed -> store owner, ready -> every member.
create or replace function trg_group_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid; brand text; m record; units int;
begin
  select s.owner_id, p.brand into owner, brand
    from store_products p join stores s on s.id = p.store_id where p.id = new.product_id;
  select coalesce(sum(quantity), 0) into units from group_order_members where group_id = new.id;
  if new.status = 'placed' and old.status = 'open' then
    perform notify(owner, 'group_placed', jsonb_build_object('product', brand, 'qty', units));
  elsif new.status = 'ready' and old.status <> 'ready' then
    for m in select planter_id from group_order_members where group_id = new.id loop
      perform notify(m.planter_id, 'group_ready', jsonb_build_object('product', brand));
    end loop;
  end if;
  return new;
end $$;
drop trigger if exists group_notify on group_orders;
create trigger group_notify after update of status on group_orders
  for each row execute function trg_group_notify();
