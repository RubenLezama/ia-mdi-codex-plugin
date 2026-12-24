# Perplexity

Perplexity Computer acepta plugins con formato Claude/Codex/Agent Plugins. El paquete `plugins/ia-mdi-agent` contiene las skills; los conectores MCP se añaden con autenticación **API Key** (bearer), porque Perplexity ignora servidores con cabeceras fijas o tokens en plugins.

## 1. Instalar skills

Desde **Plugins → Add custom → Upload plugin or skill**, subir un ZIP de `plugins/ia-mdi-agent`:

```bash
cd $HOME/ia-mdi-codex-plugin/plugins
zip -r /tmp/ia-mdi-agent.zip ia-mdi-agent
```

Si el repo fuese público, también se puede importar la URL de la carpeta `plugins/ia-mdi-agent` desde **Import plugin from GitHub**.

## 2. Añadir conectores MCP

Referencia de conectores y herramientas: `platforms/perplexity/connectors.json`.

En **Plugins → Add custom → Connector → Add MCP connector**, crear uno por endpoint con:

- **MCP server URL**: la URL de `connectors.json`
- **Transport**: Streamable HTTP
- **Authentication**: API Key → pegar el token personal `IA_MDI_TOKEN`

O desde Perplexity CLI:

```bash
perplexity computer connectors create "IA MDI ERP" \
  --url https://mcp-host.invalid:8447/erp/mcp \
  --transport streamable-http \
  --auth api-key
```

La CLI pide la API key sin mostrarla; pegar `IA_MDI_TOKEN`. Repetir para los 7 endpoints de `connectors.json`.

## Limitación de red

Los conectores remotos de Perplexity se ejecutan desde su nube y exigen HTTPS público. No alcanzan `mcp-host.invalid` (Tailscale privado) sin un túnel público o un endpoint expuesto con TLS. Si no hay túnel, Perplexity solo podrá usar las skills; para MCP completo con Tailscale usar un cliente local (Claude Code, Gemini CLI, Kimi Code, Qwen Code, Copilot local, Grok Build u OpenCode).
