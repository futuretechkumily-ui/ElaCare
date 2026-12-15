-- Call / WhatsApp buttons. Phone numbers are shown only where there is a
-- relationship (decided with Jinu, 2026-12-16):
--   * stores: the shop's business number, entered by the owner, shown on
--     approved stores to everyone;
--   * advisors: their login phone, to any signed-in user;
--   * planter <-> buyer: only after the planter accepts that buyer's quote.

alter table stores add column if not exists phone text
  check (phone is null or phone ~ '^[6-9][0-9]{9}$');

create or replace function advisor_contacts()
returns table (name text, phone text)
language sql stable security definer set search_path = public as $$
  select p.full_name, p.phone from profiles p
  where p.role::text = 'advisor' and not p.blocked and auth.uid() is not null
  order by p.full_name;
$$;

create or replace function deal_contact(p_quote uuid)
returns table (name text, phone text)
language sql stable security definer set search_path = public as $$
  select o.full_name, o.phone
  from quotes q
  join lots l on l.id = q.lot_id
  join profiles o on o.id = case when auth.uid() = l.planter_id
                                 then q.buyer_id else l.planter_id end
  where q.id = p_quote
    and q.status = 'accepted'
    and auth.uid() in (l.planter_id, q.buyer_id);
$$;

revoke all on function advisor_contacts() from public;
revoke all on function deal_contact(uuid) from public;
grant execute on function advisor_contacts() to authenticated;
grant execute on function deal_contact(uuid) to authenticated;
