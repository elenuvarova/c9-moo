#!/usr/bin/env bash
# Films one video take: HeroBot plays the night of seed <seed>, fast-forwarded in silence to
# <first frame>, then the game saves <frames> frames at 60 fps, 1920×1080, as
# lossless PNGs, and take.wav holds its sound effects (no music: the video
# carries one music track of its own).
#
# The game draws and saves its own frames (--grab) with its window minimised:
# macOS stops drawing a covered window, so Godot's movie writer would repeat
# stale frames unless the window sat on top of everything. The sound is mixed
# afterwards from the effects the game logged, with the same pitch and volume.
#
# Find seeds and frames first with tools/find_takes.gd.
# Usage: tools/record_take.sh <seed>[:reckless] <first frame> <frames> <out dir> [extra game args]
# (seed:reckless: RecklessBot plays and gets caught once, for the slipper;
#  seed:reckless@72: not before 72 s into the night, i.e. 04:00 of a 90 s night)
# Example: tools/record_take.sh 15 3120 600 "$HOME/Movies/Moo video/footage/catch"
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
SEED="${1:?seed}"; FIRST="${2:?first frame}"; BOT=""
case "$SEED" in *:reckless*) BOT=":${SEED#*:}"; SEED="${SEED%%:*}" ;; esac; FRAMES="${3:?frames}"; OUT="${4:?out dir}"
shift 4
# Only a folder that holds an earlier take and nothing else is emptied.
if [ -e "$OUT" ] && [ -n "$(find "$OUT" -mindepth 1 ! -name 'f[0-9]*.png' ! -name sounds.csv ! -name ufo.csv ! -name take.wav ! -name .DS_Store | head -1)" ]; then
	echo "$OUT holds something that is not a take: choose another folder" >&2
	exit 1
fi
rm -rf "$OUT"
mkdir -p "$OUT"
"$GODOT" --path . --resolution 1920x1080 --fixed-fps 60 --disable-vsync --quit-after "$FRAMES" \
	-- --take="$SEED:$FIRST$BOT" --no-music --grab="$OUT" "$@" 2>&1 \
	| grep -E "SCRIPT ERROR|^ERROR" | grep -v "resources still in use" || true
python3 tools/mix_take_sound.py "$OUT" "$FRAMES"
echo "$(ls "$OUT" | grep -c '\.png$') frames and take.wav in $OUT"
