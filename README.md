# Herramientas · Grupo ECIPSA

Hall con ingreso único a las herramientas del equipo. Publicado en **https://mmmsa221.github.io/**

Cada persona entra una sola vez con su mail y ve **solo las herramientas de sus grupos**.

## Mapa de repositorios

Todo se publica con GitHub Pages bajo el mismo dominio, así que todas las páginas comparten la sesión.

| Herramienta | Código de permiso | Repositorio | Dirección publicada |
|---|---|---|---|
| Hall (este repo) | — | [mmmsa221/mmmsa221.github.io](https://github.com/mmmsa221/mmmsa221.github.io) | https://mmmsa221.github.io/ |
| Análisis de Cabida | `cabida` | [mmmsa221/AnalisisCabida](https://github.com/mmmsa221/AnalisisCabida) | https://mmmsa221.github.io/AnalisisCabida/ |
| Simulación de Plan de Inversión | `simulador` | este repo, carpeta `simulador/` | https://mmmsa221.github.io/simulador/ |
| Licitaciones | `licitaciones` | este repo, carpeta `licitaciones/` | https://mmmsa221.github.io/licitaciones/ |
| Entregas de viviendas Natania | `entregas` | este repo, carpeta `entregas/` | https://mmmsa221.github.io/entregas/ |
| Comparador de Plan de Inversión | `comparador` | este repo, carpeta `comparador/` | https://mmmsa221.github.io/comparador/ |
| Seguimiento de Pipelines | `seguimiento` | este repo, carpeta `seguimiento/` | https://mmmsa221.github.io/seguimiento/ |
| Tablero de Loteos Natania 360 | `loteos` | [mmmsa221/Ecipsa-Loteos](https://github.com/mmmsa221/Ecipsa-Loteos) | https://mmmsa221.github.io/Ecipsa-Loteos/ (tiene su propio ingreso) |

## Cómo trabajar en los repos

- **Desde GitHub:** entrar con la cuenta `mmmsa221` (o una con permiso de escritura) y editar o subir archivos ("Add file → Upload files"). Al guardar en `main`, el sitio se actualiza solo en 1 o 2 minutos.
- **Desde una computadora:** `git clone https://github.com/mmmsa221/mmmsa221.github.io` (o `.../AnalisisCabida`), cambiar, `git push` a `main`.
- **Desde Claude:** el proyecto "Centro de Mando Planificación" tiene el inventario del hall. Pedile a Claude que conecte el repo (`mmmsa221/mmmsa221.github.io` o `mmmsa221/AnalisisCabida`) con permiso de escritura.
- Los repos son **públicos**: nunca subir mails, contraseñas ni la clave `service_role` de Supabase.

## Archivos de este repo

| Archivo | Qué es |
|---|---|
| `index.html` | Login, recuperación y cambio de contraseña, y las tarjetas (lista `HERRAMIENTAS`). |
| `sesion.js` | Sesión compartida. Cada herramienta lo incluye y llama a `ECI.exigir('<código>')`. |
| `eci.css` | Sistema visual común (barra, láminas, campos, botones). |
| `sql/010_grupos.sql` | Grupos de acceso en Supabase (quién ve qué). |
| `sql/020_entregas.sql` | Alta de la herramienta Entregas para los grupos `produccion` y `comercial`. |
| `sql/030_comparador.sql` | Alta del Comparador de Plan de Inversión para los grupos `produccion` y `proyeccion`. |
| `sql/031_comparador_base.sql` | Bucket privado `comparador` en Supabase Storage: guarda el último Excel base para que el comparador abra con datos. |
| `sql/040_seguimiento.sql` | Alta de Seguimiento de Pipelines para el grupo `produccion` y su bucket privado `seguimiento`. |
| `sql/041_seguimiento_edicion.sql` | Cambios de nivel, motivos y líneas base de Seguimiento. Escriben solo los editores habilitados. |
| `sql/042_seguimiento_robot.sql` | Permite que la cuenta robot reemplace solo los archivos de Seguimiento, para la carga automática de los lunes. |
| `comparador/` | Comparador de versiones del plan de inversión (hoja ReportePlanInversion). No guarda datos en el repo: el Excel se carga en el navegador o se lee de SharePoint. |
| `docs/COMPARADOR.md` | Cómo se usa el comparador y cómo activar la lectura directa desde SharePoint. |
| `seguimiento/` | Cambios de fechas entre fotos de Pipeline. Consulta para el grupo; los editores habilitados cambian niveles, cargan motivos y guardan líneas base. Los datos (6 archivos `.json`) se cargan en el bucket privado `seguimiento`, nunca en este repo. |
| `entregas/` | Tablero de entregas de viviendas Natania: calendario, reporte por emprendimiento y año, y cambios entre cortes. |
| `entregas/historial/` | Un archivo por export de Dynamics (`AAAA-MM-DD.json`) e `index.json` con la lista de cortes y su resumen. |
| `docs/ACCESOS.md` | Cómo dar de alta personas, armar grupos y sumar herramientas. |

### Actualizar Entregas de viviendas (mensual o trimestral)

1. Bajar de Dynamics el export "Stock Productos NATANIA y MA" (.xlsx), con la fecha en el nombre (`dd-mm-aaaa` o `dd_mm_aaaa`).
2. `python entregas/actualizar_datos.py "Stock_Productos_NATANIA_Y_MA_dd-mm-aaaa.xlsx"` (o pasarle el Excel a Claude). Si el nombre no trae la fecha: `--corte AAAA-MM-DD`.
3. Subir a `main` el archivo nuevo de `entregas/historial/` y el `index.json` actualizado.

Cada carga queda como un **corte**: los anteriores no se borran y son la base de la pestaña "Cambios entre cortes". Cargar de nuevo la misma fecha reemplaza ese corte.

Los archivos de `entregas/historial/` están en un repo público: cualquiera con el link directo los puede bajar.
