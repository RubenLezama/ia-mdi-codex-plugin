# Grok Build

Soporte local para **Grok Build** (Agents Window y Terminal UI), que puede alcanzar `https://mcp.ideidev.com` y leer `IA_MDI_TOKEN`.

## Grok Build Agents Window

Paquete: `plugins/ia-mdi-grok`. Usa formato Grok Build Plugin (`.cursor-plugin/plugin.json`) con variable `IA_MDI_TOKEN` y MCP en `mcp.json`.

Instalación local de desarrollo:

```bash
mkdir -p ~/.cursor/plugins/local
cp -R $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-grok ~/.cursor/plugins/local/ia-mdi
```

Reiniciar Grok Build o ejecutar **Developer: Reload Window**. En **Customize → Plugins**, configurar la variable `IA_MDI_TOKEN` con el token personal y habilitar el plugin.

También hay marketplace en `.cursor-plugin/marketplace.json` para importar el repo como team marketplace.

## Grok Build Terminal UI

Añadir la configuración MCP a `~/.grok/config.toml` (o fusionar las tablas):

```bash
export IA_MDI_TOKEN="tu-token-personal"
cat $HOME/ia-mdi-codex-plugin/platforms/grok/config.toml >> ~/.grok/config.toml
mkdir -p ~/.grok/skills
cp -R $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-grok/skills/* ~/.grok/skills/
```

Comprobar y usar:

```bash
grok mcp list
```

Dentro de Grok TUI: `/mcps` muestra los servidores `mdi_*`, y las skills se pueden invocar como `/ia-mdi`, `/impulsoerp`, etc.

Probar:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

## Limitaciones

El endpoint HTTPS público `https://mcp.ideidev.com` está disponible para Grok Build local; para conectores cloud de xAI, verificar si admiten API key fija u OAuth.
