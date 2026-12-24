# ChatGPT / Codex desktop

ChatGPT and Codex share the plugin directory. The `plugins/ia-mdi` package and the `.agents/plugins/marketplace.json` marketplace work for both Codex and ChatGPT desktop.

## Recommended user flow

1. In Impulsos ERP open **Trabajo → Tokens IA MDI**, generate a personal token and download `ia-mdi-token.txt`.
2. Ask Codex:

   ```text
   Install the IA MDI plugin from the Mar de Impulsos marketplace (GitHub repository
   RubenLezama/ia-mdi-codex-plugin) and configure my personal token from the
   ia-mdi-token file I downloaded. Do not print the token and verify with mdi_fixture.
   ```

   Codex can run the release installer with the downloaded token file:

   ```bash
   curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/releases/latest/download/install-codex.sh -o /tmp/install-codex.sh
   bash /tmp/install-codex.sh --token-file "$HOME/Downloads/ia-mdi-token.txt"
   ```

   On Windows PowerShell:

   ```powershell
   Invoke-WebRequest -Uri "https://github.com/RubenLezama/ia-mdi-codex-plugin/releases/latest/download/install-codex.ps1" -OutFile "$env:TEMP\install-codex.ps1"
   powershell -ExecutionPolicy Bypass -File "$env:TEMP\install-codex.ps1" -TokenFile "$env:USERPROFILE\Downloads\ia-mdi-token.txt"
   ```

3. Restart ChatGPT desktop / Codex and verify:

   ```text
   Call confirmar_fixture from mdi_fixture with valor sentinela-mdi and show me the receipt.
   ```

The installer adds the marketplace, installs `ia-mdi@mar-de-impulsos`, validates the token against `mdi_fixture`, stores it with `600` permissions and sets `IA_MDI_TOKEN` for the desktop app and shell. It never prints the token.

## Manual installation (developers)

```bash
codex plugin marketplace add RubenLezama/ia-mdi-codex-plugin --ref main
codex plugin add ia-mdi@mar-de-impulsos
```

In the ChatGPT desktop / Codex app: **Plugins** → install `IA MDI` from the local marketplace or from GitHub (`RubenLezama/ia-mdi-codex-plugin`). MCP tools use the local token and reach `mcp-host.invalid` while Tailscale is connected.

> If the GitHub repository is private, the user's GitHub account or Codex client must have access to it, or the release installer asset can be distributed internally.
