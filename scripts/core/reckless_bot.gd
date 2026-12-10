class_name RecklessBot
extends HeroBot
## For video takes of a catch: plays like HeroBot but keeps the beam on
## through the warning until it has been caught `catches` times, then plays
## carefully again (so the night goes on after the slipper).

var catches := 1


func _must_let_go(run: Run) -> bool:
	if run.times_caught < catches:
		return false
	return super._must_let_go(run)
