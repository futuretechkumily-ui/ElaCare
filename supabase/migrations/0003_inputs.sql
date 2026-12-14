-- Agri-input marketplace: simple coordinates for stores, names on bookings,
-- chemical aliases, and the starting chemical master list.

alter table stores add column if not exists place text;
alter table stores add column if not exists lat double precision;
alter table stores add column if not exists lon double precision;
alter table stores alter column location drop not null;
alter table bookings add column if not exists planter_name text;
alter table chemicals add column if not exists aliases text[] not null default '{}';

alter table stores enable row level security;
alter table chemicals enable row level security;
create policy "anyone reads stores" on stores for select using (true);
create policy "owner manages store" on stores for all using (owner_id = auth.uid());
create policy "anyone reads chemicals" on chemicals for select using (true);

insert into chemicals (name, category, aliases) values
  ('Copper Oxychloride 50% WP', 'fungicide', '{COC}'),
  ('Copper Sulphate', 'fungicide', '{"Bordeaux mixture","Bordeaux mixture 1%"}'),
  ('Potassium Phosphonate', 'fungicide', '{"Phosphonic acid"}'),
  ('Mancozeb 75% WP', 'fungicide', '{}'),
  ('Carbendazim 12% + Mancozeb 63% WP', 'fungicide', '{}'),
  ('Trichoderma (bio-fungicide)', 'bio', '{Trichoderma}'),
  ('Pseudomonas fluorescens', 'bio', '{Pseudomonas}'),
  ('Neem oil 0.03%', 'bio', '{Neem}'),
  ('Dolomite / agricultural lime', 'lime', '{Lime,Dolomite}'),
  ('Urea 46% N', 'fertilizer', '{Urea}'),
  ('Rock phosphate', 'fertilizer', '{Rajphos}'),
  ('Muriate of Potash (MOP)', 'fertilizer', '{MOP,Potash}'),
  ('NPK 18:18:18', 'fertilizer', '{}')
on conflict (name) do nothing;
