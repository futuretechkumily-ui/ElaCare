-- Free trial and yearly plans (Jinu, 2026-12-16).
-- Planter 60-day trial then Rs 399/year; store owner and cardamom buyer
-- 30-day trial then Rs 1,999 and Rs 2,999/year. Workers, advisors and
-- admins are always free. Payment is by UPI; the user types the UPI
-- reference number and an admin checks it against the bank statement.
-- Keep prices in step with lib/billing/billing.dart.

create or replace function plan_price(p_role text) returns int
language sql immutable as $$
  select case p_role
    when 'planter' then 399
    when 'store_owner' then 1999
    when 'buyer' then 2999
  end
$$;

create or replace function plan_trial_days(p_role text) returns int
language sql immutable as $$
  select case p_role
    when 'planter' then 60
    when 'store_owner' then 30
    when 'buyer' then 30
  end
$$;

create table if not exists subscriptions (
  user_id uuid primary key references profiles(id) on delete cascade,
  trial_ends_at timestamptz not null,
  paid_until timestamptz,
  created_at timestamptz not null default now()
);
alter table subscriptions enable row level security;
drop policy if exists "read own plan" on subscriptions;
create policy "read own plan" on subscriptions
  for select using (user_id = auth.uid() or is_admin());

create table if not exists payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  amount int not null check (amount > 0),
  upi_ref text not null check (upi_ref ~ '^[A-Za-z0-9]{6,40}$'),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by uuid references profiles(id) on delete set null
);
-- One UPI reference can be claimed once (a rejected one may be retried).
create unique index if not exists payments_ref_once
  on payments (upi_ref) where status <> 'rejected';
create index if not exists payments_pending_idx
  on payments (created_at) where status = 'pending';
alter table payments enable row level security;
drop policy if exists "read own payments" on payments;
create policy "read own payments" on payments
  for select using (user_id = auth.uid() or is_admin());
-- No insert/update policies: only the functions below write.

-- The caller's plan. Starts the trial on the first call, so users who
-- signed up before this migration get a full trial from today.
create or replace function my_subscription() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  v_sub subscriptions;
begin
  select role::text into v_role from profiles where id = auth.uid();
  if v_role is null then raise exception 'no profile'; end if;
  if plan_price(v_role) is null then
    return jsonb_build_object('free', true);
  end if;
  insert into subscriptions (user_id, trial_ends_at)
    values (auth.uid(), now() + make_interval(days => plan_trial_days(v_role)))
    on conflict (user_id) do nothing;
  select * into v_sub from subscriptions where user_id = auth.uid();
  return jsonb_build_object(
    'free', false,
    'trial_ends_at', v_sub.trial_ends_at,
    'paid_until', v_sub.paid_until,
    'price', plan_price(v_role),
    'pending', exists (select 1 from payments
      where user_id = auth.uid() and status = 'pending'));
end $$;

create or replace function submit_payment(p_ref text) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  v_id uuid;
begin
  select role::text into v_role from profiles
    where id = auth.uid() and not blocked;
  if plan_price(v_role) is null then raise exception 'no plan for role'; end if;
  if trim(p_ref) !~ '^[A-Za-z0-9]{6,40}$' then
    raise exception 'bad ref';
  end if;
  begin
    insert into payments (user_id, amount, upi_ref)
      values (auth.uid(), plan_price(v_role), trim(p_ref))
      returning id into v_id;
  exception when unique_violation then
    raise exception 'ref already used';
  end;
  -- Tell every admin.
  insert into notifications (user_id, kind, data)
    select id, 'payment_new',
      jsonb_build_object('amount', plan_price(v_role), 'ref', trim(p_ref))
    from profiles where role::text = 'admin' and not blocked;
  return v_id;
end $$;

create or replace function admin_pending_payments()
returns table (id uuid, name text, phone text, role text, amount int,
  upi_ref text, created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return query
    select p.id, pr.full_name, pr.phone, pr.role::text, p.amount, p.upi_ref,
      p.created_at
    from payments p join profiles pr on pr.id = p.user_id
    where p.status = 'pending'
    order by p.created_at;
end $$;

-- Approve adds one year, starting from whichever is later: today, the end
-- of the trial, or the end of the current paid year.
create or replace function admin_decide_payment(p_id uuid, p_approve boolean)
returns void
language plpgsql security definer set search_path = public as $$
declare
  v_pay payments;
begin
  if not is_admin() then raise exception 'admin only'; end if;
  update payments
    set status = case when p_approve then 'approved' else 'rejected' end,
        decided_at = now(), decided_by = auth.uid()
    where id = p_id and status = 'pending'
    returning * into v_pay;
  if v_pay.id is null then return; end if;
  if p_approve then
    insert into subscriptions (user_id, trial_ends_at)
      values (v_pay.user_id, now())
      on conflict (user_id) do nothing;
    update subscriptions
      set paid_until = greatest(now(), trial_ends_at,
        coalesce(paid_until, now())) + interval '1 year'
      where user_id = v_pay.user_id;
  end if;
  insert into notifications (user_id, kind, data)
    values (v_pay.user_id,
      case when p_approve then 'payment_ok' else 'payment_rejected' end,
      jsonb_build_object('amount', v_pay.amount, 'ref', v_pay.upi_ref));
end $$;

revoke all on function my_subscription() from public, anon;
revoke all on function submit_payment(text) from public, anon;
revoke all on function admin_pending_payments() from public, anon;
revoke all on function admin_decide_payment(uuid, boolean) from public, anon;
grant execute on function my_subscription() to authenticated;
grant execute on function submit_payment(text) to authenticated;
grant execute on function admin_pending_payments() to authenticated;
grant execute on function admin_decide_payment(uuid, boolean) to authenticated;
