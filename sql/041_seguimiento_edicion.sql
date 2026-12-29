-- Seguimiento de Pipelines: cambios de nivel, motivos y líneas base cargados desde el Hall.
-- Corrido el 29/12/2026 en Supabase. Leen quienes tienen la herramienta. Escriben solo las cuentas de admin.seguimiento_editores.
-- No se modifica ni se borra: cada cambio es una fila nueva, con autor y fecha. Vale la última.
create table if not exists admin.seguimiento_editores (
  usuario uuid primary key references auth.users(id) on delete cascade
);
alter table admin.seguimiento_editores enable row level security;
revoke all on admin.seguimiento_editores from public, anon, authenticated;

create or replace function public.seguimiento_editor() returns boolean
language sql stable security definer set search_path = '' as
$$ select exists (select 1 from admin.seguimiento_editores e where e.usuario = (select auth.uid())) $$;
revoke all on function public.seguimiento_editor() from public, anon;
grant execute on function public.seguimiento_editor() to authenticated;

create table if not exists public.seguimiento_ajustes (
  id bigint generated always as identity primary key,
  item text not null check (item ~ '^[ce]:.{1,60}$'),
  titulo text check (char_length(titulo) <= 300),
  nivel text check (nivel in ('Crítico', 'Alto', 'Bajo', 'Fuera')),
  nota text check (char_length(nota) <= 500),
  motivo text check (char_length(motivo) <= 1000),
  valor text check (char_length(valor) <= 40),
  autor uuid not null default auth.uid(),
  autor_nombre text default (auth.jwt() -> 'app_metadata' ->> 'nombre'),
  creado timestamptz not null default now(),
  check (nivel is null or nota is not null)
);
create table if not exists public.seguimiento_bases (
  id bigint generated always as identity primary key,
  nombre text not null check (char_length(nombre) between 1 and 80),
  fecha date,
  autor uuid not null default auth.uid(),
  autor_nombre text default (auth.jwt() -> 'app_metadata' ->> 'nombre'),
  creado timestamptz not null default now()
);

alter table public.seguimiento_ajustes enable row level security;
alter table public.seguimiento_bases enable row level security;
revoke all on public.seguimiento_ajustes, public.seguimiento_bases from public, anon, authenticated;
grant select on public.seguimiento_ajustes, public.seguimiento_bases to authenticated;
-- Autor y fecha los pone la base: desde la web no se pueden escribir
grant insert (item, titulo, nivel, nota, motivo, valor) on public.seguimiento_ajustes to authenticated;
grant insert (nombre, fecha) on public.seguimiento_bases to authenticated;

drop policy if exists "leer" on public.seguimiento_ajustes;
create policy "leer" on public.seguimiento_ajustes for select to authenticated
  using (coalesce((select auth.jwt()) -> 'app_metadata' -> 'herramientas', '[]'::jsonb) ? 'seguimiento');
drop policy if exists "leer" on public.seguimiento_bases;
create policy "leer" on public.seguimiento_bases for select to authenticated
  using (coalesce((select auth.jwt()) -> 'app_metadata' -> 'herramientas', '[]'::jsonb) ? 'seguimiento');
drop policy if exists "cargar" on public.seguimiento_ajustes;
create policy "cargar" on public.seguimiento_ajustes for insert to authenticated
  with check ((select public.seguimiento_editor()) and autor = (select auth.uid()));
drop policy if exists "cargar" on public.seguimiento_bases;
create policy "cargar" on public.seguimiento_bases for insert to authenticated
  with check ((select public.seguimiento_editor()) and autor = (select auth.uid()));

-- Editores: se agregan por correo, sin escribir los correos en este repo (es público):
-- insert into admin.seguimiento_editores select id from auth.users where lower(email) in ('...') on conflict do nothing;
