# Registro de ingresos y uso

Página: **https://mmmsa221.github.io/actividad/** (el enlace "Actividad" aparece en el hall solo para quien puede verla).

## Qué se registra

| Evento | Cuándo |
|---|---|
| `ingreso` | Alguien entra al hall con mail y contraseña. |
| `visita` | Abre el hall con la sesión ya iniciada. |
| `abrir_herramienta` | Toca una tarjeta o un lote del plano en el hall. Para Loteos (login propio) es el único dato. |
| `abrir` | Una herramienta se carga y pasa el control de sesión (`ECI.exigir`). |
| `seccion` | Segundos de uso activo en una pestaña o sección. Se envía cada 2 minutos y al salir. |
| `salir` / `cambio_clave` | Cierra sesión o cambia la contraseña. |

- **Uso activo:** la pestaña está visible y hubo movimiento (mouse, teclado, scroll, toque) en los últimos 5 minutos.
- **Sección:** se detecta sola. Toma la pestaña marcada (`[role=tab][aria-selected=true]` o `nav [aria-current]`); si no hay pestañas, el último título `<h2>` que pasó por arriba de la pantalla. Una herramienta puede fijarla a mano con `ECI.seccion('Nombre')`.
- **Dispositivo:** se guarda el navegador (user agent) y el reporte lo muestra como Computadora / Celular / Tablet.
- El mail sale del token de la sesión: nadie puede registrar a nombre de otro.
- Si el registro falla, la herramienta funciona igual.

**Requisito para cada herramienta nueva:** incluir `/sesion.js` y llamar a `ECI.exigir('<código>')` (ver `ACCESOS.md`). Con eso queda registrada sin tocar nada más.

## Quién puede ver el reporte

Solo los mails cargados en `admin.lectores_actividad` (no se guardan en este repo, que es público). En el SQL Editor:

```sql
insert into admin.lectores_actividad (email) values ('persona@construirsa.com') on conflict do nothing;
delete from admin.lectores_actividad where email = 'persona@construirsa.com';
```

## Consultas útiles

```sql
-- Últimos 50 movimientos
select ts, email, herramienta, evento, seccion, segundos from admin.actividad order by ts desc limit 50;

-- Minutos por persona y herramienta, últimos 30 días
select email, herramienta, round(sum(segundos) / 60.0) as minutos
from admin.actividad where evento = 'seccion' and ts > now() - interval '30 days'
group by 1, 2 order by 3 desc;

-- Borrar lo anterior a 2 años
delete from admin.actividad where ts < now() - interval '2 years';
```
