-- The elacare.in website shows the same tutorial videos as the app's Help
-- screen. Video links are not private, so anyone may read them; only an
-- admin can still add, change or remove them.
drop policy if exists "signed-in users read help videos" on help_videos;
drop policy if exists "anyone reads help videos" on help_videos;
create policy "anyone reads help videos" on help_videos for select using (true);
grant select on help_videos to anon, authenticated;
