#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "==> Checking shell template syntax"
zsh -n templates/shell/omp-overlays.zsh
if command -v fish >/dev/null 2>&1; then
  fish -n templates/shell/omp-overlays.fish
else
  echo "  skip fish -n (fish not installed)"
fi

echo "==> Checking JSON template"
python3 -m json.tool templates/mcp.json.example >/dev/null

echo "==> Checking launchd plist template"
if command -v plutil >/dev/null 2>&1; then
  plutil -lint templates/launchd/dev.omp.auth-broker.plist.example
else
  python3 -c 'import plistlib, pathlib; plistlib.loads(pathlib.Path("templates/launchd/dev.omp.auth-broker.plist.example").read_bytes())'
fi

echo "==> Checking YAML templates"
python3 - <<'PY'
from pathlib import Path

files = sorted(Path("templates").rglob("*.yml")) + sorted(Path("templates").rglob("*.yml.example"))
if not files:
    raise SystemExit("ERROR: No YAML templates found")

try:
    import yaml  # type: ignore
except ImportError:
    print("  PyYAML not installed; running structural sanity checks")
    for path in files:
        text = path.read_text(encoding="utf-8")
        if "\t" in text:
            raise SystemExit(f"ERROR: Tab indentation in {path}")
        if not text.strip():
            raise SystemExit(f"ERROR: Empty YAML file {path}")
        print(f"  ok {path}")
else:
    for path in files:
        data = yaml.safe_load(path.read_text(encoding="utf-8"))
        if not isinstance(data, dict) or not data:
            raise SystemExit(f"ERROR: Invalid YAML mapping in {path}")
        print(f"  ok {path}")
PY

echo "==> Scanning for private or legacy references"
if grep -rnE --exclude-dir=.git --exclude='validate.sh' \
  'xuwenrui|茶目|oh-my-memory|opencode-methodology|opencode-command-kit|opencode-skill-runtime|opencode-obsidian-wiki|opencode-writing-skills|agentctl|Muxy|volcengine-plan|/Users/' .; then
  echo "ERROR: Found forbidden private or legacy reference." >&2
  exit 1
fi

echo "==> All checks passed"
