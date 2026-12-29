-- Herramienta "Seguimiento de Pipelines" (/seguimiento/)
-- Corrido el 29/12/2026 en Supabase (proyecto "Analisis Cabida"). Requiere 010_grupos.sql y 030_comparador.sql.
-- OJO: 030 tiene que estar aplicado antes. Al tocar un grupo se recalculan los permisos de sus miembros,
-- y sin 030 perderian el Comparador.
-- Los datos van a un bucket privado, nunca al repo, que es publico. Desde la web solo se leen: no hay politicas de carga.

insert into admin.herramientas (codigo, nombre) values ('seguimiento', 'Seguimiento de Pipelines')
on conflict (codigo) do update set nombre = excluded.nombre;

insert into admin.grupo_herramientas (grupo, herramienta) values ('produccion', 'seguimiento')
on conflict do nothing;

insert into storage.buckets (id, name, public, file_size_limit)
values ('seguimiento', 'seguimiento', false, 20971520)
on conflict (id) do update set public = false;

drop policy if exists "seguimiento: leer" on storage.objects;
create policy "seguimiento: leer" on storage.objects for select to authenticated
  using (bucket_id = 'seguimiento' and coalesce(auth.jwt()->'app_metadata'->'herramientas', '[]'::jsonb) ? 'seguimiento');

-- Control: quien la ve ahora
-- select email, nombre from admin.v_accesos where herramientas ? 'seguimiento';
