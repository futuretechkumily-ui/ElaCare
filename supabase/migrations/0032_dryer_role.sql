-- New login: cardamom drying unit (Jinu, 2026-12-18). Its own migration
-- because a new enum value cannot be used in the transaction that adds it.
-- Plan: Rs 1,000 a year after a 60-day trial; no ElaCare commission.
alter type user_role add value if not exists 'dryer';

create or replace function plan_price(p_role text) returns int
language sql immutable as $$
  select case p_role
    when 'planter' then 399
    when 'store_owner' then 1999
    when 'buyer' then 2999
    when 'dryer' then 1000
  end
$$;

create or replace function plan_trial_days(p_role text) returns int
language sql immutable as $$
  select case p_role
    when 'planter' then 60
    when 'store_owner' then 30
    when 'buyer' then 30
    when 'dryer' then 60
  end
$$;

create or replace function plan_play_product(p_role text) returns text
language sql immutable as $$
  select case p_role
    when 'planter' then 'elacare_planter_yearly'
    when 'store_owner' then 'elacare_store_yearly'
    when 'buyer' then 'elacare_buyer_yearly'
    when 'dryer' then 'elacare_dryer_yearly'
  end
$$;
