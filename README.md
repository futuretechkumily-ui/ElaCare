# ElaCare (ഏലകെയർ)

Mobile app for cardamom and black pepper growers in the Idukki high range: weather-linked advisory, crop doctor, agri-input price comparison, cardamom lot trading and a Malayalam ⇄ Hindi worker translator.

Four logins: **Planter**, **Agri store owner**, **Cardamom buyer**, **Employee**. Four languages: Malayalam, Tamil, Hindi, English.

## Stack
- Flutter (Android, iOS, web)
- Supabase: phone OTP auth, PostgreSQL, storage

## Run
```sh
flutter pub get
flutter run                     # demo mode, OTP is 123456, nothing is saved
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
            --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxx
```

## Database
`supabase/migrations/0001_init.sql` creates all tables and row-level security rules. Paste it into the Supabase SQL editor, or run `supabase db push`.

## Status
- [x] Language selection, phone OTP login, role selection, role home shells
- [ ] Planter: crop calendar + weather spray alerts
- [ ] Planter: sell cardamom lots / buyer quotes
- [ ] Chemical search + store price comparison, bookings
- [ ] Crop doctor (visual guide first, photo AI later)
- [ ] Worker translator (Malayalam/Tamil/English ⇄ Hindi)
