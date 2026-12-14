-- Marketplace additions: readable lot codes, names shown to the other side,
-- and a storage bucket for lot photos.

create sequence if not exists lot_code_seq start 1001;
alter table lots alter column code set default 'EC-' || nextval('lot_code_seq');

-- Shown to buyers / planters without exposing the other person's phone number
alter table lots add column if not exists planter_name text;
alter table lots add column if not exists place text;
alter table quotes add column if not exists buyer_name text;

-- Quotes on a sold or withdrawn lot are closed automatically
create or replace function close_other_quotes() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'accepted' and old.status <> 'accepted' then
    update quotes set status = 'rejected'
      where lot_id = new.lot_id and id <> new.id and status = 'pending';
    update lots set status = 'sold' where id = new.lot_id;
  end if;
  return new;
end $$;

drop trigger if exists quote_accepted on quotes;
create trigger quote_accepted after update of status on quotes
  for each row execute function close_other_quotes();

-- Lot photos: public read, each user writes only in their own folder
insert into storage.buckets (id, name, public)
values ('lot-photos', 'lot-photos', true)
on conflict (id) do nothing;

create policy "lot photos readable" on storage.objects for select
  using (bucket_id = 'lot-photos');
create policy "upload own lot photos" on storage.objects for insert
  with check (bucket_id = 'lot-photos' and (storage.foldername(name))[1] = auth.uid()::text);
