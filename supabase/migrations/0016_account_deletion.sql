-- Account deletion (Google Play requirement). The `delete-account` Edge
-- Function removes the user's photos and then the auth user; deleting the
-- auth user deletes the profile, and these foreign keys make the rest follow:
--   * lots (and their quotes), the user's own quotes, worker messages: deleted;
--   * a planter's store bookings: kept for the store's bill/commission
--     records, but the planter link is removed (planter_id becomes null);
--   * a store owner's store, products and that store's bookings: deleted.
-- Everything else already had "on delete cascade" (farms, diary, soil tests,
-- daily sheet, cases, notifications, group orders, stores).

alter table lots drop constraint if exists lots_planter_id_fkey,
  add constraint lots_planter_id_fkey foreign key (planter_id)
    references profiles(id) on delete cascade;

alter table quotes drop constraint if exists quotes_buyer_id_fkey,
  add constraint quotes_buyer_id_fkey foreign key (buyer_id)
    references profiles(id) on delete cascade;

alter table worker_messages drop constraint if exists worker_messages_sender_id_fkey,
  add constraint worker_messages_sender_id_fkey foreign key (sender_id)
    references profiles(id) on delete cascade;
alter table worker_messages drop constraint if exists worker_messages_recipient_id_fkey,
  add constraint worker_messages_recipient_id_fkey foreign key (recipient_id)
    references profiles(id) on delete cascade;

alter table bookings alter column planter_id drop not null;
alter table bookings drop constraint if exists bookings_planter_id_fkey,
  add constraint bookings_planter_id_fkey foreign key (planter_id)
    references profiles(id) on delete set null;

-- A store owner's deletion removes the store and its products; their
-- bookings go too (otherwise the products could not be deleted).
alter table bookings drop constraint if exists bookings_product_id_fkey,
  add constraint bookings_product_id_fkey foreign key (product_id)
    references store_products(id) on delete cascade;

-- The only admin may not delete themselves (nobody could manage the app).
create or replace function can_delete_me() returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (
    select 1 from profiles me
    where me.id = auth.uid() and me.role::text = 'admin'
      and not exists (select 1 from profiles o
                      where o.role::text = 'admin' and o.id <> me.id and not o.blocked));
$$;
revoke all on function can_delete_me() from public;
grant execute on function can_delete_me() to authenticated;
