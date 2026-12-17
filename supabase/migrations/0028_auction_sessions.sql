-- Spices Board runs two small-cardamom e-auctions most days. Keep each one
-- (auctioneer, lots, arrived/sold kg, max/min/avg price) next to the day's
-- weighted average so the app can show both and the average.
alter table auction_prices add column if not exists sessions jsonb;
