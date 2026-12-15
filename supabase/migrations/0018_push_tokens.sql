-- Phone push notifications (Firebase Cloud Messaging).
-- The app saves each phone's FCM token here after login and removes it on
-- logout. The send-push Edge Function reads it with the service role.

create table if not exists push_tokens (
  token text primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  platform text not null default 'android' check (platform in ('android', 'ios', 'web')),
  updated_at timestamptz not null default now()
);
create index if not exists push_tokens_user_idx on push_tokens (user_id);

alter table push_tokens enable row level security;

create policy "read own push tokens" on push_tokens
  for select using (user_id = auth.uid());
create policy "delete own push tokens" on push_tokens
  for delete using (user_id = auth.uid());

-- Saves this phone's token for the caller. A phone that changes hands
-- moves its token to the new user.
create or replace function save_push_token(p_token text, p_platform text default 'android')
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if length(coalesce(p_token, '')) < 20 then raise exception 'bad token'; end if;
  insert into push_tokens (token, user_id, platform)
  values (p_token, auth.uid(), p_platform)
  on conflict (token) do update
    set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
end $$;
revoke all on function save_push_token(text, text) from public, anon;
grant execute on function save_push_token(text, text) to authenticated;
