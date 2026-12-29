#!/usr/bin/env python3
"""Sync shared skills and logo assets into platform plugin packages."""

from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[1]
SOURCE_SKILLS = ROOT / "plugins" / "ia-mdi" / "skills"
SOURCE_LOGO = ROOT / "plugins" / "ia-mdi" / "assets" / "marca.png"

TARGETS = [
    ROOT / "plugins" / "ia-mdi-claude",
    ROOT / "plugins" / "ia-mdi-gemini",
    ROOT / "plugins" / "ia-mdi-kimi",
    ROOT / "plugins" / "ia-mdi-grok",
    ROOT / "plugins" / "ia-mdi-agent",
    ROOT / "plugins" / "ia-mdi-deepseek",
    ROOT / "plugins" / "ia-mdi-qwen",
    ROOT / "plugins" / "ia-mdi-copilot",
    ROOT / "plugins" / "ia-mdi-perplexity",
    ROOT / "plugins" / "ia-mdi-cursor",
    ROOT / "plugins" / "ia-mdi-antigravity",
    ROOT / "plugins" / "ia-mdi-opencode",
]

for target in TARGETS:
    shutil.copytree(SOURCE_SKILLS, target / "skills", dirs_exist_ok=True)
    assets_dir = target / "assets"
    assets_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(SOURCE_LOGO, assets_dir / SOURCE_LOGO.name)
    print(f"synced skills -> {target}")
