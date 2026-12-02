#!/usr/bin/env bash
set -euo pipefail

# An explicit GMAB_BIN selects that installation (useful with pipx). Otherwise
# prefer the project virtualenv, then fall back to gmab found on PATH.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ -n "${GMAB_BIN:-}" ]]; then
    if [[ ! -x "$GMAB_BIN" ]]; then
        echo "Error: GMAB_BIN is not an executable gmab command: $GMAB_BIN" >&2
        exit 1
    fi
    SELECTED_GMAB_BIN="$GMAB_BIN"
elif [[ -x "$SCRIPT_DIR/.venv/bin/python" ]]; then
    PYTHON="$SCRIPT_DIR/.venv/bin/python"
else
    SELECTED_GMAB_BIN="$(command -v gmab || true)"
    if [[ -z "$SELECTED_GMAB_BIN" ]]; then
        echo "Error: gmab was not found (set GMAB_BIN, install gmab on PATH, or provide .venv/bin/python)." >&2
        exit 1
    fi
fi

if [[ -n "${SELECTED_GMAB_BIN:-}" ]]; then
    SHEBANG="$(head -n 1 "$SELECTED_GMAB_BIN")"
    PYTHON="${SHEBANG#\#!}"
    if [[ ! -x "$PYTHON" ]]; then
        echo "Error: Python interpreter from gmab shebang is not executable: $PYTHON" >&2
        exit 1
    fi
fi

if ! MODULE_FILE="$($PYTHON -c 'import gmab.providers.hetzner as m; print(m.__file__)' 2>/dev/null)"; then
    echo "Error: Could not import gmab with $PYTHON. Activate its environment or install gmab there." >&2
    exit 1
fi

# Update only the region lookup in HetznerProvider.list_instances. Preserve a
# timestamped backup before changing anything, and do nothing if already fixed.
BACKUP="${MODULE_FILE}.bak.$(date +%Y%m%d-%H%M%S)"
if ! "$PYTHON" - "$MODULE_FILE" "$BACKUP" <<'PY'
from pathlib import Path
import shutil
import sys

module = Path(sys.argv[1])
backup = Path(sys.argv[2])
text = module.read_text()
old = '                    "region": server["datacenter"]["location"]["name"],' 
new = '''                    "region": (
                        server.get("location", {}).get("name")
                        or server.get("datacenter", {}).get("location", {}).get("name", "unknown")
                    ),'''

if new in text:
    print("Hetzner region lookup is already patched; no changes made.")
elif old in text:
    shutil.copy2(module, backup)
    module.write_text(text.replace(old, new, 1))
    print(f"Patched: {module}")
    print(f"Backup:  {backup}")
else:
    print(f"Error: expected region lookup was not found in {module}; file left unchanged.", file=sys.stderr)
    sys.exit(1)
PY
then
    exit 1
fi

if ! "$PYTHON" -m py_compile "$MODULE_FILE"; then
    echo "Syntax check failed; restoring the backup." >&2
    if [[ -f "$BACKUP" ]]; then
        cp -p -- "$BACKUP" "$MODULE_FILE"
    fi
    exit 1
fi

echo "Syntax check passed. Try: gmab list -p hetzner"
