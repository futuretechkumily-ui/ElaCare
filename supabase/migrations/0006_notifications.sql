-- In-app notifications. Rows are created by triggers; the app renders the
-- text in the reader's language from `kind` + `data`.

create table if not exists notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  kind text not null,
  data jsonb not null default '{}',
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on notifications (user_id, created_at desc);

alter table notifications enable row level security;
create policy "read own notifications" on notifications
  for select using (user_id = auth.uid());
create policy "mark own notifications read" on notifications
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

create or replace function notify(target uuid, k text, d jsonb) returns void
language sql security definer set search_path = public as $$
  insert into notifications (user_id, kind, data) values (target, k, d);
$$;
revoke all on function notify(uuid, text, jsonb) from public, anon, authenticated;

-- New quote -> planter. Accepted quote -> buyer.
create or replace function trg_quote_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare l lots;
begin
  select * into l from lots where id = new.lot_id;
  if tg_op = 'INSERT' then
    perform notify(l.planter_id, 'quote_new', jsonb_build_object(
      'lot', l.code, 'buyer', coalesce(new.buyer_name, ''), 'price', new.price_per_kg));
  elsif new.status = 'accepted' and old.status <> 'accepted' then
    perform notify(new.buyer_id, 'quote_accepted', jsonb_build_object(
      'lot', l.code, 'planter', coalesce(l.planter_name, ''), 'price', new.price_per_kg));
  end if;
  return new;
end $$;
drop trigger if exists quote_notify on quotes;
create trigger quote_notify after insert or update of status on quotes
  for each row execute function trg_quote_notify();

-- New booking -> store owner. Closed booking -> planter.
create or replace function trg_booking_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid; store_name text; brand text;
begin
  select s.owner_id, s.name, p.brand into owner, store_name, brand
    from store_products p join stores s on s.id = p.store_id where p.id = new.product_id;
  if tg_op = 'INSERT' then
    perform notify(owner, 'booking_new', jsonb_build_object(
      'planter', coalesce(new.planter_name, ''), 'product', brand, 'qty', new.quantity));
  elsif new.status = 'closed' and old.status <> 'closed' then
    perform notify(new.planter_id, 'booking_closed', jsonb_build_object(
      'store', store_name, 'product', brand, 'amount', new.bill_amount));
  end if;
  return new;
end $$;
drop trigger if exists booking_notify on bookings;
create trigger booking_notify after insert or update of status on bookings
  for each row execute function trg_booking_notify();

-- Instruction -> every worker of the farm. Worker reply -> farm owner.
create or replace function trg_worker_message_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare w record; owner uuid;
begin
  if new.from_worker then
    select owner_id into owner from farms where id = new.farm_id;
    perform notify(owner, 'worker_reply', jsonb_build_object(
      'name', coalesce(new.sender_name, ''), 'texts', new.translations));
  else
    for w in select worker_id from farm_workers where farm_id = new.farm_id loop
      perform notify(w.worker_id, 'task_new', jsonb_build_object(
        'name', coalesce(new.sender_name, ''), 'texts', new.translations));
    end loop;
  end if;
  return new;
end $$;
drop trigger if exists worker_message_notify on worker_messages;
create trigger worker_message_notify after insert on worker_messages
  for each row execute function trg_worker_message_notify();

-- Advisor answered -> planter.
create or replace function trg_case_notify() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'answered' and old.status <> 'answered' then
    perform notify(new.planter_id, 'advisor_reply', jsonb_build_object('crop', new.crop));
  end if;
  return new;
end $$;
drop trigger if exists case_notify on advisory_cases;
create trigger case_notify after update of status on advisory_cases
  for each row execute function trg_case_notify();
