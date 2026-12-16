-- Potash products for the potash-deficiency entry in the crop doctor, so
-- planters can find them in the input search.
insert into chemicals (name, category, aliases) values
  ('Muriate of potash (MOP)', 'fertilizer', '{MOP,Potash}'),
  ('Potassium nitrate 13:0:45', 'fertilizer', '{13:0:45}')
on conflict (name) do nothing;
