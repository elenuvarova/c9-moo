#!/usr/bin/env bash
# Long unattended runs, headless.
# Usage: tools/soak.sh [runs]                     a bot plays fast, default 1000 nights; node and
#                                                 object counts must not grow
#        tools/soak.sh --hours N                  normal speed for N hours, frame times logged
#        tools/soak.sh --monkey [seeds] [cycles]  random senseless input, default 12 seeds × 30
#                                                 cycles, six at a time (JOBS=N); FIRST_SEED=N
#                                                 starts there
# Results: "RESULT clean", "RESULT leak", "RESULT broken" (a rule of the game, or a script error)
# or "RESULT frozen". A leak: after the warm-up (the first half of the runs), the lowest of the
# last three samples is still above the warm-up's peak.
# A watchdog kills a run that has printed nothing for too long and fails it: a frozen game would
# otherwise hang here for ever (Quack's did for 43 hours on 10 Dec 2026). STALL=<seconds> sets the
# silence allowed (default 600, 1800 with --hours, 120 with --monkey).
# Exit code: 0 clean, 1 a leak or a broken rule, 3 frozen. With --monkey the seeds run under xargs:
# any failed seed gives a non-zero code of xargs's own, so read each seed's RESULT line.
# Log (soak only; --monkey prints to the terminal): user://soak.log, or soak_hours.log for --hours
# (macOS: ~/Library/Application Support/Godot/app_userdata/Moo/)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"

usage() { echo "usage: tools/soak.sh [runs] | --hours N | --monkey [seeds] [cycles]" >&2; exit 2; }
is_number() { case "$1" in ""|*[!0-9]*) return 1 ;; esac; }

# guarded <seconds of silence allowed> <scene> <args...>: runs the scene, prints its results.
guarded() {
	local stall="$1" scene="$2" fifo pid line last="" code=0 errors=0
	shift 2
	fifo="$(mktemp -u)"
	mkfifo "$fifo"
	"$GODOT" --headless --path . --remote-debug tcp://127.0.0.1:0 "$scene" -- "$@" >"$fifo" 2>&1 &
	pid=$!
	exec 3<"$fifo"
	rm -f "$fifo"
	while true; do
		if IFS= read -r -t "$stall" line <&3; then
			case "$line" in
				*"Remote Debugger"*|*"remote port"*) ;;
				START*|run=*|RESULT*|*"SCRIPT ERROR"*|*"ERROR:"*) echo "$line" ;;
				beat*) last="$line" ;;
			esac
			case "$line" in *"SCRIPT ERROR"*) errors=$((errors + 1)) ;; esac
			# A scene whose script does not load would sit there idle.
			case "$line" in *"Failed to load script"*) kill -9 "$pid" 2>/dev/null; echo "RESULT broken: a script did not load"; code=1; break ;; esac
		else
			sleep 1
			if kill -0 "$pid" 2>/dev/null; then
				kill -9 "$pid" 2>/dev/null || true
				echo "RESULT frozen: nothing printed for $stall s ($*) ${last:+last $last}"
				code=3
			fi
			break
		fi
	done
	exec 3<&-
	if [ "$code" = 0 ]; then wait "$pid" || code=$?; else wait "$pid" 2>/dev/null || true; fi
	# Godot drops the function that failed and plays on, so the scene itself may still say "clean".
	if [ "$errors" -gt 0 ]; then echo "RESULT broken: $errors script error(s)"; [ "$code" != 0 ] || code=1; fi
	return "$code"
}

"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
case "${1:-}" in
	--hours)
		[ -n "${2:-}" ] || usage
		guarded "${STALL:-1800}" res://scenes/dev/soak.tscn "--hours=$2" ;;
	--monkey)
		SEEDS="${2:-12}"; CYCLES="${3:-30}"; FIRST="${FIRST_SEED:-1}"
		is_number "$SEEDS" && is_number "$CYCLES" || usage
		export -f guarded; export GODOT STALL="${STALL:-120}"
		# xargs exits 123 if any seed failed; every seed prints its own RESULT line.
		seq "$FIRST" "$((FIRST + SEEDS - 1))" | xargs -P "${JOBS:-6}" -I{} bash -c \
			'guarded "$STALL" res://scenes/dev/monkey.tscn --seed={} --cycles='"$CYCLES"' | grep -v "^START"; exit "${PIPESTATUS[0]}"' ;;
	*)
		is_number "${1:-1000}" || usage
		guarded "${STALL:-600}" res://scenes/dev/soak.tscn "--runs=${1:-1000}" ;;
esac
