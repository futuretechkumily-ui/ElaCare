-- Store staff salary, advances and pay slips (Jinu, plan 9B; built 2026-12-25).
--
-- staff_pay: monthly salary or daily wage of one staff member.
-- staff_advances: money given before pay day; taken off that month's slip.
-- staff_payslips: one slip per staff member per month, a snapshot of the
--   numbers the owner saved (later edits to attendance do not change it).
-- The owner (store_staff.owner_id) manages all three; the staff member (by
-- phone, is_my_staff_row) reads their own advances and slips. A new slip
-- notifies the staff member.

create table if not exists staff_pay (
  staff_id uuid primary key references store_staff(id) on delete cascade,
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  pay_type text not null default 'month' check (pay_type in ('month', 'day')),
  rate numeric(10,2) not null check (rate >= 0 and rate <= 1000000),
  updated_at timestamptz not null default now()
);

create table if not exists staff_advances (
  id uuid primary key default gen_random_uuid(),
  staff_id uuid not null references store_staff(id) on delete cascade,
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  day date not null,
  amount numeric(10,2) not null check (amount > 0 and amount <= 1000000),
  note text not null default '' check (length(note) <= 200),
  created_at timestamptz not null default now()
);
create index if not exists staff_advances_staff on staff_advances (staff_id, day);

create table if not exists staff_payslips (
  id uuid primary key default gen_random_uuid(),
  staff_id uuid not null references store_staff(id) on delete cascade,
  owner_id uuid not null default auth.uid() references profiles(id) on delete cascade,
  -- First day of the month.
  month date not null check (extract(day from month) = 1),
  pay_type text not null check (pay_type in ('month', 'day')),
  rate numeric(10,2) not null check (rate >= 0),
  days_in_month smallint not null check (days_in_month between 28 and 31),
  present numeric(4,1) not null default 0,
  half_days smallint not null default 0,
  leave_days smallint not null default 0,
  off_days smallint not null default 0,
  absent_days smallint not null default 0,
  late_days smallint not null default 0,
  paid_days numeric(4,1) not null check (paid_days between 0 and 31),
  gross numeric(10,2) not null check (gross >= 0),
  extra numeric(10,2) not null default 0 check (extra >= 0),
  advances numeric(10,2) not null default 0 check (advances >= 0),
  deduction numeric(10,2) not null default 0 check (deduction >= 0),
  net numeric(10,2) not null,
  note text not null default '' check (length(note) <= 300),
  paid_on date,
  paid_by text check (paid_by in ('cash', 'upi', 'bank')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (staff_id, month)
);
create index if not exists staff_payslips_owner on staff_payslips (owner_id, month);

-- The row's owner must own the staff member.
create or replace function trg_staff_pay_owner() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' then
    new.owner_id := old.owner_id;
    new.staff_id := old.staff_id;
  end if;
  if not exists (select 1 from store_staff s
                 where s.id = new.staff_id and s.owner_id = new.owner_id) then
    raise exception 'not_your_staff';
  end if;
  if tg_table_name = 'staff_payslips' then
    new.updated_at := now();
    if new.net <> new.gross + new.extra - new.advances - new.deduction then
      raise exception 'net_mismatch';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists staff_pay_owner on staff_pay;
create trigger staff_pay_owner before insert or update on staff_pay
  for each row execute function trg_staff_pay_owner();
drop trigger if exists staff_advances_owner on staff_advances;
create trigger staff_advances_owner before insert or update on staff_advances
  for each row execute function trg_staff_pay_owner();
drop trigger if exists staff_payslips_owner on staff_payslips;
create trigger staff_payslips_owner before insert or update on staff_payslips
  for each row execute function trg_staff_pay_owner();

alter table staff_pay enable row level security;
alter table staff_advances enable row level security;
alter table staff_payslips enable row level security;

drop policy if exists "owner pay" on staff_pay;
create policy "owner pay" on staff_pay for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid() and is_store_owner());
drop policy if exists "staff reads own pay" on staff_pay;
create policy "staff reads own pay" on staff_pay for select to authenticated
  using (is_my_staff_row(staff_id));

drop policy if exists "owner advances" on staff_advances;
create policy "owner advances" on staff_advances for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid() and is_store_owner());
drop policy if exists "staff reads own advances" on staff_advances;
create policy "staff reads own advances" on staff_advances for select to authenticated
  using (is_my_staff_row(staff_id));

drop policy if exists "owner payslips" on staff_payslips;
create policy "owner payslips" on staff_payslips for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid() and is_store_owner());
drop policy if exists "staff reads own payslips" on staff_payslips;
create policy "staff reads own payslips" on staff_payslips for select to authenticated
  using (is_my_staff_row(staff_id));

grant select, insert, update, delete on staff_pay, staff_advances, staff_payslips to authenticated;
grant all on staff_pay, staff_advances, staff_payslips to service_role;

-- Tell the staff member when a slip is made or marked paid.
create or replace function trg_payslip_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  s store_staff;
  v_user uuid;
  v_store text;
begin
  if tg_op = 'UPDATE' and new.paid_on is not distinct from old.paid_on then
    return new;
  end if;
  select * into s from store_staff where id = new.staff_id;
  v_user := staff_user(s.phone);
  if v_user is null then return new; end if;
  v_store := coalesce((select st.name from stores st where st.owner_id = s.owner_id
                       order by st.created_at limit 1),
                      (select full_name from profiles where id = s.owner_id));
  insert into notifications (user_id, kind, data)
    values (v_user,
      case when tg_op = 'UPDATE' and new.paid_on is not null then 'staff_paid'
           else 'staff_payslip' end,
      jsonb_build_object('store', v_store, 'month', to_char(new.month, 'MM/YYYY'),
        'net', rtrim(to_char(new.net, 'FM99999990.99'), '.')));
  return new;
end $$;
drop trigger if exists payslip_notify on staff_payslips;
create trigger payslip_notify after insert or update on staff_payslips
  for each row execute function trg_payslip_notify();
