-- Inputs named in the crop doctor and the stem-borer guide (expert notes
-- page 2), so planters can find them in the input search.
insert into chemicals (name, category, aliases) values
  ('Muriate of potash (MOP)', 'fertilizer', '{MOP,Potash}'),
  ('Potassium nitrate 13:0:45', 'fertilizer', '{13:0:45}'),
  ('Imidacloprid 17.8% SL', 'insecticide', '{Imidacloprid}'),
  ('Thiamethoxam 30% FS', 'insecticide', '{Thiamethoxam}'),
  ('Emamectin benzoate 5%', 'insecticide', '{Emamectin}'),
  ('Fipronil 15% + Chlorantraniliprole', 'insecticide', '{Fipronil}')
on conflict (name) do nothing;
