-- ============================================================================
-- SSVMS - FSTP SECURITY APP: database additions
-- Run AFTER shared/supabase/unified_setup.sql, in the Supabase SQL editor.
-- Safe to re-run. ADDITIVE ONLY: nothing is dropped; existing tables get new
-- columns only (plus one NOT NULL relaxed on payments.trip_id - see (B)).
--
-- What the other modules must know (see fstp/README.md "Integration contract"):
--   * Admin portal   : sets the payment amount per FSTP in
--                      disposal_locations.tariff_amount_paise (or calls
--                      public.set_fstp_tariff) and creates the FSTP login with
--                      public.provision_fstp_account(...).
--                      It reads payments / fstp_visits / fstp_visit_logs.
--   * Driver app     : reads the Visit/payment state from fstp_visits and
--                      fstp_payment_orders (QR payload format is in README).
--                      The FSTP app closes trips.status = 'completed' after
--                      a successful payment.
-- ============================================================================

-- (A) Admin-set payment amount per FSTP site ---------------------------------
alter table public.disposal_locations
  add column if not exists tariff_amount_paise integer
    check (tariff_amount_paise is null or tariff_amount_paise > 0);
alter table public.disposal_locations
  add column if not exists tariff_updated_at timestamptz;

-- (B) Admin "Payment details" ledger gets the FSTP visit/order link ----------
-- A walk-in vehicle with no Driver-app trip can still pay, so trip_id may be
-- empty. (Shared table: Admin developer please confirm.)
alter table public.payments alter column trip_id drop not null;
alter table public.payments add column if not exists visit_id text;
alter table public.payments add column if not exists order_id text;
alter table public.payments add column if not exists is_test boolean not null default false;
alter table public.payments add column if not exists paid_at timestamptz;

-- (1) FSTP security users: one login <-> one FSTP site -----------------------
create table if not exists public.fstp_users (
  auth_user_id uuid primary key references auth.users(id) on delete cascade,
  disposal_location_id text not null references public.disposal_locations(id),
  panchayat_id text not null references public.panchayats(id),
  login_id text not null,
  email text not null,
  full_name text not null default '',
  created_at timestamptz not null default now()
);
create unique index if not exists idx_fstp_users_login_id
  on public.fstp_users (lower(login_id));
create index if not exists idx_fstp_users_site on public.fstp_users (disposal_location_id);
alter table public.fstp_users enable row level security;

create or replace function public.fstp_site_id()
returns text language sql stable security definer set search_path = public as $$
  select disposal_location_id from public.fstp_users where auth_user_id = auth.uid() limit 1;
$$;

create or replace function public.fstp_panchayat_id()
returns text language sql stable security definer set search_path = public as $$
  select panchayat_id from public.fstp_users where auth_user_id = auth.uid() limit 1;
$$;

-- (2) Visits ------------------------------------------------------------------
create table if not exists public.fstp_visits (
  id text primary key,                                   -- Visit ID
  panchayat_id text not null references public.panchayats(id),
  fstp_id text not null references public.disposal_locations(id),
  fstp_name text not null default '',
  vehicle_number text not null,
  vehicle_id text,
  driver_name text not null default '',
  driver_phone text not null default '',
  owner_name text not null default '',
  security_user_id text not null,
  security_login_id text not null default '',
  reach_time timestamptz not null,
  photo_path text,
  quantity_litres integer check (quantity_litres is null or quantity_litres > 0),
  remarks text not null default '',
  amount_paise integer check (amount_paise is null or amount_paise > 0),
  payment_order_id text,
  payment_status text not null default 'not_started'
    check (payment_status in ('not_started','pending','paid','failed')),
  transaction_ref text,
  payment_time timestamptz,
  finish_time timestamptz,
  status text not null default 'ARRIVED'
    check (status in ('ARRIVED','PAYMENT_PENDING','PAYMENT_FAILED','PAID','COMPLETED','CANCELLED')),
  cancel_reason text,
  trip_id text references public.trips(id),
  trip_code text,
  plate_scanned text,
  plate_corrected boolean not null default false,
  created_offline boolean not null default false,
  created_at timestamptz not null default now(),
  check (status <> 'CANCELLED' or coalesce(btrim(cancel_reason), '') <> '')
);
create index if not exists idx_fstp_visits_site_time
  on public.fstp_visits (fstp_id, reach_time desc);
create index if not exists idx_fstp_visits_panchayat
  on public.fstp_visits (panchayat_id, reach_time desc);
-- One OPEN visit per vehicle: the same vehicle cannot be saved twice.
create unique index if not exists uq_fstp_one_open_visit
  on public.fstp_visits (regexp_replace(upper(vehicle_number), '[^A-Z0-9]', '', 'g'))
  where status in ('ARRIVED','PAYMENT_PENDING','PAYMENT_FAILED','PAID');
alter table public.fstp_visits enable row level security;

-- (3) Payment orders (one per attempt; only ONE pending order per visit) -------
create table if not exists public.fstp_payment_orders (
  order_id text primary key,
  visit_id text not null references public.fstp_visits(id),
  panchayat_id text not null references public.panchayats(id),
  fstp_id text not null references public.disposal_locations(id),
  amount_paise integer not null check (amount_paise > 0),
  currency text not null default 'INR',
  status text not null default 'pending' check (status in ('pending','paid','failed')),
  qr_payload text not null,
  is_test boolean not null default true,
  attempt integer not null default 1,
  transaction_ref text,
  paid_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists idx_fstp_orders_visit on public.fstp_payment_orders (visit_id);
create unique index if not exists uq_fstp_one_pending_order
  on public.fstp_payment_orders (visit_id) where status = 'pending';
alter table public.fstp_payment_orders enable row level security;

-- (4) Audit log: append-only -----------------------------------------------------
create table if not exists public.fstp_visit_logs (
  id text primary key,
  visit_id text,
  fstp_id text not null references public.disposal_locations(id),
  panchayat_id text not null references public.panchayats(id),
  user_id text not null,
  action text not null,
  details text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists idx_fstp_logs_site_time
  on public.fstp_visit_logs (fstp_id, created_at desc);
alter table public.fstp_visit_logs enable row level security;

create or replace function public.fstp_logs_immutable()
returns trigger language plpgsql as $$
begin
  raise exception 'FSTP audit logs cannot be edited or deleted.';
end;
$$;
drop trigger if exists trg_fstp_logs_no_update on public.fstp_visit_logs;
create trigger trg_fstp_logs_no_update
  before update or delete on public.fstp_visit_logs
  for each row execute function public.fstp_logs_immutable();

-- (5) Row Level Security -----------------------------------------------------------
-- FSTP user: ONLY their own site.
drop policy if exists "FSTP read own profile" on public.fstp_users;
create policy "FSTP read own profile" on public.fstp_users
  for select using (auth_user_id = auth.uid());

drop policy if exists "FSTP read own site" on public.disposal_locations;
create policy "FSTP read own site" on public.disposal_locations
  for select using (id = public.fstp_site_id());

drop policy if exists "FSTP read panchayat vehicles" on public.vehicles;
create policy "FSTP read panchayat vehicles" on public.vehicles
  for select using (panchayat_id = public.fstp_panchayat_id());

drop policy if exists "FSTP read own site trips" on public.trips;
create policy "FSTP read own site trips" on public.trips
  for select using (disposal_location_id = public.fstp_site_id());

-- Closing the driver's trip after payment. (Column-level limits are not
-- possible in RLS; the app only ever writes status/completed_at/progress.)
drop policy if exists "FSTP close own site trips" on public.trips;
create policy "FSTP close own site trips" on public.trips
  for update using (disposal_location_id = public.fstp_site_id())
  with check (disposal_location_id = public.fstp_site_id());

do $$
declare t text;
begin
  foreach t in array array['fstp_visits','fstp_payment_orders'] loop
    execute format('drop policy if exists "FSTP read own %1$s" on public.%1$I', t);
    execute format('create policy "FSTP read own %1$s" on public.%1$I for select using (fstp_id = public.fstp_site_id())', t);
    execute format('drop policy if exists "FSTP insert own %1$s" on public.%1$I', t);
    execute format('create policy "FSTP insert own %1$s" on public.%1$I for insert with check (fstp_id = public.fstp_site_id())', t);
    execute format('drop policy if exists "FSTP update own %1$s" on public.%1$I', t);
    execute format('create policy "FSTP update own %1$s" on public.%1$I for update using (fstp_id = public.fstp_site_id()) with check (fstp_id = public.fstp_site_id())', t);
  end loop;
end $$;

drop policy if exists "FSTP read own logs" on public.fstp_visit_logs;
create policy "FSTP read own logs" on public.fstp_visit_logs
  for select using (fstp_id = public.fstp_site_id());
drop policy if exists "FSTP insert own logs" on public.fstp_visit_logs;
create policy "FSTP insert own logs" on public.fstp_visit_logs
  for insert with check (fstp_id = public.fstp_site_id());
-- (no UPDATE / DELETE policy + trigger above = logs cannot be changed)

-- Admin payment ledger rows written by the FSTP app (its own site only).
drop policy if exists "FSTP read own payments" on public.payments;
create policy "FSTP read own payments" on public.payments
  for select using (disposal_location_id = public.fstp_site_id());
drop policy if exists "FSTP insert own payments" on public.payments;
create policy "FSTP insert own payments" on public.payments
  for insert with check (
    disposal_location_id = public.fstp_site_id()
    and panchayat_id = public.fstp_panchayat_id()
  );
drop policy if exists "FSTP update own payments" on public.payments;
create policy "FSTP update own payments" on public.payments
  for update using (disposal_location_id = public.fstp_site_id())
  with check (disposal_location_id = public.fstp_site_id());

-- Admin / Super Admin: read everything FSTP produces (Admin cannot mark paid).
do $$
declare t text;
begin
  foreach t in array array['fstp_visits','fstp_payment_orders','fstp_visit_logs','fstp_users'] loop
    execute format('drop policy if exists "Panchayat admin read %1$s" on public.%1$I', t);
    execute format('create policy "Panchayat admin read %1$s" on public.%1$I for select using (panchayat_id = public.admin_panchayat_id())', t);
    execute format('drop policy if exists "Super admin read %1$s" on public.%1$I', t);
    execute format('create policy "Super admin read %1$s" on public.%1$I for select using (public.is_super_admin())', t);
  end loop;
end $$;

-- (6) Realtime ----------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['fstp_visits','fstp_payment_orders','fstp_visit_logs'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- (7) Login helper (pre-login, anon) ---------------------------------------------------
-- Turns an FSTP Login ID into the e-mail used by Supabase Auth. Returns NULL for
-- unknown or deactivated logins (the app shows one generic error message).
create or replace function public.resolve_fstp_login_email(p_identifier text)
returns text language sql stable security definer set search_path = public as $$
  select u.email
  from public.fstp_users u
  join public.disposal_locations d on d.id = u.disposal_location_id
  where lower(trim(u.login_id)) = lower(trim(coalesce(p_identifier, '')))
    and d.login_enabled
  limit 1;
$$;
grant execute on function public.resolve_fstp_login_email(text) to anon, authenticated;

-- (8) For the ADMIN portal to call ------------------------------------------------------
-- Creates / resets the FSTP security login. The password is hashed by Supabase
-- Auth and is never stored or shown in plain text.
create or replace function public.provision_fstp_account(
  p_site_id text,
  p_login_id text,
  p_email text,
  p_password text,
  p_full_name text default ''
)
returns uuid language plpgsql security definer
set search_path = public, auth, extensions as $$
declare
  v_uid uuid;
  v_panchayat text;
  v_email text := lower(trim(p_email));
  v_login text := upper(trim(p_login_id));
begin
  select panchayat_id into v_panchayat from public.disposal_locations where id = p_site_id;
  if v_panchayat is null then
    raise exception 'FSTP site not found.';
  end if;
  if not (public.is_super_admin() or public.admin_panchayat_id() = v_panchayat) then
    raise exception 'Only the Panchayat Admin of this FSTP can create its login.';
  end if;
  if v_login = '' or v_email = '' then
    raise exception 'FSTP Login ID and e-mail are required.';
  end if;

  select id into v_uid from auth.users where lower(email) = v_email limit 1;
  if v_uid is null then
    if coalesce(trim(p_password), '') = '' or char_length(p_password) < 6 then
      raise exception 'A temporary password of at least 6 characters is required.';
    end if;
    v_uid := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at
    ) values (
      '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated',
      v_email, extensions.crypt(p_password, extensions.gen_salt('bf')), now(),
      '', '', '', '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('role', 'fstp_security', 'panchayat_id', v_panchayat, 'fstp_id', p_site_id),
      now(), now()
    );
    insert into auth.identities (id, user_id, identity_data, provider, provider_id, created_at, updated_at)
    values (gen_random_uuid(), v_uid,
            jsonb_build_object('sub', v_uid::text, 'email', v_email),
            'email', v_uid::text, now(), now());
  elsif coalesce(trim(p_password), '') <> '' then
    update auth.users
      set encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')),
          updated_at = now()
    where id = v_uid;
  end if;

  insert into public.fstp_users (auth_user_id, disposal_location_id, panchayat_id, login_id, email, full_name)
  values (v_uid, p_site_id, v_panchayat, v_login, v_email, trim(p_full_name))
  on conflict (auth_user_id) do update
    set disposal_location_id = excluded.disposal_location_id,
        panchayat_id = excluded.panchayat_id,
        login_id = excluded.login_id,
        email = excluded.email,
        full_name = excluded.full_name;

  update public.disposal_locations set login_id = v_login where id = p_site_id;
  return v_uid;
end;
$$;
grant execute on function public.provision_fstp_account(text, text, text, text, text) to authenticated;

-- Admin sets the amount drivers pay at an FSTP (in paise: Rs 300 = 30000).
create or replace function public.set_fstp_tariff(p_site_id text, p_amount_paise integer)
returns void language plpgsql security definer set search_path = public as $$
declare v_panchayat text;
begin
  select panchayat_id into v_panchayat from public.disposal_locations where id = p_site_id;
  if v_panchayat is null then raise exception 'FSTP site not found.'; end if;
  if not (public.is_super_admin() or public.admin_panchayat_id() = v_panchayat) then
    raise exception 'Only the Panchayat Admin of this FSTP can set its amount.';
  end if;
  if p_amount_paise is null or p_amount_paise <= 0 then
    raise exception 'Amount must be greater than zero.';
  end if;
  update public.disposal_locations
    set tariff_amount_paise = p_amount_paise, tariff_updated_at = now()
  where id = p_site_id;
end;
$$;
grant execute on function public.set_fstp_tariff(text, integer) to authenticated;

-- (9) OPTIONAL demo values (test data only - never real government data) ---------------
-- update public.disposal_locations set tariff_amount_paise = 30000, tariff_updated_at = now()
--   where id in ('disp-01');
-- select public.provision_fstp_account('disp-01', 'FSTP-MMN-001', 'fstp.mmn001@ssvms.test', 'ChangeMe#1', 'Test Security');
-- (the provision call must be run while signed in as the Panchayat Admin.)
