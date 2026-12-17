-- Map points for every login. Planters already have farms (lat/lon);
-- buyers, store owners, worker leaders and dryers can mark where they are.
-- A personal point is shown only to the other side of a deal or booking,
-- together with the phone number. Business points (stores, dryers) are public.
alter table profiles add column if not exists lat double precision
  check (lat between -90 and 90);
alter table profiles add column if not exists lon double precision
  check (lon between -180 and 180);

-- A planter's point: first farm with a map point, else their own point.
create or replace function planter_point(p uuid, out lat double precision, out lon double precision)
language sql stable security definer set search_path = public as $$
  select coalesce(f.lat, pr.lat), coalesce(f.lon, pr.lon)
  from profiles pr
  left join lateral (
    select fa.lat, fa.lon from farms fa
    where fa.owner_id = pr.id and fa.lat is not null
    order by fa.created_at limit 1
  ) f on true
  where pr.id = p;
$$;
revoke all on function planter_point(uuid) from public;

drop function if exists deal_contact(uuid);
create function deal_contact(p_quote uuid)
returns table (name text, phone text, lat double precision, lon double precision)
language sql stable security definer set search_path = public as $$
  select o.full_name, o.phone,
         case when auth.uid() = l.planter_id then o.lat else (planter_point(o.id)).lat end,
         case when auth.uid() = l.planter_id then o.lon else (planter_point(o.id)).lon end
  from quotes q
  join lots l on l.id = q.lot_id
  join profiles o on o.id = case when auth.uid() = l.planter_id
                                 then q.buyer_id else l.planter_id end
  where q.id = p_quote
    and q.status = 'accepted'
    and auth.uid() in (l.planter_id, q.buyer_id);
$$;
revoke all on function deal_contact(uuid) from public;
grant execute on function deal_contact(uuid) to authenticated, service_role;

drop function if exists booking_contact(uuid);
create function booking_contact(p_booking uuid)
returns table (name text, phone text, lat double precision, lon double precision)
language sql stable security definer set search_path = public as $$
  select case when auth.uid() = b.planter_id then s.name else pl.full_name end,
         case when auth.uid() = b.planter_id then coalesce(nullif(s.phone, ''), ow.phone)
              else pl.phone end,
         case when auth.uid() = b.planter_id then s.lat else (planter_point(pl.id)).lat end,
         case when auth.uid() = b.planter_id then s.lon else (planter_point(pl.id)).lon end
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
