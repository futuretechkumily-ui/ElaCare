-- Insecticides named in the agri expert's stem borer notes (farm guide).
insert into chemicals (name, category, aliases) values
  ('Chlorantraniliprole 18.5% SC', 'insecticide', '{Chlorantraniliprole}'),
  ('Imidacloprid 70% WG', 'insecticide', '{Imidacloprid}'),
  ('Thiamethoxam 25% WG', 'insecticide', '{Thiamethoxam}'),
  ('Acetamiprid 20% SP', 'insecticide', '{Acetamiprid}'),
  ('Cyclaniliprole 10%', 'insecticide', '{Cyclaniliprole}'),
  ('Fipronil 5% SC', 'insecticide', '{Fipronil}'),
  ('Lambda-cyhalothrin 5% EC', 'insecticide', '{Lambda-cyhalothrin}'),
  ('Pyriproxyfen', 'insecticide', '{}'),
  ('Bifenthrin', 'insecticide', '{}'),
  ('Cyantraniliprole', 'insecticide', '{}')
on conflict (name) do nothing;
