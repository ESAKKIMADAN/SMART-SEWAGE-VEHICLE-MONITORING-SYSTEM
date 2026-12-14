-- Smart Sewage Vehicle Monitoring System — Core Shared Backend Schema (Supabase / PostgreSQL)
-- RUN ORDER: 1) this file  2) super_admin/supabase/super_admin_policies.sql  3) optional: vehicle/supabase/seed_demo.sql

create extension if not exists "pgcrypto";

-- 1. Panchayats
create table if not exists public.panchayats (
  id text primary key,
  name text not null,
  district text not null,
  code text not null default '',
  status text not null default 'active',
  contact_name text not null default '',
  contact_phone text not null default '',
  contact_email text not null default '',
  created_at timestamptz not null default now()
);

-- 2. Vehicle Owners
create table if not exists public.owners (
  id text primary key,
  panchayat_id text not null references public.panchayats(id),
  name text not null,
  mobile_number text not null default '',
  email text not null default '',
  address text not null default '',
  registration_details text not null default '',
  is_active boolean not null default true
);

-- 3. Vehicles
create table if not exists public.vehicles (
  id text primary key,
  panchayat_id text not null references public.panchayats(id),
  registration_number text not null unique,
  vehicle_type text not null,
  capacity_litres integer not null check (capacity_litres > 0),
  owner_id text not null,
  owner_name text not null,
  owner_phone text not null default '',
  owner_email text not null default '',
  assigned_driver_id text,
  assigned_driver_name text,
  insurance_expiry timestamptz not null,
  fitness_expiry timestamptz not null,
  status text not null default 'available',
  last_known_lat double precision,
  last_known_lng double precision,
  last_location_update timestamptz,
  owner_address text not null default '',
  driver_name text not null default '',
  driver_phone text not null default '',
  parking_location text not null default '',
  login_enabled boolean not null default true,
  password_reset_required boolean not null default false
);
alter table public.vehicles add column if not exists owner_address text not null default '';
alter table public.vehicles add column if not exists driver_name text not null default '';
alter table public.vehicles add column if not exists driver_phone text not null default '';
alter table public.vehicles add column if not exists parking_location text not null default '';
alter table public.vehicles add column if not exists login_enabled boolean not null default true;
alter table public.vehicles add column if not exists password_reset_required boolean not null default false;

-- 4. Drivers
create table if not exists public.drivers (
  id text primary key,
  auth_user_id uuid unique references auth.users(id),
  panchayat_id text not null references public.panchayats(id),
  name text not null,
  mobile_number text not null,
  email text not null unique,
  licence_number text not null,
  licence_expiry timestamptz not null,
  login_pin text,
  assigned_vehicle_id text references public.vehicles(id),
  assigned_vehicle_number text,
  employment_status text not null default 'active'
);

-- 5. Authorized Disposal Locations
create table if not exists public.disposal_locations (
  id text primary key,
  panchayat_id text not null references public.panchayats(id),
  name text not null,
  address text not null,
  latitude double precision not null,
  longitude double precision not null,
  geofence_radius_meters double precision not null default 150,
  contact_person text not null,
  contact_number text not null,
  is_operational boolean not null default true,
  instructions text not null default '',
  login_id text not null default '',
  login_enabled boolean not null default true,
  password_reset_required boolean not null default false
);
alter table public.disposal_locations add column if not exists login_id text not null default '';
alter table public.disposal_locations add column if not exists login_enabled boolean not null default true;
alter table public.disposal_locations add column if not exists password_reset_required boolean not null default false;

-- 6. Trips (7-stage lifecycle)
create table if not exists public.trips (
  id text primary key,
  panchayat_id text not null references public.panchayats(id),
  trip_code text not null unique,
  vehicle_id text not null references public.vehicles(id),
  vehicle_number text not null,
  driver_id text not null references public.drivers(id),
  driver_name text not null,
  collection_location text not null,
  collection_lat double precision,
  collection_lng double precision,
  collection_geofence_meters double precision not null default 150,
  start_lat double precision,
  start_lng double precision,
  disposal_location_id text not null references public.disposal_locations(id),
  disposal_location_name text not null,
  scheduled_at timestamptz not null,
  started_at timestamptz,
  completed_at timestamptz,
  status text not null default 'assigned',
  instructions text not null default '',
  progress_percent integer not null default 0,
  sample_photo_title text,
  disposal_photo_url text,
  photo_timestamp timestamptz,
  photo_lat double precision,
  photo_lng double precision,
  ml_verified boolean not null default false,
  ml_labels text not null default '',
  ml_confidence double precision not null default 0,
  verification_status text not null default 'pending',
  verification_remarks text not null default ''
);

-- 7. Live GPS Telemetry Logs
create table if not exists public.gps_logs (
  id uuid primary key default gen_random_uuid(),
  panchayat_id text not null references public.panchayats(id),
  trip_id text references public.trips(id),
  vehicle_id text not null references public.vehicles(id),
  driver_id text not null references public.drivers(id),
  latitude double precision not null,
  longitude double precision not null,
  speed_mps double precision not null default 0,
  accuracy_meters double precision not null default 0,
  heading double precision not null default 0,
  is_simulated boolean not null default false,
  recorded_at timestamptz not null default now()
);

-- 8. Alerts & Stoppage/Problem Reports
create table if not exists public.alerts (
  id text primary key,
  panchayat_id text not null references public.panchayats(id),
  type text not null,
  severity text not null,
  vehicle_number text not null,
  trip_code text,
  driver_name text not null,
  message text not null,
  latitude double precision,
  longitude double precision,
  created_at timestamptz not null default now(),
  is_resolved boolean not null default false,
  resolution_remarks text not null default '',
  resolved_at timestamptz
);

-- 9. Payments (read-only ledger in Admin / synced from trips)
create table if not exists public.payments (
  id text primary key,
  panchayat_id text not null references public.panchayats(id),
  trip_id text not null references public.trips(id),
  trip_code text not null default '',
  vehicle_number text not null default '',
  disposal_location_id text not null default '',
  disposal_location_name text not null default '',
  amount double precision not null default 0,
  method text not null default 'upi',
  status text not null default 'pending',
  reference_number text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists idx_payments_panchayat on public.payments(panchayat_id, created_at desc);
alter table public.payments enable row level security;

-- Indexes for common queries
create index if not exists idx_owners_panchayat on public.owners(panchayat_id);
create index if not exists idx_vehicles_panchayat on public.vehicles(panchayat_id);
create index if not exists idx_drivers_panchayat on public.drivers(panchayat_id);
create index if not exists idx_trips_driver_id on public.trips(driver_id);
create index if not exists idx_trips_panchayat on public.trips(panchayat_id, scheduled_at desc);
create index if not exists idx_gps_logs_trip_id on public.gps_logs(trip_id, recorded_at desc);
create index if not exists idx_alerts_panchayat on public.alerts(panchayat_id, created_at desc);

-- Secure pre-login helper RPC for Driver APK (resolves Plate + PIN under RLS)
create or replace function public.resolve_driver_login_email(
  p_vehicle_number text,
  p_pin text
)
returns table (driver_id text, email text)
language sql
stable
security definer
set search_path = public
as $$
  select d.id as driver_id, d.email
  from public.vehicles v
  join public.drivers d on d.id = v.assigned_driver_id
  where regexp_replace(upper(v.registration_number), '[^A-Z0-9]', '', 'g')
      = regexp_replace(upper(coalesce(p_vehicle_number, '')), '[^A-Z0-9]', '', 'g')
    and (d.login_pin is null or d.login_pin = '' or d.login_pin = trim(coalesce(p_pin, '')))
    and d.employment_status = 'active'
  limit 1;
$$;

grant execute on function public.resolve_driver_login_email(text, text) to anon, authenticated;

-- Enable Row Level Security
alter table public.panchayats enable row level security;
alter table public.owners enable row level security;
alter table public.vehicles enable row level security;
alter table public.drivers enable row level security;
alter table public.disposal_locations enable row level security;
alter table public.trips enable row level security;
alter table public.gps_logs enable row level security;
alter table public.alerts enable row level security;

-- Driver RLS policies (scoped to authenticated driver row)
drop policy if exists "Drivers can read own profile" on public.drivers;
create policy "Drivers can read own profile"
  on public.drivers for select
  using (auth.uid() = auth_user_id);

drop policy if exists "Drivers can read panchayat vehicles" on public.vehicles;
create policy "Drivers can read panchayat vehicles"
  on public.vehicles for select
  using (
    panchayat_id in (select panchayat_id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can update assigned vehicle location and status" on public.vehicles;
create policy "Drivers can update assigned vehicle location and status"
  on public.vehicles for update
  using (
    assigned_driver_id in (select id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can read panchayat disposal locations" on public.disposal_locations;
create policy "Drivers can read panchayat disposal locations"
  on public.disposal_locations for select
  using (
    panchayat_id in (select panchayat_id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can read own trips" on public.trips;
create policy "Drivers can read own trips"
  on public.trips for select
  using (
    driver_id in (select id from public.drivers where auth_user_id = auth.uid())
    or vehicle_id in (select assigned_vehicle_id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can update own trips" on public.trips;
create policy "Drivers can update own trips"
  on public.trips for update
  using (
    driver_id in (select id from public.drivers where auth_user_id = auth.uid())
    or vehicle_id in (select assigned_vehicle_id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can insert own gps logs" on public.gps_logs;
create policy "Drivers can insert own gps logs"
  on public.gps_logs for insert
  with check (
    driver_id in (select id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can read own gps logs" on public.gps_logs;
create policy "Drivers can read own gps logs"
  on public.gps_logs for select
  using (
    driver_id in (select id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can read and create panchayat alerts" on public.alerts;
create policy "Drivers can read and create panchayat alerts"
  on public.alerts for select
  using (
    panchayat_id in (select panchayat_id from public.drivers where auth_user_id = auth.uid())
  );

drop policy if exists "Drivers can insert alerts" on public.alerts;
create policy "Drivers can insert alerts"
  on public.alerts for insert
  with check (
    panchayat_id in (select panchayat_id from public.drivers where auth_user_id = auth.uid())
  );

-- Storage bucket for disposal verification photos
insert into storage.buckets (id, name, public)
values ('disposal-photos', 'disposal-photos', false)
on conflict (id) do nothing;

drop policy if exists "Authenticated drivers can upload disposal photos" on storage.objects;
create policy "Authenticated drivers can upload disposal photos"
  on storage.objects for insert
  with check (bucket_id = 'disposal-photos' and auth.role() = 'authenticated');

drop policy if exists "Authenticated drivers can read disposal photos" on storage.objects;
create policy "Authenticated drivers can read disposal photos"
  on storage.objects for select
  using (bucket_id = 'disposal-photos' and auth.role() = 'authenticated');
