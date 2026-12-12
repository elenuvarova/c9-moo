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
	place_notices "$2"
	echo "exported $1 -> $2"
}

# Godot's MIT licence and the font licences must travel with every copy: NOTICES.txt goes beside
# each build (into Moo.zip for macOS) as well as inside the .pck.
place_notices() { # output path
	case "$1" in
		*.zip) (cd "$(dirname "$1")" && cp "$OLDPWD/NOTICES.txt" . && zip -q "$(basename "$1")" NOTICES.txt && rm NOTICES.txt) ;;
		*) cp NOTICES.txt "$(dirname "$1")/NOTICES.txt" ;;
	esac
}

# Which commit a booth runs: the operator menu shows build.txt (not in git; inside every .pck).
echo "$(git rev-parse --short HEAD)$(git diff --quiet HEAD -- . ':!build.txt' || echo -dirty) $(date +%Y-%m-%d)" > build.txt

# NOTICES.txt is generated from the engine that exports, so it names that exact Godot version.
"$GODOT" --headless --path . -s tools/make_notices.gd

# The web loading screen inlines the game's fonts and sprites; rebuild it so it never drifts.
case "$WHICH" in web|all) python3 tools/make_web_shell.py ;; esac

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
