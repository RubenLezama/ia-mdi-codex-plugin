# Qwen Code

Qwen Code carga paquetes **Agent Plugins v1**. El paquete `plugins/ia-mdi-agent` aporta las skills; los conectores MCP se configuran en `~/.qwen/settings.json`, porque Qwen no expande variables de entorno dentro de `headers` en `settings.json`.

## 1. Instalar skills

```bash
qwen extensions install $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-agent
```

## 2. Configurar MCP

Exporta el token y genera tu `~/.qwen/settings.json` a partir de la plantilla. Si ya tienes settings, mezcla solo `mcpServers`.

```bash
export IA_MDI_TOKEN="tu-token-personal"
mkdir -p ~/.qwen
jq --arg auth "Bearer $IA_MDI_TOKEN" \
  '.mcpServers |= with_entries(.value.headers.Authorization = $auth)' \
  $HOME/ia-mdi-codex-plugin/platforms/qwen/settings.example.json \
  > ~/.qwen/settings.json
```

El archivo resultante guarda el token en tu configuración local de usuario (no lo subas a Git).

También puedes configurar servidores uno a uno con `qwen mcp add --transport http ... --header "Authorization: Bearer $IA_MDI_TOKEN"`, pero la CLI guarda el valor literal en `~/.qwen/settings.json`.

## 3. Usar

Arranca Qwen Code y comprueba:

```text
/mcp
```

Probar:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

Requisitos: conexión a internet y `IA_MDI_TOKEN` configurado.
