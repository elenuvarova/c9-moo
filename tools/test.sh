#!/usr/bin/env bash
# Run the GdUnit4 test suite headless. Usage: tools/test.sh [res://tests/path]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
TARGET="${1:-res://tests}"

# Rescan scripts so new class_name declarations resolve.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
# --remote-debug to a closed port stops Godot from dropping into its "debug>" prompt on a script error.
"$GODOT" --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a "$TARGET" -c --ignoreHeadlessMode
