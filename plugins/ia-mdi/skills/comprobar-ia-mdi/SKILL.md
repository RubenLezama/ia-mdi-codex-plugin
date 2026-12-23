---
name: comprobar-ia-mdi
description: Verifica la instalación del plugin IA MDI en Codex llamando al servidor MCP remoto de comprobación y muestra el comprobante recibido.
---

# Comprobar IA MDI

Llama a `confirmar_fixture` del servidor MCP `mdi_fixture` con `valor` igual a `sentinela-mdi`. Muestra el comprobante exacto que devuelve la herramienta.

Si la herramienta no está disponible, devuelve `unauthorized` o da un error de conexión:

- No reconstruyas el comprobante.
- Indica que hay que comprobar que Tailscale está conectado a la red de la empresa, que la variable de entorno `IA_MDI_TOKEN` contiene el token personal y que la app Codex se reinició después de configurarla.
- No pidas el token en el chat.
