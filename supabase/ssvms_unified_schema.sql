-- SSVMS Unified Database Schema (Admin + Driver/Vehicle + FSTP)
-- Run this in Supabase SQL Editor: https://supabase.com/dashboard/project/qrxvodoyjrlugkbahroe/sql
-- WARNING: Drops all existing SSVMS tables and recreates them from scratch.

drop table if exists public.fstp_visit_logs cascade;
drop table if exists public.fstp_payment_orders cascade;
drop table if exists public.fstp_visits cascade;
drop table if exists public.fstp_users cascade;
drop table if exists public.payments cascade;
drop table if exists public.alerts cascade;
drop table if exists public.gps_logs cascade;
drop table if exists public.trips cascade;
drop table if exists public.disposal_locations cascade;
drop table if exists public.vehicles cascade;
drop table if exists public.drivers cascade;
drop table if exists public.owners cascade;
drop table if exists public.portal_users cascade;
drop table if exists public.panchayats cascade;

create extension if not exists "pgcrypto";

-- 1. Panchayats
create table public.panchayats (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  district text not null default 'Chengalpattu',
  created_at timestamptz not null default now()
);

-- 2. Drivers (used by Driver App & Admin)
create table public.drivers (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique,
  panchayat_id uuid references public.panchayats(id) on delete set null,
  name text not null,
  phone text,
  email text,
  login_pin text not null default '1234',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 3. Vehicles (Driver Login: registration_number + 4-digit pin)
create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  panchayat_id uuid references public.panchayats(id) on delete set null,
  registration_number text not null unique,
  pin text not null default '1234',
  assigned_driver_id uuid references public.drivers(id) on delete set null,
  driver_name text not null default 'Driver',
  driver_phone text,
  owner_name text default 'SSVMS Fleet',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 4. FSTPs / Disposal Locations (FSTP Login: fstp_code + 4-digit pin)
create table public.disposal_locations (
  id uuid primary key default gen_random_uuid(),
  panchayat_id uuid references public.panchayats(id) on delete set null,
  fstp_code text not null unique,
  name text not null,
  address text,
  pin text not null default '1234',
  latitude double precision not null,
  longitude double precision not null,
  is_active boolean not null default true,
  is_operational boolean not null default true,
  created_at timestamptz not null default now()
);

-- 5. FSTP Security Users (used by FSTP App)
create table public.fstp_users (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique,
  fstp_id uuid references public.disposal_locations(id) on delete cascade,
  login_id text not null unique,
  email text,
  full_name text not null default 'FSTP Security',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 6. Trips (Created by Driver, updated by Driver & FSTP, monitored by Admin)
create table public.trips (
  id uuid primary key default gen_random_uuid(),
  trip_code text not null unique,
  panchayat_id uuid references public.panchayats(id) on delete set null,
  vehicle_id uuid references public.vehicles(id) on delete cascade,
  vehicle_number text,
  driver_id uuid references public.drivers(id) on delete set null,
  driver_name text,
  disposal_location_id uuid references public.disposal_locations(id) on delete set null,
  disposal_location_name text,
  collection_address text not null,
  customer_phone text,
  status text not null default 'JOURNEY_STARTED',
  payment_status text not null default 'PENDING',
  amount numeric(10, 2) not null default 500.00,
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  created_at timestamptz not null default now()
);

-- 7. Live GPS Logs (Deduplicated by trip_id + recorded_at)
create table public.gps_logs (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid references public.trips(id) on delete cascade,
  vehicle_id uuid references public.vehicles(id) on delete cascade,
  latitude double precision not null,
  longitude double precision not null,
  accuracy double precision,
  recorded_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (trip_id, recorded_at)
);

-- 8. Alerts (Driver stoppages / issues visible in Admin)
create table public.alerts (
  id uuid primary key default gen_random_uuid(),
  panchayat_id uuid references public.panchayats(id) on delete set null,
  trip_id uuid references public.trips(id) on delete set null,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  alert_type text not null default 'INFO',
  severity text not null default 'medium',
  message text not null,
  is_resolved boolean not null default false,
  created_at timestamptz not null default now()
);

-- 9. Payments (shared across FSTP, Driver, and Admin)
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid references public.trips(id) on delete cascade,
  disposal_location_id uuid references public.disposal_locations(id) on delete set null,
  amount numeric(10, 2) not null default 500.00,
  status text not null default 'PENDING',
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

-- 10. FSTP Gate Visits, Payment Orders & Logs
create table public.fstp_visits (
  id text primary key,
  fstp_id uuid references public.disposal_locations(id) on delete set null,
  trip_id uuid references public.trips(id) on delete set null,
  vehicle_number text,
  status text not null default 'ARRIVED',
  amount numeric(10, 2) not null default 500.00,
  payment_status text not null default 'PENDING',
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.fstp_payment_orders (
  id text primary key,
  visit_id text references public.fstp_visits(id) on delete cascade,
  fstp_id uuid references public.disposal_locations(id) on delete set null,
  amount numeric(10, 2) not null default 500.00,
  status text not null default 'PENDING',
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table public.fstp_visit_logs (
  id text primary key,
  visit_id text references public.fstp_visits(id) on delete cascade,
  fstp_id uuid references public.disposal_locations(id) on delete set null,
  message text,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- RPC: Resolve Driver Login Email (used by vehicle app)
drop function if exists public.resolve_driver_login_email(text, text);
create or replace function public.resolve_driver_login_email(
  p_vehicle_number text,
  p_pin text
)
returns table (driver_id uuid, email text)
language sql
security definer
as $$
  select d.id, d.email
  from public.vehicles v
  join public.drivers d on d.id = v.assigned_driver_id
  where upper(regexp_replace(v.registration_number, '[^A-Za-z0-9]', '', 'g')) =
        upper(regexp_replace(coalesce(p_vehicle_number, ''), '[^A-Za-z0-9]', '', 'g'))
    and v.pin = trim(coalesce(p_pin, ''))
    and v.is_active = true
  limit 1;
$$;

-- RPC: Resolve FSTP Login Email (used by fstp app)
drop function if exists public.resolve_fstp_login_email(text);
create or replace function public.resolve_fstp_login_email(
  p_identifier text
)
returns text
language sql
security definer
as $$
  select u.email
  from public.fstp_users u
  where upper(trim(u.login_id)) = upper(trim(coalesce(p_identifier, '')))
    and u.is_active = true
  limit 1;
$$;

-- Disable RLS for single-developer testing (enable & add policies before production)
alter table public.panchayats disable row level security;
alter table public.drivers disable row level security;
alter table public.vehicles disable row level security;
alter table public.disposal_locations disable row level security;
alter table public.fstp_users disable row level security;
alter table public.trips disable row level security;
alter table public.gps_logs disable row level security;
alter table public.alerts disable row level security;
alter table public.payments disable row level security;
alter table public.fstp_visits disable row level security;
alter table public.fstp_payment_orders disable row level security;
alter table public.fstp_visit_logs disable row level security;

-- Seed: Single Developer / Demo Accounts (PIN: 1234)
insert into public.panchayats (id, name, district)
values ('00000000-0000-0000-0000-000000000001', 'Maraimalai Nagar', 'Chengalpattu')
on conflict do nothing;

insert into public.drivers (id, panchayat_id, name, phone, email, login_pin)
values (
  '00000000-0000-0000-0000-000000000010',
  '00000000-0000-0000-0000-000000000001',
  'Dev Driver',
  '9876543210',
  'driver@ssvms.gov.in',
  '1234'
)
on conflict do nothing;

insert into public.vehicles (id, panchayat_id, registration_number, pin, assigned_driver_id, driver_name, driver_phone, owner_name)
values (
  '00000000-0000-0000-0000-000000000020',
  '00000000-0000-0000-0000-000000000001',
  'TN-19-M-1023',
  '1234',
  '00000000-0000-0000-0000-000000000010',
  'Dev Driver',
  '9876543210',
  'SSVMS Fleet'
)
on conflict (registration_number) do nothing;

insert into public.disposal_locations (id, panchayat_id, fstp_code, name, address, pin, latitude, longitude)
values (
  '00000000-0000-0000-0000-000000000030',
  '00000000-0000-0000-0000-000000000001',
  'FSTP-MMN-001',
  'Maraimalai Nagar FSTP',
  'FSTP-MMN-001, Maraimalai Nagar',
  '1234',
  12.7925,
  80.0258
)
on conflict (fstp_code) do nothing;

insert into public.fstp_users (id, fstp_id, login_id, email, full_name)
values (
  '00000000-0000-0000-0000-000000000040',
  '00000000-0000-0000-0000-000000000030',
  'FSTP-MMN-001',
  'fstp@ssvms.gov.in',
  'FSTP Security Officer'
)
on conflict (login_id) do nothing;
