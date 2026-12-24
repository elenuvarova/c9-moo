#!/usr/bin/env bash
# Export release builds into build/. Usage: tools/export.sh [web|macos|windows|all]
# A build that is not whole and new fails here: the last output is deleted first, every script
# must compile, and the pack must hold nothing but the game.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
WHICH="${1:-all}"

export_one() { # preset name, output path
	mkdir -p "$(dirname "$2")"
	touch build/.gdignore # keep Godot from importing exported files as project assets
	local log
	log="$(mktemp)"
	local code=0
	"$GODOT" --headless --path . --export-release "$1" "$2" 2>&1 | tee "$log" || code=$?
	# An export that broke off must not leave half a file that looks like a build.
	if [ "$code" -ne 0 ]; then rm -f "$log" "$2"; echo "export failed: $1 stopped with code $code" >&2; exit 1; fi
	# Godot can exit 0 after logging errors.
	if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$log"; then rm -f "$log" "$2"; echo "export failed: $1 has script errors" >&2; exit 1; fi
	rm -f "$log"
	[ -s "$2" ] || { echo "export failed: $2 is missing" >&2; exit 1; }
	# Tests, tools, docs or a picture from a folder git ignores must not travel with the game.
	local pack="$2"
	case "$2" in *.html) pack="${2%.html}.pck" ;; esac
	python3 tools/pck_list.py "$pack" --check || { rm -f "$2" "$pack"; echo "export failed: $1 carries more than the game" >&2; exit 1; }
	place_notices "$2"
	echo "exported $1 -> $2"
}

# Godot's MIT licence and the font licences must travel with every copy: NOTICES.txt goes beside
# each build (into Moo.zip for macOS) as well as inside the .pck.
place_notices() { # output path
	case "$1" in
		*.zip) zip -q -j "$1" NOTICES.txt ;;
		*) cp NOTICES.txt "$(dirname "$1")/NOTICES.txt" ;;
	esac
	# The .exe never travels alone: this zip is the file to hand out.
	case "$1" in *.exe) rm -f "${1%.exe}-windows.zip" && zip -q -j "${1%.exe}-windows.zip" "$1" NOTICES.txt ;; esac
}

case "$WHICH" in web|macos|windows|all) ;; *) echo "usage: tools/export.sh [web|macos|windows|all]" >&2; exit 2 ;; esac

# A failed export must not pass off the last one as new: everything asked for goes first.
case "$WHICH" in web|all) rm -f build/web/index.* ;; esac
case "$WHICH" in macos|all) rm -f build/macos/Moo.zip ;; esac
case "$WHICH" in windows|all) rm -f build/windows/Moo.exe build/windows/Moo-windows.zip ;; esac

# Godot stores a script that does not compile without a word, so ask before exporting.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s tools/check_scripts.gd || { echo "export failed: a script or scene does not load" >&2; exit 1; }

# NOTICES.txt is generated from the engine that exports, so it names that exact Godot version.
"$GODOT" --headless --path . -s tools/make_notices.gd

# The web loading screen inlines the game's fonts and sprites; rebuild it so it never drifts.
case "$WHICH" in web|all) python3 tools/make_web_shell.py ;; esac

# Which commit a booth runs: the operator menu shows build.txt (not in git; inside every .pck).
# Written last, so anything the steps above regenerated shows as -dirty. Untracked files count.
echo "$(git rev-parse --short HEAD)$([ -z "$(git status --porcelain)" ] || echo -dirty) $(date +%Y-%m-%d)" > build.txt
# The stamp leaves the project folder with this run: left there, a later export from the Godot
# editor would pack it and name a commit it was not built from. It stays beside the builds.
trap 'if [ $? -eq 0 ]; then mkdir -p build && mv -f build.txt build/build.txt; else rm -f build.txt; fi' EXIT

case "$WHICH" in
	web) export_one "Web" build/web/index.html ;;
	macos) export_one "macOS" build/macos/Moo.zip ;;
	windows) export_one "Windows" build/windows/Moo.exe ;;
	all)
		export_one "Web" build/web/index.html
		export_one "macOS" build/macos/Moo.zip
		export_one "Windows" build/windows/Moo.exe
		;;
esac
