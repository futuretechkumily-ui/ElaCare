-- Supabase Security Advisor: "Security Definer View" on labour_rating_stats.
--
-- The view must average ratings that the reader cannot see row by row
-- (labour_ratings only shows your own), so it ran with its owner's rights.
-- Now a security definer function does the averaging and the view itself
-- runs with the reader's rights. Same columns, so the app (old versions
-- too) keeps reading labour_rating_stats as before. Only signed-in users
-- can read it, as before; nothing but the average and count leaves.

create or replace function labour_rating_stats_rows()
returns table (ratee_id uuid, avg_stars numeric, ratings int)
language sql stable security definer set search_path = public as $$
  select r.ratee_id, round(avg(r.stars)::numeric, 1), count(*)::int
  from labour_ratings r group by r.ratee_id;
$$;
revoke all on function labour_rating_stats_rows() from public, anon;
grant execute on function labour_rating_stats_rows() to authenticated, service_role;

create or replace view labour_rating_stats with (security_invoker = true) as
  select ratee_id, avg_stars, ratings from labour_rating_stats_rows();
revoke all on labour_rating_stats from anon;
grant select on labour_rating_stats to authenticated, service_role;

-- "RLS Disabled in Public" on spatial_ref_sys is PostGIS's own list of map
-- coordinate systems (public reference data, no user data). It belongs to
-- the extension, so it is left as it is.
