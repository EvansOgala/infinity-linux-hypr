#!/usr/bin/env bash
set -euo pipefail

TARGET_USER=$(awk -F: '$3 >= 1000 && $3 < 60000 {print $1; exit}' /etc/passwd)
if [[ -z "$TARGET_USER" ]]; then
    echo "Could not find a Calamares-created target user." >&2
    exit 1
fi

TARGET_HOME="/home/${TARGET_USER}"
if [[ ! -d "$TARGET_HOME" ]]; then
    echo "Target user's home directory does not exist: $TARGET_HOME" >&2
    exit 1
fi

cp -rn /etc/skel/. "$TARGET_HOME/"
chown -R "${TARGET_USER}:${TARGET_USER}" "$TARGET_HOME"
echo "Applied the staged ArchEclipse configuration for $TARGET_USER."
