#!/usr/bin/env bash
set -euo pipefail

# Find the newly created target user (UID >= 1000, excluding nobody)
TARGET_USER=$(awk -F: '$3 >= 1000 && $3 < 60000 {print $1; exit}' /etc/passwd)
TARGET_HOME="/home/${TARGET_USER}"

if [ -n "$TARGET_USER" ] && [ -d "$TARGET_HOME" ]; then
    # Sync /etc/skel in case any files were missed, fix ownership, and re-run user tweaks
    cp -rn /etc/skel/. "$TARGET_HOME/"
    chown -R "${TARGET_USER}:${TARGET_USER}" "$TARGET_HOME"

    # Re-apply ArchEclipse defaults & tweaks for the target user's HOME
    su - "$TARGET_USER" -c 'python3 -c "
import sys
sys.path.insert(0, \"$HOME/.config/hypr/maintenance\")
import importlib
for m, f in [(\"components.defaults\", \"apply_defaults\"), (\"components.tweaks\", \"apply_tweaks\")]:
    getattr(importlib.import_module(m), f)()
"' || true
fi
