-- Seguimiento de Pipelines: carga automática de los lunes.
-- La cuenta robot puede reemplazar solo los archivos de esta herramienta y leer lo que cargan los editores.
-- No puede borrar, ni cambiar niveles o motivos.
create table if not exists admin.seguimiento_robots (
  usuario uuid primary key references auth.users(id) on delete cascade
);
alter table admin.seguimiento_robots enable row level security;
revoke all on admin.seguimiento_robots from public, anon, authenticated;

create or replace function public.seguimiento_robot() returns boolean
language sql stable security definer set search_path = '' as
$$ select exists (select 1 from admin.seguimiento_robots r where r.usuario = (select auth.uid())) $$;
revoke all on function public.seguimiento_robot() from public, anon;
grant execute on function public.seguimiento_robot() to authenticated;

create policy "seguimiento: robot lee" on storage.objects for select to authenticated
  using (bucket_id = 'seguimiento' and (select public.seguimiento_robot()));
create policy "seguimiento: robot sube" on storage.objects for insert to authenticated
  with check (bucket_id = 'seguimiento' and name ~ '^(anterior/)?(cambios|compromisos|incumplimientos|obras|revisar|tareas|propuestas)\.json$' and (select public.seguimiento_robot()));
create policy "seguimiento: robot reemplaza" on storage.objects for update to authenticated
  using (bucket_id = 'seguimiento' and name ~ '^(anterior/)?(cambios|compromisos|incumplimientos|obras|revisar|tareas|propuestas)\.json$' and (select public.seguimiento_robot()))
  with check (bucket_id = 'seguimiento' and name ~ '^(anterior/)?(cambios|compromisos|incumplimientos|obras|revisar|tareas|propuestas)\.json$' and (select public.seguimiento_robot()));
create policy "robot lee" on public.seguimiento_ajustes for select to authenticated using ((select public.seguimiento_robot()));
create policy "robot lee" on public.seguimiento_bases for select to authenticated using ((select public.seguimiento_robot()));

-- Robot: se agrega por correo, sin escribirlo en este repo (es público):
-- insert into admin.seguimiento_robots select id from auth.users where lower(email) = '...' on conflict do nothing;
