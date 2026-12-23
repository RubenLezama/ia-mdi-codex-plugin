---
name: calendario-correo
description: Gestiona el calendario asignado y el envío o respuesta de correo de Logística con confirmación explícita, idempotencia y verificación de comprobantes.
---

# Calendario y correo

## Calendario (`mdi_calendar`)

1. Empieza con `calendarios_listar` para conocer nombres e IDs reales de las agendas. No inventes el calendario.
2. Si el usuario no indica agenda y hay varias, pregunta cuál usar. No deduzcas la persona por el nombre del perfil.
3. Usa `calendario_eventos` para consultar disponibilidad en un intervalo `inicio`/`fin` con offset de Europe/Madrid.
4. Solo crea eventos con `calendario_crear_evento` cuando el usuario lo pida explícitamente y haya confirmado agenda, título, inicio, fin y participantes implicados. Usa una `clave_operacion` estable (misma clave si reintentas el mismo encargo; no la cambies para sortear un error).
5. No uses `calendario_preferido` salvo que el usuario pida recordar una agenda.
6. Confirma el resultado con el recibo exacto (id, calendario, enlace). Nunca afirmes que se creó sin comprobante.

## Correo (`mdi_mail`)

1. No envíes correos por iniciativa propia. Requiere petición explícita del usuario y confirmación del destinatario, asunto y texto.
2. Para responder a un mensaje existente usa `responder_correo` con `id_mensaje` obtenido con `mdi_google`; para un correo nuevo usa `enviar_correo`.
3. Usa una `clave_envio` estable y única por mensaje. Si reintentas el mismo envío, reutiliza la misma clave.
4. Los adjuntos en `adjuntos` son rutas absolutas dentro de `Documents` del perfil en el servidor, no rutas locales del ordenador del usuario. Si no existe el archivo en el servidor, no inventes la ruta: envía sin adjunto o avisa de la limitación.
5. El remitente, los destinatarios autorizados y la firma los aplica el servidor. Informa del comprobante exacto (estado, destinatario, asunto, id).
6. Si la herramienta devuelve un estado incierto, no repitas el envío con otra clave: informa de que hay que verificar el estado.
