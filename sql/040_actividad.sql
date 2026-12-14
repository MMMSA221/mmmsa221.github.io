-- ═══════════════════════════════════════════════════════════════════════════
-- 040_actividad.sql · Registro de ingresos y uso del hall · Grupo ECIPSA
-- Supabase de Herramientas (xwprtfxtrwcyrzdiamvd) → SQL Editor.
-- Requiere 010_grupos.sql. Pegar TODO y tocar Run sin texto seleccionado.
-- Se puede correr dos veces sin romper nada.
--
-- Qué guarda (una fila por evento, en admin.actividad, que la web no puede leer):
--   ingreso            · alguien entra al hall con mail y contraseña
--   visita             · abre el hall con la sesión ya iniciada
--   abrir_herramienta  · toca una tarjeta del hall
--   abrir              · se carga una herramienta (pasó ECI.exigir)
--   seccion            · tiempo activo en una pestaña o sección (segundos)
--   salir              · cierra sesión
-- Tiempo activo = pestaña visible y con movimiento en los últimos 5 minutos.
--
-- Quién lo ve: solo los mails cargados en admin.lectores_actividad
-- (se cargan aparte, fuera de este repo, que es público).
-- ═══════════════════════════════════════════════════════════════════════════

create table if not exists admin.actividad (
  id           bigint generated always as identity primary key,
  ts           timestamptz not null default now(),
  user_id      uuid,
  email        text,
  herramienta  text not null,
  evento       text not null,
  seccion      text,
  segundos     integer,
  pagina       text,
  detalle      jsonb,
  ua           text
);
create index if not exists actividad_ts    on admin.actividad (ts desc);
create index if not exists actividad_email on admin.actividad (email, ts desc);
revoke all on admin.actividad from public, anon, authenticated;

create table if not exists admin.lectores_actividad (
  email text primary key check (email = lower(email))
);
revoke all on admin.lectores_actividad from public, anon, authenticated;


-- ── Registrar (lo llama /sesion.js) ─────────────────────────────────────────
-- El usuario y el mail salen del token, no de lo que manda la página: nadie puede
-- registrar a nombre de otro. Hasta 50 eventos por llamada; textos recortados.
create or replace function public.registrar_actividad(p jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_uid  uuid := auth.uid();
  v_mail text;
  e      jsonb;
  v_seg  integer;
begin
  if v_uid is null or p is null then return; end if;
  select lower(u.email) into v_mail from auth.users u where u.id = v_uid;
  if jsonb_typeof(p) <> 'array' then p := jsonb_build_array(p); end if;

  for e in select x from jsonb_array_elements(p) as t(x) limit 50 loop
    if jsonb_typeof(e) <> 'object' then continue; end if;
    v_seg := case when jsonb_typeof(e->'segundos') = 'number'
                  then least(greatest(round((e->>'segundos')::numeric)::integer, 0), 86400) end;
    insert into admin.actividad (user_id, email, herramienta, evento, seccion, segundos, pagina, detalle, ua)
    values (
      v_uid, v_mail,
      left(coalesce(nullif(e->>'herramienta', ''), 'hall'), 40),
      left(coalesce(nullif(e->>'evento', ''), 'otro'), 40),
      left(nullif(e->>'seccion', ''), 120),
      v_seg,
      left(nullif(e->>'pagina', ''), 300),
      case when jsonb_typeof(e->'detalle') = 'object' and length((e->'detalle')::text) <= 2000 then e->'detalle' end,
      left(nullif(e->>'ua', ''), 300)
    );
  end loop;
end $$;
revoke all on function public.registrar_actividad(jsonb) from public, anon;
grant execute on function public.registrar_actividad(jsonb) to authenticated;


-- ── Lectura del reporte (página /actividad) ────────────────────────────────
create or replace function public.es_lector_actividad()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from admin.lectores_actividad l
                 where l.email = lower(coalesce(auth.jwt()->>'email', '')));
$$;
revoke all on function public.es_lector_actividad() from public, anon;
grant execute on function public.es_lector_actividad() to authenticated;

-- Eventos de un período (máximo 100.000 filas)
create or replace function public.actividad_eventos(p_desde timestamptz, p_hasta timestamptz)
returns table (ts timestamptz, email text, herramienta text, evento text, seccion text,
               segundos integer, pagina text, detalle jsonb, ua text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_lector_actividad() then
    raise exception 'Sin permiso para ver la actividad' using errcode = '42501';
  end if;
  return query
    select a.ts, a.email, a.herramienta, a.evento, a.seccion, a.segundos, a.pagina, a.detalle, a.ua
    from admin.actividad a
    where a.ts >= p_desde and a.ts < p_hasta
    order by a.ts desc, a.id desc
    limit 100000;
end $$;
revoke all on function public.actividad_eventos(timestamptz, timestamptz) from public, anon;
grant execute on function public.actividad_eventos(timestamptz, timestamptz) to authenticated;

-- Todas las cuentas, con sus grupos y su último ingreso según Supabase
-- (incluye a quienes nunca entraron)
create or replace function public.actividad_cuentas()
returns table (email text, nombre text, rol text, grupos jsonb, herramientas jsonb,
               creado timestamptz, ultimo_ingreso timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.es_lector_actividad() then
    raise exception 'Sin permiso para ver la actividad' using errcode = '42501';
  end if;
  return query
    select lower(u.email), u.raw_app_meta_data->>'nombre', u.raw_app_meta_data->>'rol',
           u.raw_app_meta_data->'grupos', u.raw_app_meta_data->'herramientas',
           u.created_at, u.last_sign_in_at
    from auth.users u
    order by lower(u.email);
end $$;
revoke all on function public.actividad_cuentas() from public, anon;
grant execute on function public.actividad_cuentas() to authenticated;


-- ── Mantenimiento (opcional) ───────────────────────────────────────────────
-- Borrar lo anterior a 2 años:
--   delete from admin.actividad where ts < now() - interval '2 years';
-- Dar acceso al reporte a alguien:
--   insert into admin.lectores_actividad (email) values ('persona@construirsa.com') on conflict do nothing;
-- Control rápido:
--   select herramienta, evento, count(*) from admin.actividad
--   where ts > now() - interval '7 days' group by 1, 2 order by 1, 2;
