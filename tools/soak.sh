#!/usr/bin/env bash
# Soak test (T12): a bot plays many runs in a row, headless, and the node and
# object counts after the first and the last run must match.
# Usage: tools/soak.sh [runs]        fast mode, default 1000 runs
#        tools/soak.sh --hours N     normal speed for N hours, frame times logged
# Log: user://soak.log, or soak_hours.log for --hours
# (macOS: ~/Library/Application Support/Godot/app_userdata/Moo/)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
ARGS=(--runs=1000)
case "${1:-}" in
	"") ;;
	--hours) ARGS=(--hours="${2:?usage: tools/soak.sh --hours N}") ;;
	*[!0-9]*) echo "usage: tools/soak.sh [runs] | --hours N" >&2; exit 2 ;;
	*) ARGS=(--runs="$1") ;;
esac
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
set +e
"$GODOT" --headless --path . --remote-debug tcp://127.0.0.1:0 res://scenes/dev/soak.tscn -- "${ARGS[@]}" 2>&1 | grep -E "^(START|run=|RESULT)|SCRIPT ERROR|ERROR:" | grep -v "Remote Debugger\|remote port"
CODE=${PIPESTATUS[0]}
exit "$CODE"
