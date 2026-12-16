-- Planters can keep several farms in different places, each with a point
-- picked on a map. farms already allowed many rows per owner; this adds plain
-- lat/lon columns the app can read back (location stays for spatial queries).
alter table farms add column if not exists lat double precision
  check (lat between -90 and 90);
alter table farms add column if not exists lon double precision
  check (lon between -180 and 180);

update farms
   set lat = st_y(location::geometry),
       lon = st_x(location::geometry)
 where location is not null and lat is null;

create index if not exists farms_owner_idx on farms (owner_id, created_at);
