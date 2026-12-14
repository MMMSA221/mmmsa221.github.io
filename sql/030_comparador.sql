-- Herramienta "Comparador de Plan de Inversión" (/comparador/)
-- Correr una vez en Supabase (proyecto de Herramientas) → SQL Editor, después de 010_grupos.sql.
-- La ven los mismos grupos que el Simulador: produccion y proyeccion. Los miembros se actualizan solos.

insert into admin.herramientas (codigo, nombre) values
  ('comparador', 'Comparador de Plan de Inversión')
on conflict (codigo) do update set nombre = excluded.nombre;

insert into admin.grupo_herramientas (grupo, herramienta) values
  ('produccion', 'comparador'),
  ('proyeccion', 'comparador')
on conflict do nothing;

-- Control: quién la ve ahora
-- select email, nombre from admin.v_accesos where herramientas ? 'comparador';
