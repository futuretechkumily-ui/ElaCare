-- Online photo / video library (Jinu 2026-12-18). Files live in Cloudflare
-- R2 (public bucket); long videos on YouTube (unlisted). The PC upload
-- script (tool/media-upload) watermarks, resizes and fills this table.
-- topic = folder name: a cardamom problem id without the "cd_" prefix
-- (capsule_rot, thrips, ...), or _general / _tutorials.
create table if not exists media (
  id uuid primary key default gen_random_uuid(),
  key text not null unique,             -- "<topic>/<original file name>"
  topic text not null,
  kind text not null check (kind in ('photo', 'video', 'youtube')),
  part text,                            -- leaf, capsule, stem_base, ...
  stage text check (stage is null or stage in ('early', 'severe')),
  thumb_url text not null check (thumb_url ~ '^https://'),
  medium_url text check (medium_url ~ '^https://'),
  full_url text not null check (full_url ~ '^https://'),
  width int,
  height int,
  seconds numeric,
  captions jsonb not null default '{}'::jsonb,  -- {"ml": "...", "en": "..."}
  source text,                          -- who took it / permission note
  sort int not null default 0,
  active boolean not null default true,
  paid_only boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists media_topic_idx on media (topic, sort, created_at);

alter table media enable row level security;
create policy "signed-in users see active media" on media
  for select using (auth.uid() is not null and (active or is_admin()));
create policy "admin manages media" on media
  for all using (is_admin()) with check (is_admin());
grant select on media to authenticated;
grant insert, update, delete on media to authenticated;
grant all on media to service_role;

create or replace function trg_media_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists media_touch on media;
create trigger media_touch before update on media
  for each row execute function trg_media_touch();
