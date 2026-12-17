-- Call / WhatsApp between a planter and an agri store once a booking exists.
-- The planter gets the store's business number (or the owner's login number
-- when the store has none); the store owner gets the planter's number.
-- Cancelled bookings show nothing.
create or replace function booking_contact(p_booking uuid)
returns table (name text, phone text)
language sql stable security definer set search_path = public as $$
  select case when auth.uid() = b.planter_id then s.name else pl.full_name end,
         case when auth.uid() = b.planter_id then coalesce(nullif(s.phone, ''), ow.phone)
              else pl.phone end
  from bookings b
  join store_products sp on sp.id = b.product_id
  join stores s on s.id = sp.store_id
  join profiles ow on ow.id = s.owner_id
  join profiles pl on pl.id = b.planter_id
  where b.id = p_booking
    and b.status <> 'cancelled'
    and auth.uid() in (b.planter_id, s.owner_id);
$$;

revoke all on function booking_contact(uuid) from public;
grant execute on function booking_contact(uuid) to authenticated, service_role;
