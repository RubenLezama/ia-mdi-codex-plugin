# OpenCode

OpenCode soporta MCP remoto por `opencode.json`/`opencode.jsonc` con sustitución `{env:NAME}` y skills en `~/.config/opencode/skills` o `.opencode/skills`.

## 1. Instalar skills

```bash
mkdir -p ~/.config/opencode/skills
cp -R $HOME/ia-mdi-codex-plugin/plugins/ia-mdi/skills/* ~/.config/opencode/skills/
```

También se puede añadir la ruta absoluta a `plugins/ia-mdi/skills` en el array `"skills"` de tu `opencode.json`.

## 2. Configurar MCP

Copia `platforms/opencode/opencode.json` a la config global `~/.config/opencode/opencode.json` o fusiónalo con tu configuración existente:

```bash
mkdir -p ~/.config/opencode
cp $HOME/ia-mdi-codex-plugin/platforms/opencode/opencode.json ~/.config/opencode/opencode.json
export IA_MDI_TOKEN="tu-token-personal"
```

La configuración usa estructura V2 `mcp.servers`, `oauth: false`, `protocol: "legacy"` y cabecera `Authorization: Bearer {env:IA_MDI_TOKEN}`. El token se lee del entorno; no está en el archivo.

Comprobar:

```bash
opencode mcp list
```

Probar en OpenCode:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

Requisitos: Tailscale conectado al tailnet de la empresa y `IA_MDI_TOKEN` exportado en el entorno donde arranca OpenCode.
