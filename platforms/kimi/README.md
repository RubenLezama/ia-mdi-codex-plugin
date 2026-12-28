# Kimi Code CLI

Paquete: `plugins/ia-mdi-kimi`. Es un plugin nativo de Kimi Code CLI con `kimi.plugin.json`, skills y MCP remoto con `bearerTokenEnvVar`.

## Instalar

Copia local:

```bash
kimi
```

Dentro de Kimi Code CLI:

```text
/plugins install $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-kimi
/reload
```

También se puede instalar desde GitHub si el repositorio es accesible:

```text
/plugins install https://github.com/RubenLezama/ia-mdi-codex-plugin/tree/main/plugins/ia-mdi-kimi
```

Configurar el token en el entorno antes de arrancar Kimi:

```bash
export IA_MDI_TOKEN="tu-token-personal"
```

Comprobar dentro de Kimi:

```text
/mcp
```

Probar:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

Requisitos: conexión a internet. El plugin usa `IA_MDI_TOKEN` para autenticar los 7 servidores MCP en `https://mcp.ideidev.com`.

La app web de Kimi no es Kimi Code CLI; esta integración cubre el cliente local Kimi Code CLI.
