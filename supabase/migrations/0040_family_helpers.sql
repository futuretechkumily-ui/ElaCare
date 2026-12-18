-- Family helper: an owner (planter, dryer, ...) lets up to 3 phones, such as a
-- son or a supervisor, manage the account from their own phone.
--
-- How it works: the helper signs in with their own number. When they open the
-- owner's account, the app adds the header `x-act-as: <owner id>` to every API
-- call. PostgREST runs public.elacare_pre_request() before each call; if this
-- phone is a helper of that owner, it swaps the user id in the request's JWT
-- claims, so auth.uid() (and so every existing RLS policy and function) treats
-- the call as the owner's. Without the header nothing changes.

create table if not exists account_helpers (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  helper_name text not null default '',
  helper_phone text not null check (helper_phone ~ '^[6-9][0-9]{9}$'),
  created_at timestamptz not null default now(),
  unique (owner_id, helper_phone)
);
create index if not exists account_helpers_phone on account_helpers (helper_phone);

alter table account_helpers enable row level security;

-- The real signed-in user, also while acting for an owner.
create or replace function real_uid() returns uuid
language sql stable as $$
  select coalesce(nullif(current_setting('elacare.helper', true), '')::uuid, auth.uid())
$$;

-- True when the signed-in phone may act for p_owner (staff accounts can't
-- be handed over).
create or replace function can_act_for(p_owner text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare
  me_phone text;
begin
  if p_owner is null or p_owner !~ '^[0-9a-f-]{36}$' then return false; end if;
  select phone10(phone) into me_phone from auth.users where id = real_uid();
  if me_phone is null or me_phone = '' then return false; end if;
  return exists (
    select 1 from account_helpers h join profiles p on p.id = h.owner_id
     where h.owner_id = p_owner::uuid
       and h.helper_phone = me_phone
       and p.role::text not in ('advisor', 'admin')
       and not coalesce(p.blocked, false)
  );
end $$;

drop policy if exists "owner reads helpers" on account_helpers;
create policy "owner reads helpers" on account_helpers for select to authenticated
  using (owner_id = auth.uid());
-- Only the owner, on their own phone (not a helper), adds or removes helpers.
drop policy if exists "owner adds helpers" on account_helpers;
create policy "owner adds helpers" on account_helpers for insert to authenticated
  with check (
    owner_id = auth.uid()
    and coalesce(current_setting('elacare.helper', true), '') = ''
    and helper_phone <> (select phone10(phone) from profiles where id = auth.uid())
    and (select count(*) from account_helpers h where h.owner_id = auth.uid()) < 3
  );
drop policy if exists "owner removes helpers" on account_helpers;
create policy "owner removes helpers" on account_helpers for delete to authenticated
  using (owner_id = auth.uid() and coalesce(current_setting('elacare.helper', true), '') = '');

grant select, insert, delete on account_helpers to authenticated;
grant all on account_helpers to service_role;

-- Accounts the signed-in phone helps, for the account switcher.
create or replace function my_helped_accounts()
returns table (owner_id uuid, full_name text, role text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.role::text
    from account_helpers h join profiles p on p.id = h.owner_id
   where h.helper_phone = phone10((select phone from auth.users where id = real_uid()))
     and p.role::text not in ('advisor', 'admin')
     and not coalesce(p.blocked, false)
   order by p.full_name
$$;

-- The id the server uses for this call (the owner's while acting).
create or replace function acting_whoami() returns uuid
language sql stable as $$ select auth.uid() $$;

-- Runs before every API call. Must never fail for normal calls.
create or replace function elacare_pre_request() returns void
language plpgsql security definer set search_path = public as $$
declare
  want text;
  claims jsonb;
  me text;
begin
  begin
    want := nullif(current_setting('request.headers', true), '')::json ->> 'x-act-as';
  exception when others then
    return;
  end;
  if want is null or want = '' then return; end if;
  claims := nullif(current_setting('request.jwt.claims', true), '')::jsonb;
  me := claims ->> 'sub';
  if me is null or me = want then return; end if;
  perform set_config('elacare.helper', me, true);
  if not can_act_for(want) then
    raise exception 'not_helper' using errcode = '42501';
  end if;
  perform set_config('request.jwt.claims', jsonb_set(claims, '{sub}', to_jsonb(want))::text, true);
  perform set_config('request.jwt.claim.sub', want, true);
end $$;

grant execute on function elacare_pre_request() to anon, authenticated, service_role;
grant execute on function real_uid(), can_act_for(text), my_helped_accounts(), acting_whoami()
  to authenticated, service_role;

-- Helpers upload photos into the owner's folder.
drop policy if exists "helpers upload lot photos" on storage.objects;
create policy "helpers upload lot photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'lot-photos' and public.can_act_for((storage.foldername(name))[1]));
drop policy if exists "helpers upload case photos" on storage.objects;
create policy "helpers upload case photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'case-photos' and public.can_act_for((storage.foldername(name))[1]));
drop policy if exists "helpers upload dryer photos" on storage.objects;
create policy "helpers upload dryer photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'dryer-photos' and public.can_act_for((storage.foldername(name))[1]));

-- Turn the pre-request hook on (hosted Supabase; skipped where the role is missing).
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'authenticator') then
    execute 'alter role authenticator set pgrst.db_pre_request = ''public.elacare_pre_request''';
    notify pgrst, 'reload config';
  end if;
exception when others then
  raise notice 'pre-request hook not set: %', sqlerrm;
end $$;
