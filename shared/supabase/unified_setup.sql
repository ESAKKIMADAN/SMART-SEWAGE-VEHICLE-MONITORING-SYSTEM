-- ============================================================================
-- SMART SEWAGE VEHICLE MONITORING SYSTEM (SSVMS) — UNIFIED SUPABASE SETUP
-- Project: https://qrxvodoyjrlugkbahroe.supabase.co
-- Connects: Vehicle (Driver APK) + Panchayat Admin (Web) + Super Admin (Web)
-- Run this entire file ONCE in Supabase -> SQL Editor. Safe to re-run.
-- ============================================================================
-- Smart Sewage Vehicle Monitoring System â€” Core Shared Backend Schema (Supabase / PostgreSQL)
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


-- Admin & Super Admin RLS, Profile Roles, and Realtime Publications.
-- RUN ORDER: 1) vehicle/supabase/schema.sql  2) this file  3) optional: vehicle/supabase/seed_demo.sql
-- Safe to re-run.

-- 1. Extra Panchayat columns used by Panchayat Admin & Super Admin portals.
alter table public.panchayats add column if not exists code text not null default '';
alter table public.panchayats add column if not exists status text not null default 'active';
alter table public.panchayats add column if not exists contact_name text not null default '';
alter table public.panchayats add column if not exists contact_phone text not null default '';
alter table public.panchayats add column if not exists contact_email text not null default '';
alter table public.panchayats add column if not exists admin_login_id text not null default '';

-- 2. Website users table: ONE Super Admin + Super Admin-provisioned Panchayat Admins.
create table if not exists public.app_profiles (
  auth_user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('super_admin', 'panchayat_admin')),
  panchayat_id text references public.panchayats(id),
  login_id text not null default '',
  email text not null default '',
  full_name text not null default '',
  created_at timestamptz not null default now()
);
alter table public.app_profiles add column if not exists login_id text not null default '';
alter table public.app_profiles add column if not exists email text not null default '';
create unique index if not exists idx_app_profiles_login_id_lower
  on public.app_profiles (lower(login_id))
  where login_id <> '';
-- Enforce a single Super Admin across the entire database.
create unique index if not exists idx_single_super_admin
  on public.app_profiles ((true))
  where role = 'super_admin';
alter table public.app_profiles enable row level security;

-- 3. Role helpers (security definer avoids RLS recursion).
create or replace function public.is_super_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.app_profiles
    where auth_user_id = auth.uid() and role = 'super_admin'
  );
$$;

create or replace function public.admin_panchayat_id()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select panchayat_id
  from public.app_profiles
  where auth_user_id = auth.uid() and role = 'panchayat_admin'
  limit 1;
$$;

drop policy if exists "Users read own profile" on public.app_profiles;
create policy "Users read own profile"
  on public.app_profiles for select
  using (auth_user_id = auth.uid() or public.is_super_admin());

-- 4. Super Admin can read all tables across all Panchayats.
do $$
declare t text;
begin
  foreach t in array array['panchayats','owners','vehicles','drivers','disposal_locations','trips','payments','gps_logs','alerts']
  loop
    execute format('drop policy if exists "Super admin read %1$s" on public.%1$I', t);
    execute format('create policy "Super admin read %1$s" on public.%1$I for select using (public.is_super_admin())', t);
  end loop;
end $$;

-- 5. Super Admin can manage Panchayat accounts and resolve alerts.
drop policy if exists "Super admin insert panchayats" on public.panchayats;
create policy "Super admin insert panchayats"
  on public.panchayats for insert with check (public.is_super_admin());

drop policy if exists "Super admin update panchayats" on public.panchayats;
create policy "Super admin update panchayats"
  on public.panchayats for update using (public.is_super_admin()) with check (public.is_super_admin());

drop policy if exists "Super admin update alerts" on public.alerts;
create policy "Super admin update alerts"
  on public.alerts for update using (public.is_super_admin()) with check (public.is_super_admin());

-- 6. Panchayat Admin full read/write within their own panchayat_id.
drop policy if exists "Panchayat admin read own panchayat" on public.panchayats;
create policy "Panchayat admin read own panchayat"
  on public.panchayats for select using (id = public.admin_panchayat_id());

drop policy if exists "Panchayat admin update own panchayat" on public.panchayats;
create policy "Panchayat admin update own panchayat"
  on public.panchayats for update using (id = public.admin_panchayat_id()) with check (id = public.admin_panchayat_id());

do $$
declare t text;
begin
  foreach t in array array['owners','vehicles','drivers','disposal_locations','trips','alerts']
  loop
    execute format('drop policy if exists "Panchayat admin read %1$s" on public.%1$I', t);
    execute format('create policy "Panchayat admin read %1$s" on public.%1$I for select using (panchayat_id = public.admin_panchayat_id())', t);

    execute format('drop policy if exists "Panchayat admin insert %1$s" on public.%1$I', t);
    execute format('create policy "Panchayat admin insert %1$s" on public.%1$I for insert with check (panchayat_id = public.admin_panchayat_id())', t);

    execute format('drop policy if exists "Panchayat admin update %1$s" on public.%1$I', t);
    execute format('create policy "Panchayat admin update %1$s" on public.%1$I for update using (panchayat_id = public.admin_panchayat_id()) with check (panchayat_id = public.admin_panchayat_id())', t);

    execute format('drop policy if exists "Panchayat admin delete %1$s" on public.%1$I', t);
    execute format('create policy "Panchayat admin delete %1$s" on public.%1$I for delete using (panchayat_id = public.admin_panchayat_id())', t);
  end loop;
end $$;

drop policy if exists "Panchayat admin read payments" on public.payments;
create policy "Panchayat admin read payments"
  on public.payments for select using (panchayat_id = public.admin_panchayat_id());

drop policy if exists "Panchayat admin read gps_logs" on public.gps_logs;
create policy "Panchayat admin read gps_logs"
  on public.gps_logs for select using (panchayat_id = public.admin_panchayat_id());

-- 7. Admins & Super Admins can view disposal photos in private storage.
drop policy if exists "Super admin read disposal photos" on storage.objects;
create policy "Super admin read disposal photos"
  on storage.objects for select
  using (
    bucket_id = 'disposal-photos'
    and (public.is_super_admin() or public.admin_panchayat_id() is not null)
  );

-- 8. Realtime for live GPS, vehicles, trips, and alerts across all portals.
do $$
declare t text;
begin
  foreach t in array array['panchayats','app_profiles','owners','vehicles','drivers','disposal_locations','trips','payments','alerts','gps_logs']
  loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- 9. Login-ID resolver (pre-auth) and Super Admin provisioning for Panchayat Admins.
create or replace function public.resolve_gate_login_email(p_identifier text)
returns table (email text, role text)
language sql
stable
security definer
set search_path = public
as $$
  select p.email, p.role
  from public.app_profiles p
  where lower(trim(p.login_id)) = lower(trim(p_identifier))
     or lower(trim(p.email)) = lower(trim(p_identifier))
  limit 1;
$$;

grant execute on function public.resolve_gate_login_email(text) to anon, authenticated;

create or replace function public.provision_panchayat_admin(
  p_panchayat_id text,
  p_login_id text,
  p_email text,
  p_password text,
  p_full_name text default ''
)
returns uuid
language plpgsql
security definer
set search_path = public, auth, extensions
as $$
declare
  v_uid uuid;
  v_email text := lower(trim(p_email));
  v_login text := upper(trim(p_login_id));
begin
  if not public.is_super_admin() then
    raise exception 'Only the Super Admin can create or update Panchayat Admin accounts.';
  end if;

  if v_login = '' or v_email = '' then
    raise exception 'Both Admin Login ID and Email are required.';
  end if;

  select u.id into v_uid from auth.users u where lower(u.email) = v_email limit 1;

  if v_uid is null then
    if coalesce(trim(p_password), '') = '' or char_length(p_password) < 6 then
      raise exception 'Password of at least 6 characters is required for a new Panchayat Admin.';
    end if;

    v_uid := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    ) values (
      '00000000-0000-0000-0000-000000000000',
      v_uid,
      'authenticated',
      'authenticated',
      v_email,
      extensions.crypt(p_password, extensions.gen_salt('bf')),
      now(),
      '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('role', 'panchayat_admin', 'panchayat_id', p_panchayat_id, 'login_id', v_login),
      now(),
      now()
    );

    insert into auth.identities (
      id, user_id, identity_data, provider, provider_id, created_at, updated_at
    ) values (
      gen_random_uuid(),
      v_uid,
      jsonb_build_object('sub', v_uid::text, 'email', v_email),
      'email',
      v_uid::text,
      now(),
      now()
    );
  elsif coalesce(trim(p_password), '') <> '' then
    update auth.users
      set encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')),
          updated_at = now()
    where id = v_uid;
  end if;

  insert into public.app_profiles (auth_user_id, role, panchayat_id, login_id, email, full_name)
  values (v_uid, 'panchayat_admin', p_panchayat_id, v_login, v_email, trim(p_full_name))
  on conflict (auth_user_id) do update
    set role = 'panchayat_admin',
        panchayat_id = excluded.panchayat_id,
        login_id = excluded.login_id,
        email = excluded.email,
        full_name = excluded.full_name;

  update public.panchayats
    set admin_login_id = v_login,
        contact_email = v_email,
        contact_name = case when trim(p_full_name) <> '' then trim(p_full_name) else contact_name end
  where id = p_panchayat_id;

  return v_uid;
end;
$$;

grant execute on function public.provision_panchayat_admin(text, text, text, text, text) to authenticated;

-- Provision/sync a Driver login in auth.users and link drivers.auth_user_id so Driver APK RLS works.
create or replace function public.provision_driver_account(
  p_driver_id text,
  p_panchayat_id text,
  p_email text,
  p_pin text,
  p_full_name text default ''
)
returns uuid
language plpgsql
security definer
set search_path = public, auth, extensions
as $$
declare
  v_uid uuid;
  v_email text := lower(trim(p_email));
  v_pin text := trim(coalesce(p_pin, ''));
begin
  if not (public.is_super_admin() or public.admin_panchayat_id() = p_panchayat_id) then
    raise exception 'Only Super Admin or the Panchayat Admin can provision driver accounts.';
  end if;

  if v_email = '' then
    raise exception 'Driver email is required.';
  end if;

  select u.id into v_uid from auth.users u where lower(u.email) = v_email limit 1;

  if v_uid is null then
    if char_length(v_pin) < 4 then
      raise exception 'Driver login PIN must be at least 4 characters.';
    end if;

    v_uid := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    ) values (
      '00000000-0000-0000-0000-000000000000',
      v_uid,
      'authenticated',
      'authenticated',
      v_email,
      extensions.crypt(v_pin, extensions.gen_salt('bf')),
      now(),
      '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('role', 'driver', 'panchayat_id', p_panchayat_id, 'driver_id', p_driver_id, 'full_name', trim(p_full_name)),
      now(),
      now()
    );

    insert into auth.identities (
      id, user_id, identity_data, provider, provider_id, created_at, updated_at
    ) values (
      gen_random_uuid(),
      v_uid,
      jsonb_build_object('sub', v_uid::text, 'email', v_email),
      'email',
      v_uid::text,
      now(),
      now()
    );
  elsif v_pin <> '' then
    update auth.users
      set encrypted_password = extensions.crypt(v_pin, extensions.gen_salt('bf')),
          updated_at = now()
    where id = v_uid;
  end if;

  update public.drivers
    set auth_user_id = v_uid,
        login_pin = case when v_pin <> '' then v_pin else login_pin end
  where id = p_driver_id;

  return v_uid;
end;
$$;

grant execute on function public.provision_driver_account(text, text, text, text, text) to authenticated;

-- 10. Create ONLY ONE Super Admin in Supabase > Authentication > Users, then run once:
-- insert into public.app_profiles (auth_user_id, role, login_id, email, full_name)
-- values ('<SUPER-ADMIN-AUTH-UUID>', 'super_admin', 'SUPER-ADMIN', 'superadmin@ssvms.gov.in', 'District Collector Office');
-- Afterwards, Panchayat Admin logins can be created directly inside the Super Admin portal!


-- Optional Chengalpattu District starter seed data across Driver, Admin & Super Admin.
-- Run after schema.sql and super_admin_policies.sql.

insert into public.panchayats (id, name, district, code, status, contact_name, contact_phone, contact_email)
values
  ('chengalpattu-panchayat-01', 'Chengalpattu / Maraimalai Nagar Panchayat', 'Chengalpattu District, Tamil Nadu', 'CGL-MMN-001', 'active', 'Santhosh Kumar', '+91 94430 11204', 'admin@chengalpattu.gov.in'),
  ('p-gdp', 'Guduvancheri Panchayat', 'Chengalpattu District, Tamil Nadu', 'CGL-GDP-002', 'active', 'R. Meena', '+91 98400 22110', 'admin@guduvancheri.gov.in')
on conflict (id) do nothing;

insert into public.owners (id, panchayat_id, name, mobile_number, email, address, registration_details, is_active)
values
  ('own-01', 'chengalpattu-panchayat-01', 'K. Murugan (Chengalpattu Fleet)', '+91 98400 77889', 'chengalpattu.fleet@gmail.com', 'G.S.T. Road, Chengalpattu', 'TN-CGL-REG-2025-101', true)
on conflict (id) do nothing;

insert into public.vehicles (id, panchayat_id, registration_number, vehicle_type, capacity_litres, owner_id, owner_name, owner_phone, owner_email, assigned_driver_id, assigned_driver_name, insurance_expiry, fitness_expiry, status, last_known_lat, last_known_lng, last_location_update)
values
  ('veh-01', 'chengalpattu-panchayat-01', 'TN-19-SV-1042', 'Vacuum Suction Tanker', 6000, 'own-01', 'K. Murugan (Chengalpattu Fleet)', '+91 98400 77889', 'chengalpattu.fleet@gmail.com', 'drv-01', 'Madan Kumar', now() + interval '95 days', now() + interval '40 days', 'assigned', 12.6995, 79.9685, now())
on conflict (id) do nothing;

insert into public.drivers (id, panchayat_id, name, mobile_number, email, licence_number, licence_expiry, login_pin, assigned_vehicle_id, assigned_vehicle_number, employment_status)
values
  ('drv-01', 'chengalpattu-panchayat-01', 'Madan Kumar', '+91 98400 11223', 'madan.driver@chengalpattu.gov.in', 'TN19-2019004512', now() + interval '420 days', '1234', 'veh-01', 'TN-19-SV-1042', 'active')
on conflict (id) do nothing;

insert into public.disposal_locations (id, panchayat_id, name, address, latitude, longitude, geofence_radius_meters, contact_person, contact_number, is_operational, instructions)
values
  ('disp-01', 'chengalpattu-panchayat-01', 'Chengalpattu FSTP & STP Plant', 'G.S.T. Road Treatment Zone, Chengalpattu', 12.6819, 79.9888, 200, 'S. Arumugam', '+91 94431 11220', true, 'Enter through Gate 2 and scan vehicle inside the plant area.'),
  ('disp-02', 'chengalpattu-panchayat-01', 'Maraimalai Nagar STP Station', 'Industrial Estate Service Road, Maraimalai Nagar', 12.7745, 80.0180, 150, 'K. Muthu', '+91 94432 88990', true, 'Wait for plant operator sign-off before opening discharge valve.')
on conflict (id) do nothing;

insert into public.trips (id, panchayat_id, trip_code, vehicle_id, vehicle_number, driver_id, driver_name, collection_location, collection_lat, collection_lng, collection_geofence_meters, disposal_location_id, disposal_location_name, scheduled_at, status, instructions, progress_percent)
values
  ('trip-01', 'chengalpattu-panchayat-01', 'TRP-CGL-101', 'veh-01', 'TN-19-SV-1042', 'drv-01', 'Madan Kumar', 'Ward 4 Old Bus Stand Septic Tank, Chengalpattu', 12.6921, 79.9760, 150, 'disp-01', 'Chengalpattu FSTP & STP Plant', now() + interval '15 minutes', 'assigned', 'Empty septic tank (~5,000 L) and take directly to Chengalpattu plant.', 0)
on conflict (id) do nothing;

-- Link starter driver (TN-19-SV-1042 / PIN 1234) to Supabase Auth so Driver APK works immediately.
do $$
declare
  v_uid uuid;
begin
  select id into v_uid from auth.users where lower(email) = 'madan.driver@chengalpattu.gov.in' limit 1;
  if v_uid is null then
    v_uid := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    ) values (
      '00000000-0000-0000-0000-000000000000',
      v_uid,
      'authenticated',
      'authenticated',
      'madan.driver@chengalpattu.gov.in',
      extensions.crypt('1234', extensions.gen_salt('bf')),
      now(),
      '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      '{"role":"driver","panchayat_id":"chengalpattu-panchayat-01","driver_id":"drv-01","full_name":"Madan Kumar"}'::jsonb,
      now(),
      now()
    );
    insert into auth.identities (
      id, user_id, identity_data, provider, provider_id, created_at, updated_at
    ) values (
      gen_random_uuid(),
      v_uid,
      jsonb_build_object('sub', v_uid::text, 'email', 'madan.driver@chengalpattu.gov.in'),
      'email',
      v_uid::text,
      now(),
      now()
    );
  end if;
  update public.drivers set auth_user_id = v_uid where id = 'drv-01' and auth_user_id is null;

  -- Ensure GoTrue never hits NULL-string scan errors on manually inserted auth.users rows
  update auth.users
  set confirmation_token = coalesce(confirmation_token, ''),
      recovery_token = coalesce(recovery_token, ''),
      email_change_token_new = coalesce(email_change_token_new, ''),
      email_change = coalesce(email_change, '')
  where confirmation_token is null
     or recovery_token is null
     or email_change_token_new is null
     or email_change is null;
end $$;
