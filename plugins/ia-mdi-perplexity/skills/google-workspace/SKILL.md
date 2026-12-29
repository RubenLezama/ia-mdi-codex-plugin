---
name: google-workspace
description: Consulta en solo lectura Drive corporativo, Gmail compartido de Logística, el Manual Maestro y próximos eventos usando la herramienta consultar_google.
---

# Google Workspace

Usa `mdi_google` con la herramienta `consultar_google`. Todas sus acciones son de solo lectura.

## Acciones

- `manual_buscar`: busca en el Manual Maestro la normativa vigente (responsables, Subcontratas, Plataformas, procedimientos). Pasa la pregunta en `consulta`. Cita el enlace y el bloque devueltos.
- `drive_listar`: lista el contenido de la carpeta corporativa autorizada. Usa `id` para entrar en una subcarpeta y `consulta` para filtrar por nombre.
- `drive_leer`: lee un documento de Drive o archivo de texto apuntado por `id` (obtenido con `drive_listar`).
- `gmail_buscar`: busca correos del buzón compartido con sintaxis de Gmail en `consulta`; usa `pagina` (1-50) para navegar los resultados.
- `gmail_contar_hoy`: devuelve el total exacto de mensajes recibidos hoy en Europe/Madrid (excluye enviados, spam y papelera).
- `gmail_leer`: lee un mensaje concreto por `id` (obtenido con `gmail_buscar`).
- `calendar_proximos`: muestra los próximos eventos de la agenda asignada; `dias` entre 1 y 30.

## Reglas

- No inventes contenidos de Drive, Gmail ni del Manual: si una acción devuelve error, informa del error.
- Cita siempre el enlace o identificador de la fuente cuando resumas documentos o correos.
- No incluyas credenciales ni datos internos innecesarios en la respuesta.
