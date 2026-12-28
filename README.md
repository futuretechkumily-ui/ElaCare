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

## Agronomy content
`lib/advisory/crop_calendar.dart` holds a **draft** calendar based on general Spices Board / ICRI / KAU practice. It has no doses on purpose. An agronomist must review timings and products before launch. Spray thresholds are in `lib/advisory/weather.dart`.

## Database
Run the files in `supabase/migrations/` in order (paste into the Supabase SQL editor, or `supabase db push`). They create the tables, row-level security rules and the `lot-photos` storage bucket.

In demo mode the market starts with two sample lots, and each new lot gets three sample buyer quotes so the whole flow can be shown without a backend.

## Status
- [x] Language selection, phone OTP login, role selection, role home shells
- [x] Planter: post cardamom lots (photos, quantity, size, liter weight, moisture, colour, asking price), see buyer quotes, accept one
- [x] Buyer: browse open lots, quote a price, track own quotes
- [x] Planter: farm profile, 12-month fertilizer/spray calendar (cardamom, pepper), live weather (Open-Meteo) with spray-now / postpone advice and fungal-risk alert
- [x] Planter: search by active chemical (names and aliases), compare nearby stores by price or distance, book for pickup/delivery; calendar tasks link straight to the search
- [x] Agri store owner: store profile, product catalog by active chemical, bookings, mark sale closed with bill amount, 3% platform fee summary
- [x] Crop doctor: symptom checker (crop, plant part, symptoms), disease guide for cardamom (24, from the Plant Protection Code) and pepper problems with links to medicine prices, and ask-an-advisor with photos (advisors answer in the app, see below). Disease content is a awaiting expert review
- [x] AI photo check: 1–3 photos go to the `diagnose` Supabase Edge Function (Claude vision, `claude-opus-5-5`), which picks likely problems only from the app's own disease guide and answers in the farmer's language. Setup: `supabase secrets set ANTHROPIC_API_KEY=...` then `supabase functions deploy diagnose`. When the AI is not sure, it asks for up to 3 specific extra photos (leaf underside, tiller base, split tiller, roots, cut capsule, whole clump, and so on) chosen to tell the likely problems apart, then checks again with all photos (`lib/doctor/photo_views.dart`). Redeploy `diagnose` after updating. Demo mode shows a clearly labelled sample result that also asks for extra photos
- [x] Worker translator: planter picks an instruction + block + deadline, workers read and hear it in Hindi (or their language), check in, mark done and reply (phrase-book based, no internet translation needed; migration 0005)
- [x] In-app notifications: bell with unread badge on every home (new quote, quote accepted, new booking, purchase closed, worker task and reply, advisor answer). Database triggers create them (migration 0006); text is shown in the reader's language. Phone push notifications: see "Push notifications" below
- [x] Offline mode: weather, auction prices and the worker task list are saved on the phone and shown with a "no internet" strip when there is no signal. Workers can check in, mark tasks done and reply offline; these are queued and sent when signal returns. The disease guide, crop calendar and phrase book are built into the app and always work offline
- [x] Expense diary: planter records expenses (fertilizer, pesticide, labour, irrigation, transport, drying) and income (cardamom, pepper sales) and sees month totals, balance and where the money went (migration 0007)
- [x] Soil test reader: planter types pH, organic carbon, P and K from the soil test card; the app rates each (low/medium/high, crop-specific pH range) and gives plain advice in their language, with a link to lime/dolomite prices when soil is too acidic. Ratings and advice are awaiting agronomist review (migration 0008)
- [x] Pest, disease & nutrient guide (Farm Manager): opened from the crop doctor ("Know the problem? Pick it"), asks past treatments first (what was applied, last spray, drums per round), then shows remedy options from an agri expert's notes with store price links. Doses are per litre / per 100 L only, never per acre. Many blanks pending the expert's audio transcripts. Awaiting expert review (migration 0010)
- [x] Lime calculator: farm setup asks the number of plants (else 400 an acre); soil test result shows grams per plant and total kg (expert rule: pH 5 → 150 g a plant). Lime reminder moved to May 1 ("before May 15") (migration 0011)
- [x] Daily work sheet: attendance, days and wages per worker each week, picking total + dry kg + average per worker, spraying with medicines bought in the app filled in, reminder 20 days from the spray date, soil-work reminder; private to the owner (migration 0012)
- [x] Crop calendar by month and by weather: weather-based Fusarium rounds (pre-monsoon, sun after heavy rain, cold mist, rain after heat) and lime timing, from 7 past + 7 coming days of Open-Meteo. Alerts also show on the planter home. Thresholds await expert review
- [x] Advisor and admin (migration 0013): two extra logins that nobody can pick at sign-up. The admin adds a phone as advisor/admin; the role applies when that phone logs in. Advisor: inbox of planters' questions with photos, reply (planter is notified), pest guide. Admin control panel on the phone: numbers, users (search, filter, block/unblock), advisors & admins, store approval (planters only see approved stores), auction price entry/correction, announcements to everyone or chosen roles, and the advisor inbox. Demo: 9000000001 = advisor, 9000000002 = admin
- [x] Spices Board Plant Protection Code for Small Cardamom (2020) as the base for the disease guide until the advisor corrects it: 24 cardamom problems (`lib/doctor/cardamom_diseases.dart`, generated) with expert library photos, peak months ("watch this month" list), dose per litre and per 200 L drum, waiting days before picking, and approved / not-on-label / banned-in-Kerala badges (`lib/doctor/plant_protection_code.dart`). A "Plant Protection Code" page lists products, the Code's rules and the expert's general advice. The daily sheet shows "do not pick yet, safe from <date>" after a spray (migration 0014 adds the Code's chemicals)
- [x] Call / WhatsApp buttons (migration 0015, url_launcher). Numbers are shown only where there is a relationship (Jinu's choice): advisors' phones to signed-in users (crop doctor, Ask tab), the shop's business phone on approved stores (search results and bookings; owner enters it in store setup), and planter <-> buyer only after the planter accepts that buyer's quote (`deal_contact` RPC)
- [x] Account screen (person icon on every home): name, phone, role, support email, privacy policy, log out, and **delete account** with a confirm tick. Deletion runs the `delete-account` Edge Function (`supabase functions deploy delete-account`): removes the user's photos, then the auth user; migration 0016 makes the database delete all personal rows (store bookings keep only the amount). The only admin cannot delete themselves. Public page for Play's deletion link: `docs/delete-account.html` (enable GitHub Pages from `docs/`)
- [x] **Cardamom history, phase 1** (migration 0048, `lib/history/`, no AI): photos of one plant or plot by date (steps before planting, then day 10, 15, 45 and monthly; plants already there every 15 days), sprays, fertiliser, diseases and results on one timeline, then/now compare, 6 AM photo reminder, links from the daily sheet and the AI photo check. Photos are in the private bucket `history-photos`; entries made without signal wait on the phone. A planter can share one history or a whole farm with one advisor and stop at any time; an advisor can ask for it from a question and write advice into it (migration 0049). With "My advisor" (migration 0050, `lib/history/my_advisor.dart`) a planter keeps one permanent advisor, who sees the chosen farms' histories and soil tests until the planter stops, and sends suggestions the planter marks done, declines or asks about. Before release: `supabase db push`, then deploy `send-push` and `delete-account`.
- [x] **Guide editing without a new APK** (migration 0017): advisors (pill-bottle icon on the advisor home) and admins ("Edit medicines & doses" tile) can correct any disease's signs, what-to-do text, medicines, peak months and "checked by advisor" tick, and any Code product's per-litre dose, waiting days before picking and approval. Saved in `guide_overrides` (staff write, everyone reads, every change kept in `guide_override_history`); phones load it at start-up and keep a copy for offline use. Text written in one language shows in the others until translated (English is used if given). Planters see "Checked by an advisor: date".
- [x] App icon: green cardamom pod drawn in code (`ElaLogo`). Android adaptive + round + legacy icons, iOS, web, and the 512×512 Play Store icon in `store/play-icon-512.png`. To change it: edit `paintPod` in `lib/screens/common/brand.dart`, then `flutter test tool/icon/render_icon_test.dart && python3 tool/icon/make_icons.py`.
- [x] Draft privacy policy (`docs/privacy.html`) and terms with the pesticide-advice disclaimer (`docs/terms.html`), linked from the account screen. Fill the address and court-city placeholders, have them reviewed, then turn on GitHub Pages (Settings → Pages → branch `main`, folder `/docs`) so the links work.
- [x] Free trial and yearly plans with UPI payment and admin payment check (migration 0019; see "Free trial and yearly plans" below)
- [x] "Powered by FPGCI Pvt Ltd" and support email fpgcipvtltd@gmail.com on the login and home screens
- [x] Auction prices: cardamom and pepper daily average, highest price, lots sold, day-on-day change and 30-day trend, on the planter home and buyer home. Demo shows clearly labelled sample prices; with Supabase it reads `auction_prices`, filled automatically every evening by the `import-auction` function (see below)

## Admin and advisors

Make the first admin once, in the Supabase SQL editor, before that person logs in
(10-digit number, no +91):

```sql
insert into staff_invites (phone, role, full_name) values ('9XXXXXXXXX', 'admin', 'Your name');
-- or, if the account already exists:
update profiles set role = 'admin' where right(phone, 10) = '9XXXXXXXXX';
```

After that, the admin adds advisors and other admins from the app (Control panel →
Advisors & admins). Blocking a user sets `profiles.blocked`, bans the Supabase Auth
user and ends their sessions (an already-open app stops working within about an
hour, when its token expires); their data is kept and unblocking restores access.
Content the admin changes (users, prices, announcements, approvals) reaches every
phone at once; only new screens or features need a new app version.

## Website (elacare.in)
GitHub Pages serves `docs/`. Edit the two-language pages in `docs/*.html`, then run
`node tool/site/build.mjs`: it writes the Malayalam copies (`docs/ml/`), the cardamom price
pages, `sitemap.xml` and `robots.txt`. Never edit the generated pages by hand.
The `Website prices` workflow (`site-prices.yml`) reads the Spices Board auctions into
`tool/site/prices.json` three times a day, rebuilds and publishes. Phone, WhatsApp, social
links and the Google Analytics id go in `CONFIG` at the top of `docs/assets/site.js`.

## Automatic auction prices

The `import-auction` Edge Function reads the Spices Board website once a day and saves
cardamom e-auction results (all auctions of the day combined, average weighted by quantity
sold) and the Kochi ungarbled black pepper price into `auction_prices`.

1. `supabase secrets set IMPORT_SECRET=<long random string>`
2. `supabase functions deploy import-auction --no-verify-jwt`
3. In the SQL editor, enable the `pg_cron` and `pg_net` extensions, store the same secret
   in Vault (`select vault.create_secret('<same string>', 'import_secret');`) and schedule it
   for 7 PM IST:

```sql
select cron.schedule('import-auction-prices', '30 13 * * *', $$
  select net.http_post(
    url := 'https://<project-ref>.supabase.co/functions/v1/import-auction',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-import-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'import_secret')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
$$);
```

The parser is tested against the page's column layout
(`node --experimental-strip-types supabase/functions/import-auction/parse_test.ts`).
If the Spices Board changes the page, the function reports "no rows found" instead of
saving wrong numbers.

## Free trial and yearly plans

Migration `0019_plans.sql`, code in `lib/billing/` and `lib/screens/plan/`.

| Role | Free trial | Yearly price |
| --- | --- | --- |
| Planter | 60 days | ₹399 |
| Agri store owner | 30 days | ₹1,999 |
| Cardamom buyer | 30 days | ₹2,999 |
| Employee, advisor, admin | always free | — |

- The trial starts at the user's first login and is kept on the server by
  account, so reinstalling the app does not restart it.
- A thin strip on the home screen shows the days left. When the trial ends
  the home screen becomes the plan screen; auction prices stay free.
- Payment is by UPI. The user pays the company UPI ID, then types the
  12-digit UPI reference number (UTR). The user keeps full use while the
  admin checks it. Admin home → **Payment check**: match the reference in
  the bank statement, then Approve (adds one year after the trial or the
  current paid year) or Reject (the user is told to send the right number).
- Payments go to the UPI ID in `lib/billing/billing.dart` (default
  `bhqr.3419482A@sib`). Change it there, or at build time with
  `--dart-define=UPI_ID=name@bank` (and optionally `UPI_NAME`). An empty
  UPI ID makes the plan screen say it is coming soon.
- Demo: phone 9000000099 is a planter whose trial is already over.
- Direct-install APKs pay by UPI as above. Play Store builds pay by Google
  Play Billing instead (next section); the UPI form is hidden there.

## Photo / video library (Cloudflare R2)

Migration 0034 adds the `media` table. Files live in a public Cloudflare R2
bucket (`elacare-media`); long videos on YouTube (unlisted). The app shows
thumbnails (Crop Doctor problem pages by topic, Help screen `_tutorials`)
and loads the medium photo on tap and the full file on zoom or "HD"
(cached on the phone). Every file carries the "Ela-Care" watermark, added
by the PC script in `tool/media-upload` (see its README). Admin >
"Photo / video library" edits captions, hides items or marks them paid-only.

## Cardamom dryer

Role `dryer` (migrations 0032 and 0033): yearly plan Rs 1,000 with a 60-day
trial (Play product `elacare_dryer_yearly`). The owner sets up the unit
(map point, capacity, labour rate per green kg, ratios, services) and an
admin approves it under "Dryer approvals" before planters see it.

- Receiving: labour = full green kg x the rate on that day (old receipts keep
  their rate). Batches by ratio (5:1, 6:1 or custom), dry kg, machine hours.
- Expenses are the unit's own cost by default; "Close the day" splits them
  per planter for reports. The "bill expense shares to planters" switch in
  Settings adds them to the ledger instead (off by default).
- Closed days are locked; only the owner can reopen. Every change goes to
  `dryer_audit`.
- Staff: the owner adds a phone with a role (manager, data entry,
  accountant); that person signs in as "Cardamom dryer".
- 15 reports, each shareable on WhatsApp or as a CSV file (opens in Excel).
- Planters: "Cardamom dryers" (nearby units, today's free space, slot
  request) and "My drying" (own receipts, batches, deliveries, balance,
  matched by login or phone number).

## Google Play Billing

Play Store builds must sell the plans through Google Play Billing (Play
payments policy). Build the Play bundle with `--dart-define=PLAY_BILLING=true`;
without it the app keeps the UPI flow (for direct APK installs).

Code: `lib/billing/play_store.dart` (in_app_purchase plugin), migration
`0021_play_billing.sql`, Edge Function `verify-play-purchase`.

1. Play Console → the app → **Monetize → Products → Subscriptions** → create
   five subscriptions, each with one **auto-renewing, yearly** base plan
   and **no free-trial offer** (the app gives the trial itself):

   | Product ID | Role | Price |
   | --- | --- | --- |
   | `elacare_planter_yearly` | Planter | ₹399 |
   | `elacare_store_yearly` | Agri store owner | ₹1,999 |
   | `elacare_buyer_yearly` | Cardamom buyer | ₹2,999 |
   | `elacare_dryer_yearly` | Cardamom dryer | ₹1,000 |
   | `elacare_b2b_yearly` | B2B buyer | ₹2,999 |

   Subscriptions can only be created after an app bundle that includes
   billing has been uploaded (internal testing is enough).
2. Google Cloud → the project linked to Play Console → enable **Google Play
   Android Developer API** → create a service account → Keys → JSON.
   Play Console → **Users and permissions** → invite the service account
   email → app permissions: *View financial data* and *Manage orders and
   subscriptions*.
3. `supabase secrets set PLAY_SERVICE_ACCOUNT="$(cat play-service-account.json)"`
   then `supabase functions deploy verify-play-purchase`.
4. Play Console → **Setup → License testing**: add tester Gmail accounts to
   buy with test cards (no real charge).

How it works: the app opens Google's payment sheet with the user's account
id attached; the function asks Google for the purchase (`subscriptionsv2`),
checks product, owner and state, records the token (one account per token)
and sets `paid_until` to Google's expiry. When a paid year is over the app
asks the function to re-check, so renewals and cancellations follow Google.
A user who buys during the free trial starts the paid year at once.

## Labour marketplace

Planters post jobs (kind of work, workers, dates, daily wage, food / stay /
transport, place). Worker group leaders (Employee login → "Worker group:
find work") add their group: home state, size, skills, expected wage, free
dates, how far they travel, and a team list (adults only, Aadhaar last 4
digits at most). The app lists matching groups for a job and matching jobs
for a group; either side sends an offer, the other accepts, declines or
counters once. An accepted offer is a booking: only then do both sides see
each other's phone number. The booking has a work slip, daily attendance
(planter), "wage paid" (planter) and "wage received" (leader), ratings and
a complaint button. ElaCare never handles the wage money.

- Migration `0023_labour.sql` (also adds Odia and Bengali to `app_lang`).
- Minimum wages per kind of work are in the admin's **Labour portal** tile.
  They start at the Kerala agriculture minimum (₹490 hard / ₹410 light work);
  confirm the plantation-sector rate with the district labour office.
- Jobs below the minimum wage are refused. A planter may have 1 open job on
  the trial and 3 with a paid plan. Workers never pay.
- Admin verifies groups (call the leader, check the team list) and reads
  complaints in the same tile.
- Odia and Bengali: the labour screens, login and worker phrase book are
  translated; other screens fall back to Hindi. Have a native speaker
  check these texts before the pilot.

## Login SMS (MSG91)

Login codes go out through MSG91 using Supabase's *Send SMS hook* (`supabase/functions/sms-hook`).
India needs TRAI DLT registration first:

1. Register FPGCI as a Principal Entity on a DLT portal, then register a header (sender ID, e.g. `ELACRE`) and an OTP content template such as
   `Your Ela-Care login code is {#var#}. Do not share it with anyone. - FPGCI`.
2. In MSG91 add the DLT entity ID and header, create the SMS template with the same text (variable `##otp##`) and its DLT template ID. Note the MSG91 template ID and the Auth key.
3. Supabase → Edge Functions → Secrets: `MSG91_AUTH_KEY`, `MSG91_TEMPLATE_ID` (and `MSG91_OTP_VAR` if the variable is not `otp`).
4. `supabase functions deploy sms-hook --no-verify-jwt`
5. Authentication → Hooks → Add hook → *Send SMS hook*, type HTTPS, URL `https://<project-ref>.supabase.co/functions/v1/sms-hook`, Generate secret; save it as secret `SEND_SMS_HOOK_SECRET` (without `v1,whsec_`).

### Login code on WhatsApp (Meta Cloud API)

The same hook can send the code on WhatsApp instead of (or before) SMS. No DLT is needed for WhatsApp.

1. business.facebook.com: Business portfolio for FPGCI. developers.facebook.com → My Apps → Create app → type *Business* → add the *WhatsApp* product.
2. WhatsApp → API Setup → *Add phone number*: a number that is **not** active on WhatsApp / WhatsApp Business app (or delete that account first). Verify it by SMS/call. Note the *Phone number ID*.
3. WhatsApp Manager → Message templates → Create → category **Authentication**, name `elacare_otp`, language English, *Copy code* button. Authentication templates are usually approved within minutes.
4. WhatsApp Manager → Payment settings: add a card (India authentication messages are charged per message).
5. Business settings → Users → System users → Add (Admin) → Assign the app and the WhatsApp account (full control) → *Generate token* with `whatsapp_business_messaging` and `whatsapp_business_management`, expiry **Never**.
6. Supabase → Edge Functions → Secrets: `WHATSAPP_TOKEN`, `WHATSAPP_PHONE_ID`, `OTP_CHANNELS=whatsapp` (or `whatsapp,sms` once MSG91 is live, so SMS is the fallback). Optional: `WHATSAPP_TEMPLATE`, `WHATSAPP_LANG` (`en`), `WHATSAPP_API_VERSION`.
7. Steps 4–5 of the SMS list above (deploy `sms-hook`, add the Send SMS hook).

Unverified businesses can message a limited number of people a day; finish Meta business verification before a large rollout.

Test phone numbers in the Phone provider settings keep working without SMS.
Logic tests: `node --experimental-strip-types supabase/functions/sms-hook/msg91_test.ts` and `.../whatsapp_test.ts`.

## Push notifications

Every in-app notification is also sent to the person's phone once Firebase is set up. Without it the app works as before (bell only).

1. Create a Firebase project at console.firebase.google.com and add an **Android app** with package name `app.elacare.mobile`.
2. From *Project settings → General → Your apps*, copy the API key, App ID, Sender ID and Project ID, and build with
   `--dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=... --dart-define=FIREBASE_SENDER_ID=... --dart-define=FIREBASE_PROJECT_ID=...`
   (no `google-services.json` is needed).
3. *Project settings → Service accounts → Generate new private key*. Keep the file private; never commit it.
4. Run migration `0018_push_tokens.sql`, then
   `supabase secrets set FCM_SERVICE_ACCOUNT="$(cat service-account.json)" PUSH_SECRET=<long random text>` and
   `supabase functions deploy send-push --no-verify-jwt`.
5. Supabase dashboard → *Database → Webhooks → Create*: table `notifications`, event *Insert*, type *Supabase Edge Function* `send-push`, HTTP header `x-push-secret` = the same PUSH_SECRET.

The app asks for notification permission after login, saves the phone's token (`save_push_token`), and removes it on logout. Push texts come from `supabase/functions/send-push/templates.json`, exported from the app's strings; after changing a `n.*` string run `UPDATE_PUSH_TEMPLATES=1 flutter test test/push_test.dart`.

## Release signing key

Make the key once, on your own computer, and keep two backups (Play needs the same key for every update unless you use Play App Signing, which is recommended):

```
keytool -genkey -v -keystore ~/elacare-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android/key.properties` (never commit it):

```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/home/you/elacare-upload.jks
```

Then `flutter build appbundle --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=... [Firebase defines]` gives `build/app/outputs/bundle/release/app-release.aab` for the Play Console.
