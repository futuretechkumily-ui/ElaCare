-- Worker message display fields, and auction prices readable by everyone.

alter table worker_messages add column if not exists sender_name text;
alter table worker_messages add column if not exists from_worker boolean not null default false;

alter table auction_prices add column if not exists lots_sold int;
alter table auction_prices add column if not exists quantity_kg numeric(12,1);
alter table auction_prices enable row level security;
create policy "anyone reads auction prices" on auction_prices for select using (true);
-- Prices are entered by an admin (service role) from the Spices Board daily e-auction report.
