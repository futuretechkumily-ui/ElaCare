-- HighRange Agri: initial schema (Supabase / PostgreSQL)
-- Roles: planter, store_owner, buyer, worker

create extension if not exists postgis;

create type user_role as enum ('planter', 'store_owner', 'buyer', 'worker');
create type app_lang as enum ('ml', 'ta', 'hi', 'en');
create type crop_type as enum ('cardamom', 'pepper');

-- One profile per auth user (phone OTP via Supabase Auth)
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role user_role not null,
  full_name text not null,
  phone text unique not null,
  language app_lang not null default 'ml',
  panchayat text,
  location geography(point, 4326),
  verified boolean not null default false,
  created_at timestamptz not null default now()
);

-- Farms and plots (planter)
create table farms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  name text not null,
  panchayat text,
  location geography(point, 4326),
  created_at timestamptz not null default now()
);

create table plots (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references farms(id) on delete cascade,
  name text not null,                 -- e.g. "Block A"
  crop crop_type not null,
  variety text,
  planted_year int,
  acres numeric(6,2)
);

-- Workers belong to a farm; planter assigns tasks
create table farm_workers (
  farm_id uuid references farms(id) on delete cascade,
  worker_id uuid references profiles(id) on delete cascade,
  daily_wage numeric(8,2),
  primary key (farm_id, worker_id)
);

-- Crop calendar: templates (agronomy content) + generated schedule per plot
create table schedule_templates (
  id uuid primary key default gen_random_uuid(),
  crop crop_type not null,
  min_age_years int, max_age_years int,
  month int check (month between 1 and 12),
  kind text not null check (kind in ('fertilizer','spray','other')),
  title jsonb not null,               -- {"ml": "...", "en": "...", "ta": "...", "hi": "..."}
  chemical_id uuid,
  notes jsonb
);

create table scheduled_tasks (
  id uuid primary key default gen_random_uuid(),
  plot_id uuid not null references plots(id) on delete cascade,
  template_id uuid references schedule_templates(id),
  due_date date not null,
  status text not null default 'pending' check (status in ('pending','postponed','done','skipped')),
  postponed_reason text               -- e.g. "rain forecast"
);

-- Instructions to workers (original + translations)
create table worker_messages (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references farms(id) on delete cascade,
  sender_id uuid not null references profiles(id),
  recipient_id uuid references profiles(id),   -- null = whole team
  source_lang app_lang not null,
  text_original text not null,
  translations jsonb not null default '{}',     -- {"hi": "...", "ml": "..."}
  audio_url text,
  due_at timestamptz,
  done_at timestamptz,
  created_at timestamptz not null default now()
);

create table attendance (
  worker_id uuid references profiles(id) on delete cascade,
  farm_id uuid references farms(id) on delete cascade,
  day date not null,
  check_in timestamptz,
  primary key (worker_id, farm_id, day)
);

-- Active chemical master list + products
create table chemicals (
  id uuid primary key default gen_random_uuid(),
  name text unique not null,          -- "Copper Oxychloride 50% WP"
  names_local jsonb,
  category text                       -- fungicide, insecticide, fertilizer...
);

alter table schedule_templates
  add constraint schedule_templates_chemical_fk foreign key (chemical_id) references chemicals(id);

create table diseases (
  id uuid primary key default gen_random_uuid(),
  crop crop_type not null,
  name jsonb not null,                -- {"ml": "അഴുകൽ", "en": "Capsule rot (Azhukal)"}
  symptoms jsonb,
  reference_images text[],
  recommended_chemicals uuid[]
);

create table stores (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  name text not null,
  address text,
  location geography(point, 4326) not null,
  delivers boolean default false,
  featured_until date,
  created_at timestamptz not null default now()
);

create table store_products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references stores(id) on delete cascade,
  chemical_id uuid not null references chemicals(id),
  brand text not null,
  pack_size text not null,            -- "500 g"
  price numeric(10,2) not null,
  stock int not null default 0,
  updated_at timestamptz not null default now()
);
create index on store_products (chemical_id);

create table bookings (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references store_products(id),
  planter_id uuid not null references profiles(id),
  quantity int not null default 1,
  mode text not null check (mode in ('pickup','delivery')),
  status text not null default 'reserved' check (status in ('reserved','closed','cancelled')),
  bill_amount numeric(10,2),
  commission_pct numeric(4,2) default 3.0,
  closed_at timestamptz,
  created_at timestamptz not null default now()
);

-- Cardamom marketplace: lots and buyer quotes
create table lots (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,          -- "HR-1042"
  planter_id uuid not null references profiles(id),
  crop crop_type not null default 'cardamom',
  quantity_kg numeric(10,2) not null,
  size_grade text,                    -- "8 mm bold"
  liter_weight_gpl int,
  moisture_pct numeric(4,1),
  colour text,
  asking_price numeric(10,2),
  photos text[] not null default '{}',
  pickup_location geography(point, 4326),
  status text not null default 'open' check (status in ('open','sold','withdrawn')),
  created_at timestamptz not null default now()
);

create table quotes (
  id uuid primary key default gen_random_uuid(),
  lot_id uuid not null references lots(id) on delete cascade,
  buyer_id uuid not null references profiles(id),
  price_per_kg numeric(10,2) not null,
  quantity_kg numeric(10,2) not null,
  pickup_date date,
  valid_until timestamptz not null,
  status text not null default 'pending' check (status in ('pending','accepted','rejected','countered','expired')),
  counter_price numeric(10,2),
  created_at timestamptz not null default now(),
  unique (lot_id, buyer_id)
);

-- Daily auction prices (for dashboard)
create table auction_prices (
  day date not null,
  crop crop_type not null,
  avg_price numeric(10,2) not null,
  max_price numeric(10,2),
  source text,
  primary key (day, crop)
);

-- Row-level security: everyone sees only what they should
alter table profiles enable row level security;
alter table farms enable row level security;
alter table plots enable row level security;
alter table lots enable row level security;
alter table quotes enable row level security;
alter table bookings enable row level security;
alter table store_products enable row level security;

create policy "own profile" on profiles for all using (id = auth.uid());
create policy "own farms" on farms for all using (owner_id = auth.uid());
create policy "own plots" on plots for all using (
  farm_id in (select id from farms where owner_id = auth.uid()));
create policy "planter manages own lots" on lots for all using (planter_id = auth.uid());
create policy "buyers see open lots" on lots for select using (
  status = 'open' and exists (select 1 from profiles p where p.id = auth.uid() and p.role = 'buyer'));
create policy "buyer manages own quotes" on quotes for all using (buyer_id = auth.uid());
create policy "planter sees quotes on own lots" on quotes for select using (
  lot_id in (select id from lots where planter_id = auth.uid()));
create policy "anyone reads products" on store_products for select using (true);
create policy "store owner edits products" on store_products for all using (
  store_id in (select id from stores where owner_id = auth.uid()));
create policy "planter own bookings" on bookings for all using (planter_id = auth.uid());
create policy "store sees its bookings" on bookings for select using (
  product_id in (select sp.id from store_products sp join stores s on s.id = sp.store_id where s.owner_id = auth.uid()));
create policy "store closes its bookings" on bookings for update using (
  product_id in (select sp.id from store_products sp join stores s on s.id = sp.store_id where s.owner_id = auth.uid()));
create policy "planter answers quotes on own lots" on quotes for update using (
  lot_id in (select id from lots where planter_id = auth.uid()));
