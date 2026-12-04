-- La Biblioteca de Catalyst · esquema de base de datos
-- Ejecutar completo en Supabase > SQL Editor

create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  username text unique not null,
  full_name text not null,
  course text check (course in ('9°','10°','11°')),
  role text not null default 'student' check (role in ('student','admin')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table public.activities (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  file_path text not null,
  published boolean not null default true,
  created_at timestamptz not null default now()
);
create table public.results (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles on delete cascade,
  activity_id uuid not null references public.activities on delete cascade,
  score numeric, max_score numeric, detail jsonb,
  created_at timestamptz not null default now()
);
create index on public.results (activity_id);
create index on public.results (user_id);

create or replace function public.is_active() returns boolean language sql security definer stable set search_path = public as
$$ select coalesce((select active from public.profiles where id = auth.uid()), false) $$;
create or replace function public.is_admin() returns boolean language sql security definer stable set search_path = public as
$$ select coalesce((select active and role = 'admin' from public.profiles where id = auth.uid()), false) $$;

alter table public.profiles   enable row level security;
alter table public.activities enable row level security;
alter table public.results    enable row level security;

create policy "ver perfil propio o admin" on public.profiles for select using (id = auth.uid() or public.is_admin());
create policy "admin gestiona perfiles"   on public.profiles for all using (public.is_admin()) with check (public.is_admin());

create policy "ver actividades"            on public.activities for select using (public.is_active() and (published or public.is_admin()));
create policy "admin gestiona actividades" on public.activities for all using (public.is_admin()) with check (public.is_admin());

create policy "ver resultados propios o admin" on public.results for select using (user_id = auth.uid() or public.is_admin());
create policy "guardar resultado propio"       on public.results for insert with check (user_id = auth.uid() and public.is_active());
create policy "admin borra resultados"         on public.results for delete using (public.is_admin());

-- Archivos HTML de las actividades (bucket privado)
insert into storage.buckets (id, name, public) values ('actividades', 'actividades', false) on conflict (id) do nothing;
create policy "leer archivos" on storage.objects for select using (bucket_id = 'actividades' and public.is_active());
create policy "admin sube"    on storage.objects for insert with check (bucket_id = 'actividades' and public.is_admin());
create policy "admin edita"   on storage.objects for update using (bucket_id = 'actividades' and public.is_admin());
create policy "admin borra"   on storage.objects for delete using (bucket_id = 'actividades' and public.is_admin());

-- PRIMER ADMINISTRADOR
-- 1) En Authentication > Users > Add user: email admin@biblioteca-catalyst.com, una contraseña, y marca "Auto Confirm User".
-- 2) Ejecuta esto:
-- insert into public.profiles (id, username, full_name, role)
--   select id, 'admin', 'Administrador', 'admin' from auth.users where email = 'admin@biblioteca-catalyst.com';
