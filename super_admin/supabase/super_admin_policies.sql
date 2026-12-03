-- Admin & Super Admin RLS, Profile Roles, and Realtime Publications.
-- RUN ORDER: 1) vehicle/supabase/schema.sql  2) this file  3) optional: vehicle/supabase/seed_demo.sql
-- Safe to re-run.

-- 1. Extra Panchayat columns used by Panchayat Admin & Super Admin portals.
alter table public.panchayats add column if not exists code text not null default '';
alter table public.panchayats add column if not exists status text not null default 'active';
alter table public.panchayats add column if not exists contact_name text not null default '';
alter table public.panchayats add column if not exists contact_phone text not null default '';
alter table public.panchayats add column if not exists contact_email text not null default '';

-- 2. Website users table: one profile row per Super Admin or Panchayat Admin login.
create table if not exists public.app_profiles (
  auth_user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('super_admin', 'panchayat_admin')),
  panchayat_id text references public.panchayats(id),
  full_name text not null default '',
  created_at timestamptz not null default now()
);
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
  foreach t in array array['panchayats','owners','vehicles','drivers','disposal_locations','trips','gps_logs','alerts']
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
  foreach t in array array['panchayats','owners','vehicles','drivers','disposal_locations','trips','alerts','gps_logs']
  loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- 9. After creating website logins in Supabase > Authentication > Users, run once:
-- insert into public.app_profiles (auth_user_id, role, full_name)
-- values ('<SUPER-ADMIN-AUTH-UUID>', 'super_admin', 'Aarya');
--
-- insert into public.app_profiles (auth_user_id, role, panchayat_id, full_name)
-- values ('<PANCHAYAT-ADMIN-AUTH-UUID>', 'panchayat_admin', 'chengalpattu-panchayat-01', 'Santhosh Kumar');
