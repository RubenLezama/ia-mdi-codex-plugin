---
name: comprobar-ia-mdi
description: Verifica la instalación del plugin IA MDI llamando al servidor MCP remoto de comprobación y muestra el comprobante recibido.
---

# Comprobar IA MDI

Llama a `confirmar_fixture` del servidor MCP `mdi_fixture` con `valor` igual a `sentinela-mdi`. Muestra el comprobante exacto que devuelve la herramienta.

Si la herramienta no está disponible, devuelve `unauthorized` o da un error de conexión:

- No reconstruyas el comprobante.
- Indica que hay que comprobar la conexión a internet, que el endpoint `https://mcp.ideidev.com` responde, que la variable o configuración `IA_MDI_TOKEN` contiene el token personal y que el cliente se reinició después de configurarla.
- Indica que el token personal se genera o revoca en Impulsos ERP → Trabajo → Extensiones IA MDI.
- No pidas el token en el chat.
