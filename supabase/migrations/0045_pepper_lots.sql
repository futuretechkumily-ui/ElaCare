-- Black pepper lots. lots.crop (crop_type, default 'cardamom') exists since
-- 0001; the app now lets planters pick pepper, with its own grades and its
-- own "new lot" message.
create index if not exists lots_open_crop on lots (crop) where status = 'open';

create or replace function trg_lot_new_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_lat double precision;
  v_lon double precision;
  v_kind text := case when new.crop::text = 'pepper' then 'lot_new_pepper' else 'lot_new' end;
begin
  if new.status <> 'open' then return null; end if;
  if new.kind = 'b2b' then
    insert into notifications (user_id, kind, data)
      select b.id, v_kind, jsonb_build_object(
        'lot', new.code, 'place', coalesce(new.place, ''),
        'kg', new.quantity_kg, 'grade', coalesce(new.size_grade, ''), 'b2b', true)
      from profiles b
      where b.role::text = 'b2b' and not b.blocked and b.id <> new.planter_id
        and gst_ok(b.id, true);
    return null;
  end if;
  select pp.lat, pp.lon into v_lat, v_lon from planter_point(new.planter_id) pp;
  insert into notifications (user_id, kind, data)
    select b.id, v_kind, jsonb_build_object(
      'lot', new.code, 'place', coalesce(new.place, ''),
      'kg', new.quantity_kg, 'grade', coalesce(new.size_grade, ''))
    from profiles b
    where b.role::text = 'buyer' and not b.blocked and b.id <> new.planter_id
      and (b.lot_alert_km is null or v_lat is null or b.lat is null
           or km_between(v_lat, v_lon, b.lat, b.lon) <= b.lot_alert_km);
  return null;
end $$;

create or replace function notify_category(k text) returns text
language sql immutable as $$
  select case
    when k in ('lot_new', 'lot_new_pepper') then 'lots'
    when k like 'quote%' or k in ('lot_sold_price', 'lot_closing', 'lot_auto_closed') then 'deals'
    when k like 'booking%' or k like 'group%' then 'store'
    when k like 'labour%' then 'labour'
    when k like 'dryer%' then 'dryer'
    when k in ('task_new', 'worker_reply') then 'workers'
    when k in ('advisor_reply', 'case_new') then 'advisor'
    when k in ('announcement', 'post_new') then 'news'
    when k like 'price%' then 'prices'
    when k = 'todo_today' then 'todo'
    when k = 'weather_alert' then 'weather'
    when k like 'staff%' then 'staff'
    else null  -- account, payment, GST, support and complaint messages always come
  end
$$;
