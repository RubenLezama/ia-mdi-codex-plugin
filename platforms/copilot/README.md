# GitHub Copilot (VS Code / Copilot CLI)

Soporte para el **Copilot harness** de VS Code y **GitHub Copilot CLI** local, que pueden alcanzar `https://mcp.ideidev.com` y leer `IA_MDI_TOKEN`.

No confundir con Microsoft 365 Copilot / Copilot cloud: esos servicios no ejecutan configuración local ni leen `IA_MDI_TOKEN`.

## 1. Skills

Instala el paquete Agent Plugins `plugins/ia-mdi-copilot` como plugin local:

- **VS Code**: **Chat: Open Customizations** → **Plugins** → añadir plugin desde carpeta local → seleccionar `$HOME/ia-mdi-codex-plugin/plugins/ia-mdi-copilot`.
- **Copilot CLI**: usar el comando de instalación de plugins de Copilot CLI apuntando a esa carpeta local, o copiar las skills a `.github/skills/`.

Contenido de skills: `ia-mdi`, `impulsoerp`, `google-workspace`, `calendario-correo`, `archivos-navegador`, `comprobar-ia-mdi`.

## 2. MCP

Copia la configuración portable y exporta el token:

```bash
mkdir -p ~/.copilot
cp $HOME/ia-mdi-codex-plugin/platforms/copilot/mcp-config.json ~/.copilot/mcp-config.json
export IA_MDI_TOKEN="tu-token-personal"
```

El archivo usa `${IA_MDI_TOKEN}` en la cabecera `Authorization`; no contiene el token. Es el formato portable `mcpServers` que leen VS Code Copilot harness y Copilot CLI (`~/.copilot/mcp-config.json` o `$COPILOT_HOME/mcp-config.json`).

Para usar solo en un proyecto, copia el mismo archivo como `.mcp.json` en la raíz del workspace o `.github/mcp.json` para compartirlo (sin token literal).

Comprobar:

```bash
copilot mcp list
```

En VS Code: **Chat: Open Customizations** → **MCP Servers** → revisar los servidores `mdi_*`.

Probar:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```
