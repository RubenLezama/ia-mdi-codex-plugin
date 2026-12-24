# Gemini CLI

Paquete: `plugins/ia-mdi-gemini`. Es una extensión nativa de Gemini CLI con `gemini-extension.json`, `GEMINI.md` y skills.

## Instalar

```bash
gemini extensions install $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-gemini
```

Configurar el token personal (se guarda como setting sensible):

```bash
gemini extensions config ia-mdi
```

Introduce `IA_MDI_TOKEN` cuando lo pida, o expórtalo en el entorno antes de arrancar Gemini CLI:

```bash
export IA_MDI_TOKEN="tu-token-personal"
```

Validar la extensión:

```bash
gemini extensions validate $HOME/ia-mdi-codex-plugin/plugins/ia-mdi-gemini
```

## Usar

Abrir Gemini CLI y comprobar servidores:

```text
/mcp
```

Probar:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

Requisitos: Tailscale conectado al tailnet de la empresa y `IA_MDI_TOKEN` configurado. La extensión conecta directamente los 7 servidores MCP por HTTPS a `mcp-host.invalid:8447`.

Nota: la app web Gemini no lee extensiones locales ni alcanza el host Tailscale privado; esta integración es para **Gemini CLI** en el equipo conectado al tailnet.
