-- Advisor and admin roles, the admin control panel and store approval.
--
-- Nobody can make themselves an advisor or admin. An admin adds a phone
-- number to staff_invites (or promotes an existing account); the role is
-- applied when that phone logs in. The FIRST admin is created by hand in the
-- Supabase SQL editor, see README "Admin and advisors".
--
-- New enum values cannot be used inside the same transaction, so every check
-- below compares role::text and lives in plpgsql bodies.

alter type user_role add value if not exists 'advisor';
alter type user_role add value if not exists 'admin';

alter table profiles add column if not exists blocked boolean not null default false;

create or replace function phone10(p text) returns text
language sql immutable as $$
  select right(regexp_replace(coalesce(p, ''), '\D', '', 'g'), 10)
$$;

create or replace function is_admin() returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return exists (select 1 from profiles
    where id = auth.uid() and role::text = 'admin' and not blocked);
end $$;

create or replace function is_staff() returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return exists (select 1 from profiles
    where id = auth.uid() and role::text in ('admin', 'advisor') and not blocked);
end $$;

-- Phones the admin has added as advisor/admin, before their first login.
create table if not exists staff_invites (
  phone text primary key check (phone ~ '^[6-9][0-9]{9}$'),
  role user_role not null,
  full_name text,
  invited_by uuid references profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table staff_invites enable row level security;
create policy "admin manages invites" on staff_invites
  for all using (is_admin()) with check (is_admin());

-- The signed-in phone's pending staff role, for the login screen.
create or replace function my_invite() returns text
language plpgsql stable security definer set search_path = public as $$
declare r text;
begin
  select role::text into r from staff_invites
    where phone = phone10((select phone from auth.users where id = auth.uid()));
  return r;
end $$;

-- Profiles: invites decide staff roles; only an admin changes role or block.
-- auth.uid() is null in the SQL editor / service role, which may do anything.
create or replace function trg_profile_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare inv staff_invites;
begin
  if tg_op = 'INSERT' then
    select * into inv from staff_invites where phone = phone10(new.phone);
    if found then
      new.role := inv.role;
      delete from staff_invites where phone = inv.phone;
    elsif new.role::text in ('advisor', 'admin') and auth.uid() is not null then
      raise exception 'Advisor and admin roles are given by an admin';
    end if;
    if auth.uid() is not null then new.blocked := false; end if;
  elsif (new.role is distinct from old.role or new.blocked is distinct from old.blocked)
        and auth.uid() is not null and not is_admin() then
    raise exception 'Only an admin can change role or block status';
  end if;
  return new;
end $$;
drop trigger if exists profile_guard on profiles;
create trigger profile_guard before insert or update on profiles
  for each row execute function trg_profile_guard();

create policy "admin reads profiles" on profiles for select using (is_admin());

-- Admin RPCs -----------------------------------------------------------------

create or replace function admin_add_staff(p_phone text, p_name text, p_role text)
returns text
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if p_role not in ('advisor', 'admin') then raise exception 'bad role'; end if;
  update profiles
     set role = p_role::user_role,
         full_name = coalesce(nullif(trim(p_name), ''), full_name)
   where phone10(phone) = phone10(p_phone);
  if found then return 'updated'; end if;
  insert into staff_invites (phone, role, full_name, invited_by)
  values (phone10(p_phone), p_role::user_role, nullif(trim(p_name), ''), auth.uid())
  on conflict (phone) do update
    set role = excluded.role, full_name = excluded.full_name, invited_by = excluded.invited_by;
  return 'invited';
end $$;

-- Block = profile flag + Supabase Auth ban (no new logins or token refresh)
-- + end their sessions. Their data stays; unblock reverses it.
create or replace function admin_set_blocked(p_user uuid, p_blocked boolean)
returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if p_user = auth.uid() then raise exception 'cannot block yourself'; end if;
  update public.profiles set blocked = p_blocked where id = p_user;
  update auth.users
     set banned_until = case when p_blocked then 'infinity'::timestamptz end
   where id = p_user;
  if p_blocked then
    delete from auth.sessions where user_id = p_user;
  end if;
end $$;

create or replace function admin_stats() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return jsonb_build_object(
    'roles', (select coalesce(jsonb_object_agg(r, n), '{}'::jsonb) from
               (select role::text r, count(*) n from profiles where not blocked group by role) x),
    'blocked', (select count(*) from profiles where blocked),
    'open_cases', (select count(*) from advisory_cases where status = 'open'),
    'pending_stores', (select count(*) from stores where not approved),
    'invites', (select count(*) from staff_invites),
    'open_lots', (select count(*) from lots where status = 'open'));
end $$;

-- Announcement to every active user, or only to some roles.
create or replace function admin_announce(p_message text, p_roles text[])
returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if coalesce(trim(p_message), '') = '' then raise exception 'empty message'; end if;
  insert into notifications (user_id, kind, data)
  select id, 'announcement', jsonb_build_object('texts', jsonb_build_object('en', trim(p_message)))
    from profiles
   where not blocked
     and (p_roles is null or cardinality(p_roles) = 0 or role::text = any (p_roles));
  get diagnostics n = row_count;
  return n;
end $$;

revoke all on function admin_add_staff(text, text, text) from public, anon;
revoke all on function admin_set_blocked(uuid, boolean) from public, anon;
revoke all on function admin_stats() from public, anon;
revoke all on function admin_announce(text, text[]) from public, anon;
grant execute on function admin_add_staff(text, text, text) to authenticated;
grant execute on function admin_set_blocked(uuid, boolean) to authenticated;
grant execute on function admin_stats() to authenticated;
grant execute on function admin_announce(text, text[]) to authenticated;
grant execute on function my_invite() to authenticated;

-- Advisor inbox ----------------------------------------------------------------

alter table advisory_cases add column if not exists planter_name text;
alter table advisory_cases add column if not exists place text;
alter table advisory_cases add column if not exists advisor_name text;
alter table advisory_cases add column if not exists answered_by uuid references profiles(id) on delete set null;

create policy "staff read cases" on advisory_cases for select using (is_staff());
create policy "staff answer cases" on advisory_cases for update
  using (is_staff()) with check (is_staff());

-- Name and place for the advisor; who answered; tell the staff about new cases.
create or replace function trg_case_fill() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    select full_name, panchayat into new.planter_name, new.place
      from profiles where id = new.planter_id;
  elsif new.status = 'answered' and old.status <> 'answered' and is_staff() then
    new.answered_by := auth.uid();
  end if;
  return new;
end $$;
drop trigger if exists case_fill on advisory_cases;
create trigger case_fill before insert or update on advisory_cases
  for each row execute function trg_case_fill();

create or replace function trg_case_new_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare s record;
begin
  for s in select id from profiles where role::text in ('advisor', 'admin') and not blocked loop
    perform notify(s.id, 'case_new', jsonb_build_object('name', coalesce(new.planter_name, '')));
  end loop;
  return new;
end $$;
drop trigger if exists case_new_notify on advisory_cases;
create trigger case_new_notify after insert on advisory_cases
  for each row execute function trg_case_new_notify();

-- Store approval ---------------------------------------------------------------

alter table stores add column if not exists approved boolean not null default false;
update stores set approved = true;  -- stores that already exist stay visible

drop policy if exists "anyone reads stores" on stores;
create policy "read approved stores" on stores for select
  using (approved or owner_id = auth.uid() or is_admin());
create policy "admin approves stores" on stores for update
  using (is_admin()) with check (is_admin());

-- Owners cannot approve their own store.
create or replace function trg_store_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not is_admin() then
    if tg_op = 'INSERT' then
      new.approved := false;
    else
      new.approved := old.approved;
    end if;
  end if;
  return new;
end $$;
drop trigger if exists store_guard on stores;
create trigger store_guard before insert or update on stores
  for each row execute function trg_store_guard();

create or replace function trg_store_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare s record;
begin
  if tg_op = 'INSERT' and not new.approved then
    for s in select id from profiles where role::text = 'admin' and not blocked loop
      perform notify(s.id, 'store_new', jsonb_build_object('store', new.name));
    end loop;
  elsif tg_op = 'UPDATE' and new.approved and not old.approved then
    perform notify(new.owner_id, 'store_approved', jsonb_build_object('store', new.name));
  end if;
  return new;
end $$;
drop trigger if exists store_notify on stores;
create trigger store_notify after insert or update of approved on stores
  for each row execute function trg_store_notify();

-- Auction prices: the admin may enter or correct a day.
create policy "admin writes auction prices" on auction_prices
  for all using (is_admin()) with check (is_admin());
