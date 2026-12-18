-- Weighing photos on a dryer receipt. One load is often weighed in parts,
-- so a receipt keeps several photos. They are saved with the receipt, so the
-- linked planter sees them in "My drying" as soon as the receipt is made.

alter table dryer_receipts add column if not exists photos text[] not null default '{}';

-- Photos: public read by unguessable path; each user uploads only into
-- their own folder (same rule as lot photos).
insert into storage.buckets (id, name, public)
values ('dryer-photos', 'dryer-photos', true)
on conflict (id) do nothing;

drop policy if exists "dryer photos readable" on storage.objects;
create policy "dryer photos readable" on storage.objects for select
  using (bucket_id = 'dryer-photos');
drop policy if exists "upload own dryer photos" on storage.objects;
create policy "upload own dryer photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'dryer-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- The planter's notification also says how many weighing photos came with it.
create or replace function trg_dryer_received() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_planter uuid;
begin
  select planter_id into v_planter from dryer_planters where id = new.planter_ref;
  if v_planter is not null then
    perform notify(v_planter, 'dryer_received', jsonb_build_object(
      'dryer', (select name from dryers where id = new.dryer_id),
      'kg', new.green_kg, 'no', new.receipt_no,
      'photos', coalesce(array_length(new.photos, 1), 0)));
  end if;
  return null;
end $$;
