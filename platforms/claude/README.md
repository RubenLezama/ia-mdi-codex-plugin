# Claude

Paquete: `plugins/ia-mdi-claude`. Incluye manifiesto `.claude-plugin/plugin.json`, servidores MCP en `.mcp.json` con `${user_config.api_token}` y las skills.

## Claude Code

Instalar desde el marketplace local:

```bash
claude plugin marketplace add $HOME/ia-mdi-codex-plugin
claude plugin install ia-mdi@mar-de-impulsos
```

Al activar el plugin, Claude Code pide el **IA MDI token** (configuración sensible `api_token`). También se puede probar sin instalar:

```bash
claude --plugin-dir $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-claude
```

Requisitos: Tailscale conectado al tailnet de la empresa y token personal emitido por el administrador.

Probar en Claude Code:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

Comprobar conexión:

```bash
claude mcp list
```

## claude.ai / Claude Desktop

Se puede subir `plugins/ia-mdi-claude` como ZIP desde **Customize → Plugins → Add → Upload plugin**. Las skills se cargan, pero los conectores MCP de claude.ai/Desktop se ejecutan desde la infraestructura de Anthropic: necesitan endpoint público y autenticación compatible (OAuth o cabecera estática configurada en el conector). El host Tailscale privado no es alcanzable desde la nube sin túnel.

Para uso completo con Tailscale y `IA_MDI_TOKEN`, usar **Claude Code** en el equipo conectado al tailnet.
