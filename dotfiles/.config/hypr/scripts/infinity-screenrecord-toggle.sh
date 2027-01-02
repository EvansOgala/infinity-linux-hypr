#!/usr/bin/env bash
set -euo pipefail

recording_script="${HOME}/.config/hypr/scripts/screenrecord.sh"
pid_file="/tmp/screenrecord.pid"

if [[ -f "$pid_file" ]]; then
    pid="$(cat "$pid_file")"
    if kill -0 "$pid" 2>/dev/null; then
        "$recording_script" stop
        exit 0
    fi
    rm -f "$pid_file"
fi

if [[ "${1:-}" == "--area" ]]; then
    "$recording_script" start --area
else
    "$recording_script" start
fi
