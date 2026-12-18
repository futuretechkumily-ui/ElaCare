-- Security fix: the profile's phone must be the phone that signed in with
-- OTP, never a number the app sends. Before this, a user could save another
-- number in their profile and so take an admin/advisor invite meant for that
-- number, or receive a role the admin gave to that number.
-- The SQL editor / service role (auth.uid() is null) may still set any phone.

create or replace function trg_profile_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  inv staff_invites;
  real_phone text;
begin
  if auth.uid() is not null then
    select phone into real_phone from auth.users where id = auth.uid();
    if tg_op = 'INSERT' and new.id is distinct from auth.uid() then
      raise exception 'A profile can only be made for yourself';
    end if;
    if real_phone is null or real_phone = '' then
      raise exception 'Sign in with your phone number first';
    end if;
    new.phone := real_phone;
  end if;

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

-- Put the signed-in phone back on any profile whose phone was changed.
update profiles p
   set phone = u.phone
  from auth.users u
 where u.id = p.id
   and coalesce(u.phone, '') <> ''
   and phone10(p.phone) is distinct from phone10(u.phone);
