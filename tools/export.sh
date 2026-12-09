#!/usr/bin/env bash
# Export release builds into build/. Usage: tools/export.sh [web|macos|windows|all]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
WHICH="${1:-all}"

export_one() { # preset name, output path
	mkdir -p "$(dirname "$2")"
	touch build/.gdignore # keep Godot from importing exported files as project assets
	"$GODOT" --headless --path . --export-release "$1" "$2"
	[ -s "$2" ] || { echo "export failed: $2 is missing" >&2; exit 1; }
	echo "exported $1 -> $2"
}

# The web loading screen inlines the game's fonts and sprites; rebuild it so it never drifts.
case "$WHICH" in web|all) [ -f tools/make_web_shell.py ] && python3 tools/make_web_shell.py || true ;; esac

case "$WHICH" in
	web) export_one "Web" build/web/index.html ;;
	macos) export_one "macOS" build/macos/Moo.zip ;;
	windows) export_one "Windows" build/windows/Moo.exe ;;
	all)
		export_one "Web" build/web/index.html
		export_one "macOS" build/macos/Moo.zip
		export_one "Windows" build/windows/Moo.exe
		;;
	*) echo "usage: tools/export.sh [web|macos|windows|all]" >&2; exit 2 ;;
esac
