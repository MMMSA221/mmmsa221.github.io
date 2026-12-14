# Comparador de Plan de Inversión

Página: https://mmmsa221.github.io/comparador/ · Código de permiso: `comparador` (ver `sql/030_comparador.sql`).

Compara dos versiones del plan de inversión (columna "Mes de Analisis" de la hoja `ReportePlanInversion`) y muestra las líneas que se postergan, adelantan, cambian de monto, se redistribuyen, aparecen o se eliminan. Tiene dos gráficos: "Dónde están los cambios" (agrupado por obra, área, provincia, tipo de gasto, cuenta o tipo de cambio; se toca una barra para filtrar) y la curva mensual anterior vs. nueva con la diferencia de cada mes. Si el libro trae la hoja `CAC`, avisa cuando las versiones están a distinto CAC y ofrece ajustar la anterior.

## De dónde salen los datos

El Excel fuente es `Indices CAC.xlsx`, en SharePoint › Sistemas › Documentos compartidos › DESARROLLO › Analitica Avanzada › 2025 › Tablero Planificación Producción.

- **Fuente oficial, siempre:** `Indices CAC.xlsx`, hoja `ReportePlanInversion`. Si alguien carga otro archivo, la página avisa que puede no estar al día.
- **Base compartida:** cuando alguien con permiso carga `Indices CAC.xlsx`, la página lo guarda en un bucket privado de Supabase Storage (`comparador`, ver `sql/031_comparador_base.sql`) y desde ahí lo abren todos los demás. Solo lo pueden leer o reemplazar usuarios logueados con el permiso `comparador`. Un archivo con otro nombre se muestra pero no se guarda como base.
- **Lectura directa desde SharePoint:** el código ya está listo y queda apagado hasta completar `MS.tenantId` y `MS.clientId` en `comparador/index.html`. Cada persona ingresa con su cuenta de Microsoft y la página lee el archivo con sus propios permisos: quien no tiene acceso a la carpeta de Sistemas no ve nada.

**El repo es público:** nunca subir el Excel ni datos del plan a este repo.

## Activar la lectura desde SharePoint (lo hace Tecnología)

1. En Entra ID (Azure AD) → Registros de aplicaciones → Nuevo registro: "Herramientas ECIPSA (GitHub Pages)", solo cuentas de la organización.
2. Autenticación → Agregar plataforma → **Aplicación de página única (SPA)** → URI de redirección `https://mmmsa221.github.io/comparador/`.
3. Permisos de API → Microsoft Graph → Delegados → `Files.Read.All` (y `User.Read`, que viene por defecto) → Conceder consentimiento de administrador.
4. Copiar el **Id. de directorio (tenant)** y el **Id. de aplicación (cliente)** en `MS.tenantId` y `MS.clientId` dentro de `comparador/index.html`. No son secretos: no hace falta ningún secreto de cliente.

Si el Excel se reemplaza por un archivo nuevo (no por una versión nueva del mismo), hay que actualizar `MS.driveId` y `MS.itemId`. Renombrarlo o moverlo dentro del mismo sitio no lo rompe.

## Copia en Claude

Hay una versión como artefacto de Claude que lee SharePoint con el conector Microsoft 365, sin registro de app: https://claude.ai/artifact/Uoa8mCHm3dApjrGr815Bn6 (privada de su autor hasta que la comparta).

## Revisión diaria

De lunes a viernes a las 8 AM (Buenos Aires), una tarea programada en Claude lee el Excel oficial con el conector Microsoft 365, compara las dos versiones más recientes y deja un resumen en el proyecto de Claude "Comparador de Planes de Inversión". No escribe nada en este repo.
