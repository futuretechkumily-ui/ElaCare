-- Tutorial video links for the in-app Help & Tutorials screen. An admin
-- pastes a YouTube (or other) link per guide and language; no new APK needed.
-- guide = a guide id from lib/help/help_guides.dart, or 'walkthrough.<role>'.
create table if not exists help_videos (
  guide text not null,
  lang text not null check (lang in ('ml', 'ta', 'hi', 'en', 'or', 'bn')),
  url text not null check (url ~ '^https://'),
  updated_at timestamptz not null default now(),
  updated_by uuid references profiles(id) on delete set null,
  primary key (guide, lang)
);
alter table help_videos enable row level security;
create policy "signed-in users read help videos" on help_videos
  for select using (auth.uid() is not null);
create policy "admin manages help videos" on help_videos
  for all using (is_admin()) with check (is_admin());
grant select on help_videos to authenticated;
grant insert, update, delete on help_videos to authenticated;
grant all on help_videos to service_role;
