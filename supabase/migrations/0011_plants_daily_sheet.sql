-- Number of plants per plot (lime and input quantities are per plant).
alter table plots add column if not exists plants int;
