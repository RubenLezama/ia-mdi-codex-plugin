# IA MDI para Qwen Code

Extensión oficial IA MDI para Qwen Code (Agent Plugins v1). Incluye las 6 skills de IA MDI. Los servidores MCP remotos se configuran en `~/.qwen/settings.json` con `platforms/qwen/settings.example.json`.

## Instalación

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
qwen extensions install "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-qwen"
```

Configura `IA_MDI_TOKEN` desde `ia-mdi-token.txt` y genera `~/.qwen/settings.json` como se indica en `platforms/qwen/README.md`.

## Verificar

Abre Qwen Code, ejecuta `/mcp` y pide:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```
