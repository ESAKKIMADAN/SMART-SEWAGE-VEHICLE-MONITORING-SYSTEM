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
