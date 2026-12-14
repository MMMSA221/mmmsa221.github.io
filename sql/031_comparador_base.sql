-- Comparador de Plan de Inversión: Excel base compartido (Supabase Storage, privado)
-- Correr una vez en Supabase (proyecto de Herramientas, xwprtfxtrwcyrzdiamvd) → SQL Editor.
-- Guarda la última copia de "Indices CAC.xlsx" que subió alguien con permiso 'comparador',
-- para que la página abra con los datos cargados. Solo la pueden leer o reemplazar
-- usuarios logueados con el permiso 'comparador'. El archivo NO va al repo (que es público).

insert into storage.buckets (id, name, public, file_size_limit)
values ('comparador', 'comparador', false, 20971520)
on conflict (id) do update set public = false;

drop policy if exists "comparador: leer base" on storage.objects;
drop policy if exists "comparador: subir base" on storage.objects;
drop policy if exists "comparador: reemplazar base" on storage.objects;

create policy "comparador: leer base" on storage.objects for select to authenticated
  using (bucket_id = 'comparador' and coalesce(auth.jwt()->'app_metadata'->'herramientas', '[]'::jsonb) ? 'comparador');

create policy "comparador: subir base" on storage.objects for insert to authenticated
  with check (bucket_id = 'comparador' and coalesce(auth.jwt()->'app_metadata'->'herramientas', '[]'::jsonb) ? 'comparador');

create policy "comparador: reemplazar base" on storage.objects for update to authenticated
  using (bucket_id = 'comparador' and coalesce(auth.jwt()->'app_metadata'->'herramientas', '[]'::jsonb) ? 'comparador')
  with check (bucket_id = 'comparador' and coalesce(auth.jwt()->'app_metadata'->'herramientas', '[]'::jsonb) ? 'comparador');

-- Control
-- select name, updated_at, metadata->>'size' as bytes from storage.objects where bucket_id = 'comparador';
