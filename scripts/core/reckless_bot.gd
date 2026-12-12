class_name RecklessBot
extends HeroBot
## For video takes of a catch: plays like HeroBot but keeps the beam on
## through the warning until it has been caught `catches` times, then plays
## carefully again (so the night goes on after the slipper).

var catches := 1
## Seconds into the night before it starts holding through looks, so a take
## can show a catch late in the night (04:00 is 72 s of a 90 s night).
var from_time := 0.0


func _must_let_go(run: Run) -> bool:
	if run.times_caught < catches and run.elapsed >= from_time:
		return false
	return super._must_let_go(run)
