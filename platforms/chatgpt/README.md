# ChatGPT

ChatGPT y Codex comparten el directorio de plugins. El plugin `plugins/ia-mdi` y el marketplace `.agents/plugins/marketplace.json` ya sirven para Codex y para ChatGPT.

## ChatGPT desktop / Codex local

Usa el plugin existente `plugins/ia-mdi`. Requiere Tailscale conectado, `IA_MDI_TOKEN` en el entorno del proceso y reiniciar la app.

```bash
codex plugin marketplace add $HOME/ia-mdi-codex-plugin
codex plugin add ia-mdi@mar-de-impulsos
```

En la app ChatGPT desktop / Codex: **Plugins** → instalar `IA MDI` desde el marketplace local o desde GitHub. Las herramientas MCP usan el token local y llegan a `mcp-host.invalid` mientras el equipo esté en Tailscale.

## ChatGPT web

Los administradores de workspace pueden importar el marketplace desde GitHub:

`https://github.com/RubenLezama/ia-mdi-codex-plugin`

La importación usa `.agents/plugins/marketplace.json`; las skills se instalan en el workspace. El repositorio es privado, así que el admin necesita acceso GitHub.

Limitaciones importantes para MCP en ChatGPT web:

1. ChatGPT web ejecuta los conectores MCP desde su nube, no desde tu equipo. No puede alcanzar `mcp-host.invalid` (host privado de Tailscale) sin un túnel público o Secure MCP Tunnel.
2. Los conectores personalizados de ChatGPT no aceptan una API key fija aportada por el usuario (`IA_MDI_TOKEN`); necesitan OAuth o un endpoint público/túnel.
3. ChatGPT web puede usar las skills del plugin, pero para que las herramientas MCP funcionen el servidor debe ser alcanzable desde ChatGPT y exponer autenticación compatible (OAuth o túnel gestionado).

Para probar la conexión local completa, usar ChatGPT desktop / Codex o las plataformas locales (Claude Code, Gemini CLI, Kimi Code, Qwen Code, Copilot local, Grok Build, OpenCode).
