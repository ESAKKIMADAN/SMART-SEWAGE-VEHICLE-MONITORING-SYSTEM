-- Super Admin (Collector Office) additions.
-- RUN ORDER: 1) driver/supabase/schema.sql (Madan)  2) this file.
-- Safe to re-run.

-- 1. Extra Panchayat columns used by the Super Admin account screen.
alter table public.panchayats add column if not exists status text not null default 'active';
alter table public.panchayats add column if not exists contact_name text not null default '';
alter table public.panchayats add column if not exists contact_phone text not null default '';
alter table public.panchayats add column if not exists contact_email text not null default '';

-- 2. Who is allowed in: one profile row per website login.
create table if not exists public.app_profiles (
  auth_user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('super_admin', 'panchayat_admin')),
  panchayat_id text references public.panchayats(id),
  full_name text not null default '',
  created_at timestamptz not null default now()
);
alter table public.app_profiles enable row level security;

-- 3. Helper (security definer so it can read app_profiles without recursion).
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

drop policy if exists "Users read own profile" on public.app_profiles;
create policy "Users read own profile"
  on public.app_profiles for select
  using (auth_user_id = auth.uid() or public.is_super_admin());

-- 4. Super Admin can read everything.
do $$
declare t text;
begin
  foreach t in array array['panchayats','vehicles','drivers','disposal_locations','trips','gps_logs','alerts']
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

-- 6. Super Admin can view private disposal photos.
drop policy if exists "Super admin read disposal photos" on storage.objects;
create policy "Super admin read disposal photos"
  on storage.objects for select
  using (bucket_id = 'disposal-photos' and public.is_super_admin());

-- 7. Realtime for live GPS and alerts.
do $$
declare t text;
begin
  foreach t in array array['vehicles','alerts','trips']
  loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;

-- 8. After creating your login in Supabase > Authentication > Users, run once:
-- insert into public.app_profiles (auth_user_id, role, full_name)
-- values ('<YOUR-AUTH-USER-UUID>', 'super_admin', 'Aarya');
