#!/usr/bin/env bash
# Build the installer scripts, plugin ZIP and SHA256SUMS for a GitHub release.
# Usage: scripts/build-release-assets.sh <tag> [output-dir]
set -euo pipefail

REF="${1:-$(date -u +%Y%m%d)}"
OUT="${2:-dist}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REF="$(printf '%s' "$REF" | tr -cd 'A-Za-z0-9._-')"
[ -n "$REF" ] || { echo "Invalid release tag." >&2; exit 1; }

mkdir -p "$OUT"
cp "$ROOT/scripts/install-codex.sh" "$OUT/install-codex.sh"
cp "$ROOT/scripts/install-codex.ps1" "$OUT/install-codex.ps1"
chmod +x "$OUT/install-codex.sh"
(
  cd "$ROOT"
  zip -qr "$OUT/ia-mdi-codex-plugin-${REF}.zip" . -x ".git/*" ".github/*" "dist/*"
)
(
  cd "$OUT"
  sha256sum install-codex.sh install-codex.ps1 "ia-mdi-codex-plugin-${REF}.zip" > SHA256SUMS
)

echo "Release assets written to $OUT:"
ls -lh "$OUT"
echo
echo "Upload to GitHub with:"
echo "  gh release upload ${REF} $OUT/* --clobber"
