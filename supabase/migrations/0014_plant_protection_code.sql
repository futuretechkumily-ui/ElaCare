-- Products named in the Spices Board Plant Protection Code for Small Cardamom
-- (2020), so planters can find them in the input search. Monocrotophos is
-- left out on purpose: it is banned in Kerala.
insert into chemicals (name, category, aliases) values
  ('Fosetyl-Aluminium 80% WP', 'fungicide', '{Fosetyl}'),
  ('Diafenthiuron 50% WP', 'insecticide', '{Diafenthiuron}'),
  ('Quinalphos 25% EC', 'insecticide', '{Quinalphos}'),
  ('Beauveria bassiana', 'bio', '{Beauveria}'),
  ('Metarhizium anisopliae', 'bio', '{Metarhizium}'),
  ('Neem cake', 'fertilizer', '{}')
on conflict (name) do nothing;
