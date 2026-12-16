-- Google Play Billing for the yearly plans (Jinu, 2026-12-16).
-- Play Store builds sell the plan only through Google Play (payments
-- policy); direct-install APKs keep UPI (migration 0019).
-- The Edge Function verify-play-purchase checks each purchase token with
-- Google and writes here with the service role; users can only read.

create or replace function plan_play_product(p_role text) returns text
language sql immutable as $$
  select case p_role
    when 'planter' then 'elacare_planter_yearly'
    when 'store_owner' then 'elacare_store_yearly'
    when 'buyer' then 'elacare_buyer_yearly'
  end
$$;

create table if not exists play_purchases (
  token text primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  product_id text not null,
  state text not null,
  expires_at timestamptz,
  updated_at timestamptz not null default now()
);
create index if not exists play_purchases_user_idx
  on play_purchases (user_id, updated_at desc);
alter table play_purchases enable row level security;
drop policy if exists "read own play purchases" on play_purchases;
create policy "read own play purchases" on play_purchases
  for select using (user_id = auth.uid() or is_admin());
-- No insert/update policies: only the Edge Function (service role) writes.

-- Called by the Edge Function after Google confirms a token. Sets the
-- plan's paid-until date to Google's expiry (never shortens a longer
-- UPI-paid year).
create or replace function apply_play_purchase(
  p_user uuid, p_token text, p_product text, p_state text,
  p_expires timestamptz
) returns timestamptz
language plpgsql security definer set search_path = public as $$
declare
  v_owner uuid;
  v_until timestamptz;
begin
  select user_id into v_owner from play_purchases where token = p_token;
  if v_owner is not null and v_owner <> p_user then
    raise exception 'token belongs to another account';
  end if;
  insert into play_purchases (token, user_id, product_id, state, expires_at)
    values (p_token, p_user, p_product, p_state, p_expires)
    on conflict (token) do update
      set state = excluded.state, expires_at = excluded.expires_at,
          product_id = excluded.product_id, updated_at = now();
  insert into subscriptions (user_id, trial_ends_at)
    values (p_user, now())
    on conflict (user_id) do nothing;
  update subscriptions
    set paid_until = greatest(coalesce(paid_until, p_expires), p_expires)
    where user_id = p_user and p_expires is not null
    returning paid_until into v_until;
  return v_until;
end $$;

revoke all on function apply_play_purchase(uuid, text, text, text, timestamptz)
  from public, anon, authenticated;
grant execute on function apply_play_purchase(uuid, text, text, text, timestamptz)
  to service_role;
