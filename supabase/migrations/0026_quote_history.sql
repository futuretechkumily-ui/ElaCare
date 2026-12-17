-- Buyer quote history: every quote with its lot's code, grade and outcome.
-- When a lot is sold, every buyer who quoted on it sees the accepted price
-- per kg and the date, never who sold or who bought.

alter table lots add column if not exists sold_at timestamptz;

create or replace function lots_mark_sold_at() returns trigger
language plpgsql as $$
begin
  if new.status = 'sold' and old.status is distinct from 'sold' then
    new.sold_at := coalesce(new.sold_at, now());
  end if;
  return new;
end $$;

drop trigger if exists lots_sold_at on lots;
create trigger lots_sold_at before update of status on lots
  for each row execute function lots_mark_sold_at();

-- Buyers can no longer read a lot once it is sold (RLS shows open lots only),
-- so the history comes through this function, limited to the caller's quotes.
create or replace function quote_history()
returns table (
  quote_id uuid,
  lot_id uuid,
  lot_code text,
  size_grade text,
  lot_qty numeric,
  lot_status text,
  sold_price numeric,
  sold_at timestamptz
)
language sql stable security definer set search_path = public as $$
  select q.id, l.id, l.code, l.size_grade, l.quantity_kg, l.status,
         case when l.status = 'sold' then
           (select a.price_per_kg from quotes a
             where a.lot_id = l.id and a.status = 'accepted' limit 1)
         end,
         l.sold_at
    from quotes q
    join lots l on l.id = q.lot_id
   where q.buyer_id = auth.uid();
$$;

revoke all on function quote_history() from public, anon;
grant execute on function quote_history() to authenticated, service_role;

-- Tell the other buyers the price the lot went for (no names).
create or replace function notify_lot_sold_price() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_code text;
  b record;
begin
  if new.status = 'accepted' and old.status is distinct from 'accepted' then
    select code into v_code from lots where id = new.lot_id;
    for b in select buyer_id from quotes
              where lot_id = new.lot_id and id <> new.id loop
      perform notify(b.buyer_id, 'lot_sold_price', jsonb_build_object(
        'lot', v_code, 'price', new.price_per_kg));
    end loop;
  end if;
  return new;
end $$;

drop trigger if exists quote_sold_price_notify on quotes;
create trigger quote_sold_price_notify after update of status on quotes
  for each row execute function notify_lot_sold_price();
