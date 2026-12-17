-- Cardamom drying units (Jinu's "Cardamom Drying Unit ERP" brief, 2026-12-18).
--
-- A drying unit is a SERVICE: the cardamom always belongs to the planter.
-- * Labour/service charge = green kg received x rate (default Rs 12/kg),
--   billed on the full green weight at receiving. The rate used is stored
--   on each receipt, so later rate changes never alter old bills.
-- * Each batch has its own drying ratio (5:1, 6:1 or custom).
-- * Daily expenses are split among planters by green kg of the batches that
--   were drying that day (or dry kg / machine hours / custom %), once per
--   day. Jinu: they are the unit's own cost, not charged to planters
--   (dryers.recover_expenses stays false unless the owner turns it on).
-- * Green and dry stock is kept per planter and per batch; never negative.
-- * Worker wages are an expense category, separate from labour income.
-- * Planters find units on a map with today's free space (entered by the
--   unit), ask for a slot, and see their own receipts and deliveries.

-- Units --------------------------------------------------------------------

create table if not exists dryers (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references profiles(id) on delete cascade,
  name text not null check (length(trim(name)) > 1),
  place text not null,
  lat double precision not null check (lat between -90 and 90),
  lon double precision not null check (lon between -180 and 180),
  phone text,
  capacity_kg numeric(12,2) not null check (capacity_kg > 0),
  free_kg numeric(12,2) not null default 0 check (free_kg >= 0),
  free_on date,
  rate_per_kg numeric(10,2) not null default 12 check (rate_per_kg >= 0),
  methods text[] not null default '{}',
  services text[] not null default '{}',
  hours text,
  ratios numeric(6,2)[] not null default '{5,6}',
  allocation_method text not null default 'green_kg'
    check (allocation_method in ('green_kg', 'dry_kg', 'machine_hours', 'custom')),
  recover_expenses boolean not null default false,
  approved boolean not null default false,
  created_at timestamptz not null default now()
);

-- Rate history with effective dates (and optional processing types).
create table if not exists dryer_rates (
  id bigint generated always as identity primary key,
  dryer_id uuid not null references dryers(id) on delete cascade,
  processing text not null default 'standard',
  rate_per_kg numeric(10,2) not null check (rate_per_kg >= 0),
  effective_from date not null,
  created_at timestamptz not null default now(),
  unique (dryer_id, processing, effective_from)
);

-- Staff: manager, data entry operator, accountant (by phone number).
create table if not exists dryer_staff (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  phone text not null,
  name text not null,
  role text not null check (role in ('manager', 'entry', 'accountant')),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (dryer_id, phone)
);

-- The caller's role in a unit: owner / manager / entry / accountant / null.
create or replace function dryer_access(p_dryer uuid) returns text
language sql stable security definer set search_path = public as $$
  select case
    when d.owner_id = auth.uid() then 'owner'
    else (select s.role from dryer_staff s
          where s.dryer_id = d.id and s.active
            and phone10(s.phone) = phone10((select phone from auth.users where id = auth.uid()))
          limit 1)
  end
  from dryers d where d.id = p_dryer;
$$;

-- The unit the caller owns or works at (for the dryer home screen).
create or replace function my_dryer() returns table (dryer_id uuid, access text)
language sql stable security definer set search_path = public as $$
  select d.id, dryer_access(d.id) from dryers d
  where dryer_access(d.id) is not null
  order by (d.owner_id = auth.uid()) desc
  limit 1;
$$;

-- Planters of a unit ---------------------------------------------------------

create table if not exists dryer_planters (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  code text not null,
  planter_id uuid references profiles(id) on delete set null,
  name text not null check (length(trim(name)) > 0),
  phone text,
  address text,
  place text,
  opening_balance numeric(12,2) not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (dryer_id, code)
);
create unique index if not exists dryer_planters_phone_idx
  on dryer_planters (dryer_id, phone10(phone)) where phone is not null;

-- Is this planter account the signed-in planter (by link or by phone)?
create or replace function is_my_dryer_account(p_ref uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from dryer_planters dp
    where dp.id = p_ref
      and (dp.planter_id = auth.uid()
           or (dp.phone is not null
               and phone10(dp.phone) = phone10((select phone from auth.users where id = auth.uid()))))
  );
$$;

-- Receiving ------------------------------------------------------------------

create table if not exists dryer_receipts (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  receipt_no int not null,
  planter_ref uuid not null references dryer_planters(id),
  received_at timestamptz not null default now(),
  green_kg numeric(12,3) not null check (green_kg > 0),
  bags int not null default 1 check (bags > 0),
  bag_weights numeric(10,3)[],
  quality text,
  moisture numeric(5,2) check (moisture is null or moisture between 0 and 100),
  processing text not null default 'standard',
  labour_rate numeric(10,2) not null,
  labour_charge numeric(12,2) generated always as (round(green_kg * labour_rate, 2)) stored,
  received_by text,
  remarks text,
  client_ref text,
  created_by uuid default auth.uid() references profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (dryer_id, receipt_no),
  unique (dryer_id, client_ref)
);

-- Rate in force for a unit on a day (latest effective_from <= day).
create or replace function dryer_rate_on(p_dryer uuid, p_day date, p_processing text default 'standard')
returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(
    (select r.rate_per_kg from dryer_rates r
      where r.dryer_id = p_dryer and r.processing = p_processing and r.effective_from <= p_day
      order by r.effective_from desc limit 1),
    (select r.rate_per_kg from dryer_rates r
      where r.dryer_id = p_dryer and r.processing = 'standard' and r.effective_from <= p_day
      order by r.effective_from desc limit 1),
    (select d.rate_per_kg from dryers d where d.id = p_dryer));
$$;

-- Batches --------------------------------------------------------------------

create table if not exists dryer_batches (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  batch_no int not null,
  receipt_id uuid not null references dryer_receipts(id),
  planter_ref uuid not null references dryer_planters(id),
  green_kg numeric(12,3) not null check (green_kg > 0),
  method text,
  ratio numeric(6,2) not null check (ratio >= 1),
  machine_hours numeric(8,2) check (machine_hours is null or machine_hours >= 0),
  status text not null default 'waiting'
    check (status in ('waiting', 'drying', 'partial', 'completed', 'ready', 'delivered')),
  started_on date,
  completed_on date,
  dry_kg numeric(12,3) check (dry_kg is null or dry_kg >= 0),
  remarks text,
  created_at timestamptz not null default now(),
  unique (dryer_id, batch_no),
  check (dry_kg is null or dry_kg <= green_kg),
  check (completed_on is null or started_on is null or completed_on >= started_on)
);

-- Every status change (multi-day drying, partial runs).
create table if not exists dryer_batch_events (
  id bigint generated always as identity primary key,
  batch_id uuid not null references dryer_batches(id) on delete cascade,
  status text not null,
  dry_kg numeric(12,3),
  at timestamptz not null default now(),
  by_user uuid default auth.uid()
);

-- Deliveries -----------------------------------------------------------------

create table if not exists dryer_deliveries (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  delivery_no int not null,
  batch_id uuid not null references dryer_batches(id),
  planter_ref uuid not null references dryer_planters(id),
  dry_kg numeric(12,3) not null check (dry_kg > 0),
  delivered_on date not null default current_date,
  bags int not null default 1 check (bags > 0),
  delivered_by text,
  received_by text,
  confirmed boolean not null default false,
  confirmed_at timestamptz,
  client_ref text,
  created_at timestamptz not null default now(),
  unique (dryer_id, delivery_no),
  unique (dryer_id, client_ref)
);

-- Money ----------------------------------------------------------------------

create table if not exists dryer_expenses (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  day date not null default current_date,
  category text not null check (category in ('electricity', 'firewood', 'fuel',
    'loading', 'unloading', 'transport', 'maintenance', 'repairs', 'packing',
    'rent', 'wages', 'other')),
  description text,
  amount numeric(12,2) not null check (amount > 0),
  method text not null default 'cash' check (method in ('cash', 'upi', 'bank', 'credit')),
  receipt_path text,
  entered_by uuid default auth.uid() references profiles(id) on delete set null,
  client_ref text,
  created_at timestamptz not null default now(),
  unique (dryer_id, client_ref)
);

-- Extra services billed to a planter (transport, packing, grading...).
create table if not exists dryer_charges (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  planter_ref uuid not null references dryer_planters(id),
  day date not null default current_date,
  description text not null,
  amount numeric(12,2) not null check (amount > 0),
  created_at timestamptz not null default now()
);

create table if not exists dryer_payments (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  planter_ref uuid not null references dryer_planters(id),
  paid_on date not null default current_date,
  amount numeric(12,2) not null check (amount > 0),
  method text not null default 'cash' check (method in ('cash', 'upi', 'bank', 'cheque')),
  note text,
  entered_by uuid default auth.uid() references profiles(id) on delete set null,
  client_ref text,
  created_at timestamptz not null default now(),
  unique (dryer_id, client_ref)
);

-- Day close and expense allocation (once per day).
create table if not exists dryer_days (
  dryer_id uuid not null references dryers(id) on delete cascade,
  day date not null,
  method text not null,
  total_expense numeric(12,2) not null,
  total_basis numeric(14,3) not null,
  closed_by uuid default auth.uid() references profiles(id) on delete set null,
  closed_at timestamptz not null default now(),
  primary key (dryer_id, day)
);

create table if not exists dryer_allocations (
  dryer_id uuid not null references dryers(id) on delete cascade,
  day date not null,
  planter_ref uuid not null references dryer_planters(id),
  basis numeric(14,3) not null,
  share_pct numeric(7,4) not null,
  amount numeric(12,2) not null,
  primary key (dryer_id, day, planter_ref),
  foreign key (dryer_id, day) references dryer_days(dryer_id, day) on delete cascade
);

-- Planters asking for a slot ---------------------------------------------------

create table if not exists dryer_slots (
  id uuid primary key default gen_random_uuid(),
  dryer_id uuid not null references dryers(id) on delete cascade,
  planter_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  planter_name text,
  planter_phone text,
  day date not null,
  approx_kg numeric(12,2) not null check (approx_kg > 0),
  note text,
  status text not null default 'requested'
    check (status in ('requested', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now()
);

-- Audit log ------------------------------------------------------------------

create table if not exists dryer_audit (
  id bigint generated always as identity primary key,
  dryer_id uuid not null,
  user_id uuid default auth.uid(),
  action text not null,
  entity text not null,
  entity_id text,
  old_row jsonb,
  new_row jsonb,
  at timestamptz not null default now()
);

create index if not exists dryer_receipts_idx on dryer_receipts (dryer_id, received_at desc);
create index if not exists dryer_batches_idx on dryer_batches (dryer_id, created_at desc);
create index if not exists dryer_batches_receipt_idx on dryer_batches (receipt_id);
create index if not exists dryer_deliveries_idx on dryer_deliveries (dryer_id, delivered_on desc);
create index if not exists dryer_deliveries_batch_idx on dryer_deliveries (batch_id);
create index if not exists dryer_expenses_idx on dryer_expenses (dryer_id, day desc);
create index if not exists dryer_payments_idx on dryer_payments (dryer_id, paid_on desc);
create index if not exists dryer_audit_idx on dryer_audit (dryer_id, at desc);
create index if not exists dryer_slots_idx on dryer_slots (dryer_id, day);

-- Triggers -------------------------------------------------------------------

-- Running numbers per unit (receipt, batch, delivery, planter code).
create or replace function trg_dryer_numbers() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  perform pg_advisory_xact_lock(hashtext('dryer-no:' || new.dryer_id::text || tg_table_name));
  if tg_table_name = 'dryer_receipts' then
    if new.receipt_no is null then
      select coalesce(max(receipt_no), 0) + 1 into new.receipt_no
        from dryer_receipts where dryer_id = new.dryer_id;
    end if;
    if new.labour_rate is null then
      new.labour_rate := dryer_rate_on(new.dryer_id,
        (new.received_at at time zone 'Asia/Kolkata')::date, new.processing);
    end if;
  elsif tg_table_name = 'dryer_batches' then
    if new.batch_no is null then
      select coalesce(max(batch_no), 0) + 1 into new.batch_no
        from dryer_batches where dryer_id = new.dryer_id;
    end if;
  elsif tg_table_name = 'dryer_deliveries' then
    if new.delivery_no is null then
      select coalesce(max(delivery_no), 0) + 1 into new.delivery_no
        from dryer_deliveries where dryer_id = new.dryer_id;
    end if;
  elsif tg_table_name = 'dryer_planters' then
    if new.code is null or new.code = '' then
      select 'P' || lpad((count(*) + 1)::text, 3, '0') into new.code
        from dryer_planters where dryer_id = new.dryer_id;
    end if;
    if new.planter_id is null and new.phone is not null then
      select p.id into new.planter_id from profiles p
        where phone10(p.phone) = phone10(new.phone) and p.role = 'planter' limit 1;
    end if;
  end if;
  return new;
end $$;

alter table dryer_receipts alter column receipt_no drop not null;
alter table dryer_receipts alter column labour_rate drop not null;
alter table dryer_batches alter column batch_no drop not null;
alter table dryer_deliveries alter column delivery_no drop not null;
alter table dryer_planters alter column code drop not null;

drop trigger if exists dryer_receipts_no on dryer_receipts;
create trigger dryer_receipts_no before insert on dryer_receipts
  for each row execute function trg_dryer_numbers();
drop trigger if exists dryer_batches_no on dryer_batches;
create trigger dryer_batches_no before insert on dryer_batches
  for each row execute function trg_dryer_numbers();
drop trigger if exists dryer_deliveries_no on dryer_deliveries;
create trigger dryer_deliveries_no before insert on dryer_deliveries
  for each row execute function trg_dryer_numbers();
drop trigger if exists dryer_planters_no on dryer_planters;
create trigger dryer_planters_no before insert on dryer_planters
  for each row execute function trg_dryer_numbers();

-- Stock rules: batches never use more green kg than the receipt holds,
-- deliveries never return more dry kg than the batch produced, and
-- planter/unit always match.
create or replace function trg_dryer_stock() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_total numeric;
  v_rec dryer_receipts;
  v_batch dryer_batches;
begin
  if tg_table_name = 'dryer_batches' then
    perform pg_advisory_xact_lock(hashtext('dryer-receipt:' || new.receipt_id::text));
    select * into v_rec from dryer_receipts where id = new.receipt_id;
    if v_rec.dryer_id <> new.dryer_id or v_rec.planter_ref <> new.planter_ref then
      raise exception 'batch_receipt_mismatch';
    end if;
    select coalesce(sum(green_kg), 0) into v_total from dryer_batches
      where receipt_id = new.receipt_id and id <> new.id;
    if v_total + new.green_kg > v_rec.green_kg then
      raise exception 'green_stock_exceeded' using detail =
        format('receipt %s kg, already in batches %s kg', v_rec.green_kg, v_total);
    end if;
    if tg_op = 'UPDATE' and new.dry_kg is distinct from old.dry_kg then
      select coalesce(sum(dry_kg), 0) into v_total from dryer_deliveries where batch_id = new.id;
      if coalesce(new.dry_kg, 0) < v_total then
        raise exception 'dry_below_delivered';
      end if;
    end if;
    if new.status in ('drying', 'partial', 'completed', 'ready', 'delivered') and new.started_on is null then
      new.started_on := (now() at time zone 'Asia/Kolkata')::date;
    end if;
    if new.status in ('completed', 'ready', 'delivered') and new.completed_on is null then
      new.completed_on := (now() at time zone 'Asia/Kolkata')::date;
    end if;
    if new.status in ('completed', 'ready', 'delivered') and new.dry_kg is null then
      raise exception 'dry_kg_required';
    end if;
  elsif tg_table_name = 'dryer_receipts' then
    if tg_op = 'UPDATE' and new.green_kg < old.green_kg then
      select coalesce(sum(green_kg), 0) into v_total from dryer_batches where receipt_id = new.id;
      if new.green_kg < v_total then raise exception 'green_below_batched'; end if;
    end if;
  elsif tg_table_name = 'dryer_deliveries' then
    perform pg_advisory_xact_lock(hashtext('dryer-batch:' || new.batch_id::text));
    select * into v_batch from dryer_batches where id = new.batch_id;
    if v_batch.dryer_id <> new.dryer_id or v_batch.planter_ref <> new.planter_ref then
      raise exception 'delivery_batch_mismatch';
    end if;
    if v_batch.dry_kg is null then raise exception 'batch_not_dried'; end if;
    select coalesce(sum(dry_kg), 0) into v_total from dryer_deliveries
      where batch_id = new.batch_id and id <> new.id;
    if v_total + new.dry_kg > v_batch.dry_kg then
      raise exception 'dry_stock_exceeded' using detail =
        format('batch %s kg, already delivered %s kg', v_batch.dry_kg, v_total);
    end if;
  end if;
  return new;
end $$;

drop trigger if exists dryer_batches_stock on dryer_batches;
create trigger dryer_batches_stock before insert or update on dryer_batches
  for each row execute function trg_dryer_stock();
drop trigger if exists dryer_receipts_stock on dryer_receipts;
create trigger dryer_receipts_stock before update on dryer_receipts
  for each row execute function trg_dryer_stock();
drop trigger if exists dryer_deliveries_stock on dryer_deliveries;
create trigger dryer_deliveries_stock before insert or update on dryer_deliveries
  for each row execute function trg_dryer_stock();

-- A batch whose dry kg is fully delivered becomes 'delivered'.
create or replace function trg_dryer_delivered() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_total numeric; v_batch dryer_batches; v_rec uuid;
begin
  select * into v_batch from dryer_batches where id = coalesce(new.batch_id, old.batch_id);
  select coalesce(sum(dry_kg), 0) into v_total from dryer_deliveries where batch_id = v_batch.id;
  if v_batch.dry_kg is not null and v_total >= v_batch.dry_kg and v_batch.status <> 'delivered' then
    update dryer_batches set status = 'delivered' where id = v_batch.id;
  elsif v_total < coalesce(v_batch.dry_kg, 0) and v_batch.status = 'delivered' then
    update dryer_batches set status = 'ready' where id = v_batch.id;
  end if;
  if tg_op = 'INSERT' then
    select planter_id into v_rec from dryer_planters where id = new.planter_ref;
    if v_rec is not null then
      perform notify(v_rec, 'dryer_delivered', jsonb_build_object(
        'dryer', (select name from dryers where id = new.dryer_id), 'kg', new.dry_kg));
    end if;
  end if;
  return null;
end $$;
drop trigger if exists dryer_deliveries_after on dryer_deliveries;
create trigger dryer_deliveries_after after insert or update or delete on dryer_deliveries
  for each row execute function trg_dryer_delivered();

-- Batch status history.
create or replace function trg_dryer_batch_event() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' or new.status is distinct from old.status or new.dry_kg is distinct from old.dry_kg then
    insert into dryer_batch_events (batch_id, status, dry_kg) values (new.id, new.status, new.dry_kg);
  end if;
  return null;
end $$;
drop trigger if exists dryer_batches_event on dryer_batches;
create trigger dryer_batches_event after insert or update on dryer_batches
  for each row execute function trg_dryer_batch_event();

-- Notify a linked planter when their green cardamom is received.
create or replace function trg_dryer_received() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_planter uuid;
begin
  select planter_id into v_planter from dryer_planters where id = new.planter_ref;
  if v_planter is not null then
    perform notify(v_planter, 'dryer_received', jsonb_build_object(
      'dryer', (select name from dryers where id = new.dryer_id),
      'kg', new.green_kg, 'no', new.receipt_no));
  end if;
  return null;
end $$;
drop trigger if exists dryer_receipts_after on dryer_receipts;
create trigger dryer_receipts_after after insert on dryer_receipts
  for each row execute function trg_dryer_received();

-- Closed days are locked: no receipt or expense on that day may change,
-- and finished work can be changed only by the owner.
create or replace function trg_dryer_lock() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_row record := coalesce(new, old);
  v_day date;
  v_access text;
begin
  if auth.uid() is null then return coalesce(new, old); end if; -- service role / SQL editor
  v_access := dryer_access(v_row.dryer_id);
  if tg_table_name = 'dryer_receipts' then
    v_day := ((to_jsonb(v_row)->>'received_at')::timestamptz at time zone 'Asia/Kolkata')::date;
  elsif tg_table_name = 'dryer_expenses' then
    v_day := (to_jsonb(v_row)->>'day')::date;
  end if;
  if v_day is not null and exists (select 1 from dryer_days where dryer_id = v_row.dryer_id and day = v_day) then
    raise exception 'day_closed';
  end if;
  if tg_op in ('UPDATE', 'DELETE') and coalesce(v_access, '') not in ('owner', 'manager')
     and tg_table_name in ('dryer_receipts', 'dryer_batches', 'dryer_deliveries') then
    raise exception 'not_allowed';
  end if;
  if tg_op in ('UPDATE', 'DELETE') and coalesce(v_access, '') <> 'owner' and (
       (tg_table_name = 'dryer_batches' and to_jsonb(old)->>'status' = 'delivered')
    or (tg_table_name = 'dryer_deliveries' and (to_jsonb(old)->>'confirmed')::boolean)
    or tg_table_name = 'dryer_payments') then
    raise exception 'locked';
  end if;
  return coalesce(new, old);
end $$;
drop trigger if exists dryer_receipts_lock on dryer_receipts;
create trigger dryer_receipts_lock before update or delete on dryer_receipts
  for each row execute function trg_dryer_lock();
drop trigger if exists dryer_receipts_lock_ins on dryer_receipts;
create trigger dryer_receipts_lock_ins before insert on dryer_receipts
  for each row execute function trg_dryer_lock();
drop trigger if exists dryer_expenses_lock on dryer_expenses;
create trigger dryer_expenses_lock before insert or update or delete on dryer_expenses
  for each row execute function trg_dryer_lock();
drop trigger if exists dryer_batches_lock on dryer_batches;
create trigger dryer_batches_lock before update or delete on dryer_batches
  for each row execute function trg_dryer_lock();
drop trigger if exists dryer_deliveries_lock on dryer_deliveries;
create trigger dryer_deliveries_lock before update or delete on dryer_deliveries
  for each row execute function trg_dryer_lock();
drop trigger if exists dryer_payments_lock on dryer_payments;
create trigger dryer_payments_lock before update or delete on dryer_payments
  for each row execute function trg_dryer_lock();

-- Audit trail of every change.
create or replace function trg_dryer_audit() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_row record := coalesce(new, old);
begin
  insert into dryer_audit (dryer_id, action, entity, entity_id, old_row, new_row)
  values (v_row.dryer_id, lower(tg_op), tg_table_name,
          coalesce(to_jsonb(v_row)->>'id', to_jsonb(v_row)->>'day'),
          case when tg_op <> 'INSERT' then to_jsonb(old) end,
          case when tg_op <> 'DELETE' then to_jsonb(new) end);
  return null;
end $$;

do $$
declare t text;
begin
  foreach t in array array['dryer_planters', 'dryer_receipts', 'dryer_batches',
    'dryer_deliveries', 'dryer_expenses', 'dryer_charges', 'dryer_payments',
    'dryer_days', 'dryer_allocations', 'dryer_rates', 'dryer_staff'] loop
    execute format('drop trigger if exists %I on %I', t || '_audit', t);
    execute format('create trigger %I after insert or update or delete on %I
                    for each row execute function trg_dryer_audit()', t || '_audit', t);
  end loop;
end $$;

-- New slot request -> unit owner; reply -> planter.
create or replace function trg_dryer_slot() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    select full_name, phone into new.planter_name, new.planter_phone
      from profiles where id = new.planter_id;
    perform notify((select owner_id from dryers where id = new.dryer_id), 'dryer_slot_new',
      jsonb_build_object('name', coalesce(new.planter_name, ''), 'kg', new.approx_kg));
  elsif new.status is distinct from old.status and new.status in ('accepted', 'declined') then
    perform notify(new.planter_id, 'dryer_slot_reply', jsonb_build_object(
      'dryer', (select name from dryers where id = new.dryer_id), 'status', new.status));
  end if;
  return new;
end $$;
drop trigger if exists dryer_slots_trg on dryer_slots;
create trigger dryer_slots_trg before insert or update on dryer_slots
  for each row execute function trg_dryer_slot();

-- New unit -> admins (approval).
create or replace function trg_dryer_new() returns trigger
language plpgsql security definer set search_path = public as $$
declare a record;
begin
  for a in select id from profiles where role::text = 'admin' loop
    perform notify(a.id, 'dryer_new', jsonb_build_object('dryer', new.name));
  end loop;
  insert into dryer_rates (dryer_id, rate_per_kg, effective_from)
    values (new.id, new.rate_per_kg, (new.created_at at time zone 'Asia/Kolkata')::date)
    on conflict do nothing;
  return null;
end $$;
drop trigger if exists dryers_new on dryers;
create trigger dryers_new after insert on dryers
  for each row execute function trg_dryer_new();

-- Only an admin approves; owners cannot approve themselves.
create or replace function trg_dryer_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not is_admin() then
    if tg_op = 'INSERT' then new.approved := false;
    elsif new.approved is distinct from old.approved then
      raise exception 'Only an admin can approve a dryer';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists dryers_guard on dryers;
create trigger dryers_guard before insert or update on dryers
  for each row execute function trg_dryer_guard();

-- Day close ------------------------------------------------------------------

-- Split one day's expenses among planters, once. Basis: green kg of the
-- batches that were drying that day (started on or before, not finished
-- before); if none, the green kg received that day. Methods: green_kg,
-- dry_kg (actual, else expected), machine_hours, custom ({planter_ref: pct}).
create or replace function dryer_close_day(p_dryer uuid, p_day date,
  p_method text default null, p_custom jsonb default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_method text;
  v_total numeric;
  v_basis numeric;
  v_left numeric;
  r record;
  v_n int := 0;
  v_count int;
begin
  if dryer_access(p_dryer) not in ('owner', 'manager', 'accountant') then
    raise exception 'not_allowed';
  end if;
  perform pg_advisory_xact_lock(hashtext('dryer-day:' || p_dryer::text || p_day::text));
  if exists (select 1 from dryer_days where dryer_id = p_dryer and day = p_day) then
    raise exception 'day_closed';
  end if;
  v_method := coalesce(p_method, (select allocation_method from dryers where id = p_dryer));
  select coalesce(sum(amount), 0) into v_total from dryer_expenses
    where dryer_id = p_dryer and day = p_day;

  drop table if exists _basis;
  create temp table _basis (planter_ref uuid primary key, basis numeric) on commit drop;
  if v_method = 'custom' then
    insert into _basis select (e.key)::uuid, (e.value)::numeric
      from jsonb_each_text(coalesce(p_custom, '{}'::jsonb)) e where (e.value)::numeric > 0;
  else
    insert into _basis
    select b.planter_ref, sum(case v_method
        when 'dry_kg' then coalesce(b.dry_kg, b.green_kg / b.ratio)
        when 'machine_hours' then coalesce(b.machine_hours, 0)
        else b.green_kg end)
    from dryer_batches b
    where b.dryer_id = p_dryer and b.started_on is not null
      and b.started_on <= p_day and coalesce(b.completed_on, p_day) >= p_day
    group by b.planter_ref;
    delete from _basis where basis <= 0;
    if not exists (select 1 from _basis) then
      insert into _basis
      select planter_ref, sum(green_kg) from dryer_receipts
      where dryer_id = p_dryer and (received_at at time zone 'Asia/Kolkata')::date = p_day
      group by planter_ref;
    end if;
  end if;

  select coalesce(sum(basis), 0), count(*) into v_basis, v_count from _basis;
  insert into dryer_days (dryer_id, day, method, total_expense, total_basis)
    values (p_dryer, p_day, v_method, v_total, v_basis);
  if v_basis > 0 then
    v_left := v_total;
    for r in select * from _basis order by basis, planter_ref loop
      v_n := v_n + 1;
      insert into dryer_allocations (dryer_id, day, planter_ref, basis, share_pct, amount)
      values (p_dryer, p_day, r.planter_ref, r.basis,
              round(r.basis / v_basis * 100, 4),
              case when v_n = v_count then v_left
                   else round(v_total * r.basis / v_basis, 2) end);
      v_left := v_left - round(v_total * r.basis / v_basis, 2);
    end loop;
  end if;
  return jsonb_build_object('total', v_total, 'basis', v_basis, 'planters', v_count);
end $$;

-- Owner reopens a closed day (allocations are removed; audit keeps them).
create or replace function dryer_reopen_day(p_dryer uuid, p_day date) returns void
language plpgsql security definer set search_path = public as $$
begin
  if dryer_access(p_dryer) <> 'owner' then raise exception 'not_allowed'; end if;
  delete from dryer_days where dryer_id = p_dryer and day = p_day;
end $$;

-- Planter side -----------------------------------------------------------------

-- Approved units for the finder, nearest first when a point is given.
create or replace function dryer_finder(p_lat double precision default null, p_lon double precision default null)
returns table (id uuid, name text, place text, lat double precision, lon double precision,
  phone text, capacity_kg numeric, free_kg numeric, free_on date, rate_per_kg numeric,
  methods text[], services text[], hours text, km double precision)
language sql stable security definer set search_path = public as $$
  select d.id, d.name, d.place, d.lat, d.lon,
         coalesce(nullif(d.phone, ''), p.phone), d.capacity_kg,
         case when d.free_on = (now() at time zone 'Asia/Kolkata')::date then d.free_kg end,
         d.free_on, d.rate_per_kg, d.methods, d.services, d.hours,
         case when p_lat is null then null else
           6371 * 2 * asin(sqrt(power(sin(radians(d.lat - p_lat) / 2), 2)
             + cos(radians(p_lat)) * cos(radians(d.lat)) * power(sin(radians(d.lon - p_lon) / 2), 2))) end
  from dryers d join profiles p on p.id = d.owner_id
  where d.approved and auth.uid() is not null
  order by 14 nulls last, d.name;
$$;

-- Row-level security ---------------------------------------------------------

alter table dryers enable row level security;
alter table dryer_rates enable row level security;
alter table dryer_staff enable row level security;
alter table dryer_planters enable row level security;
alter table dryer_receipts enable row level security;
alter table dryer_batches enable row level security;
alter table dryer_batch_events enable row level security;
alter table dryer_deliveries enable row level security;
alter table dryer_expenses enable row level security;
alter table dryer_charges enable row level security;
alter table dryer_payments enable row level security;
alter table dryer_days enable row level security;
alter table dryer_allocations enable row level security;
alter table dryer_slots enable row level security;
alter table dryer_audit enable row level security;

create policy "dryer owner manages unit" on dryers for all
  using (owner_id = auth.uid() or is_admin()) with check (owner_id = auth.uid() or is_admin());
create policy "staff read unit" on dryers for select using (dryer_access(id) is not null);
create policy "signed-in users see approved units" on dryers for select
  using (approved and auth.uid() is not null);

create policy "unit reads rates" on dryer_rates for select using (dryer_access(dryer_id) is not null);
create policy "owner manages rates" on dryer_rates for all
  using (dryer_access(dryer_id) = 'owner') with check (dryer_access(dryer_id) = 'owner');

create policy "unit reads staff" on dryer_staff for select using (dryer_access(dryer_id) is not null);
create policy "owner manages staff" on dryer_staff for all
  using (dryer_access(dryer_id) = 'owner') with check (dryer_access(dryer_id) = 'owner');

create policy "unit reads planters" on dryer_planters for select using (dryer_access(dryer_id) is not null);
create policy "unit adds planters" on dryer_planters for insert
  with check (dryer_access(dryer_id) in ('owner', 'manager', 'entry'));
create policy "unit edits planters" on dryer_planters for update
  using (dryer_access(dryer_id) in ('owner', 'manager'));
create policy "planter reads own account" on dryer_planters for select using (is_my_dryer_account(id));

create policy "unit reads receipts" on dryer_receipts for select using (dryer_access(dryer_id) is not null);
create policy "unit adds receipts" on dryer_receipts for insert
  with check (dryer_access(dryer_id) in ('owner', 'manager', 'entry'));
create policy "unit edits receipts" on dryer_receipts for update
  using (dryer_access(dryer_id) in ('owner', 'manager'));
create policy "owner deletes receipts" on dryer_receipts for delete using (dryer_access(dryer_id) = 'owner');
create policy "planter reads own receipts" on dryer_receipts for select using (is_my_dryer_account(planter_ref));

create policy "unit reads batches" on dryer_batches for select using (dryer_access(dryer_id) is not null);
create policy "unit runs batches" on dryer_batches for insert
  with check (dryer_access(dryer_id) in ('owner', 'manager'));
create policy "unit updates batches" on dryer_batches for update
  using (dryer_access(dryer_id) in ('owner', 'manager'));
create policy "owner deletes batches" on dryer_batches for delete using (dryer_access(dryer_id) = 'owner');
create policy "planter reads own batches" on dryer_batches for select using (is_my_dryer_account(planter_ref));

create policy "unit reads batch events" on dryer_batch_events for select
  using (exists (select 1 from dryer_batches b where b.id = batch_id and dryer_access(b.dryer_id) is not null));

create policy "unit reads deliveries" on dryer_deliveries for select using (dryer_access(dryer_id) is not null);
create policy "unit adds deliveries" on dryer_deliveries for insert
  with check (dryer_access(dryer_id) in ('owner', 'manager'));
create policy "unit edits deliveries" on dryer_deliveries for update
  using (dryer_access(dryer_id) in ('owner', 'manager'));
create policy "owner deletes deliveries" on dryer_deliveries for delete using (dryer_access(dryer_id) = 'owner');
create policy "planter reads own deliveries" on dryer_deliveries for select using (is_my_dryer_account(planter_ref));

create policy "unit reads expenses" on dryer_expenses for select
  using (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'));
create policy "unit writes expenses" on dryer_expenses for all
  using (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'))
  with check (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'));

create policy "unit reads charges" on dryer_charges for select using (dryer_access(dryer_id) is not null);
create policy "unit writes charges" on dryer_charges for all
  using (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'))
  with check (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'));
create policy "planter reads own charges" on dryer_charges for select using (is_my_dryer_account(planter_ref));

create policy "unit reads payments" on dryer_payments for select
  using (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'));
create policy "unit adds payments" on dryer_payments for insert
  with check (dryer_access(dryer_id) in ('owner', 'accountant'));
create policy "owner edits payments" on dryer_payments for update using (dryer_access(dryer_id) = 'owner');
create policy "owner deletes payments" on dryer_payments for delete using (dryer_access(dryer_id) = 'owner');
create policy "planter reads own payments" on dryer_payments for select using (is_my_dryer_account(planter_ref));

create policy "unit reads days" on dryer_days for select
  using (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'));
create policy "unit reads allocations" on dryer_allocations for select
  using (dryer_access(dryer_id) in ('owner', 'manager', 'accountant'));

create policy "planter asks for slots" on dryer_slots for insert
  with check (planter_id = auth.uid()
              and exists (select 1 from dryers d where d.id = dryer_id and d.approved));
create policy "planter sees own slots" on dryer_slots for select using (planter_id = auth.uid());
create policy "planter cancels own slots" on dryer_slots for update
  using (planter_id = auth.uid()) with check (planter_id = auth.uid() and status = 'cancelled');
create policy "unit sees slots" on dryer_slots for select using (dryer_access(dryer_id) is not null);
create policy "unit answers slots" on dryer_slots for update
  using (dryer_access(dryer_id) in ('owner', 'manager'))
  with check (status in ('accepted', 'declined'));

create policy "owner reads audit" on dryer_audit for select
  using (dryer_access(dryer_id) = 'owner' or is_admin());

-- Grants (no automatic Data API grants on this project, see 0022).
grant select, insert, update, delete on dryers, dryer_rates, dryer_staff, dryer_planters,
  dryer_receipts, dryer_batches, dryer_deliveries, dryer_expenses, dryer_charges,
  dryer_payments, dryer_slots to authenticated;
grant select on dryer_batch_events, dryer_days, dryer_allocations, dryer_audit to authenticated;
grant all on dryers, dryer_rates, dryer_staff, dryer_planters, dryer_receipts, dryer_batches,
  dryer_batch_events, dryer_deliveries, dryer_expenses, dryer_charges, dryer_payments,
  dryer_days, dryer_allocations, dryer_slots, dryer_audit to service_role;

revoke all on function dryer_access(uuid), my_dryer(), is_my_dryer_account(uuid),
  dryer_rate_on(uuid, date, text), dryer_close_day(uuid, date, text, jsonb),
  dryer_reopen_day(uuid, date), dryer_finder(double precision, double precision) from public;
grant execute on function dryer_access(uuid), my_dryer(), is_my_dryer_account(uuid),
  dryer_rate_on(uuid, date, text), dryer_close_day(uuid, date, text, jsonb),
  dryer_reopen_day(uuid, date), dryer_finder(double precision, double precision)
  to authenticated, service_role;
