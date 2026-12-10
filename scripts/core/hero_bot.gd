class_name HeroBot
extends UfoBot
## A greedy player for the attract demo and, later, video takes. It keeps the
## beam on through a lamp (so cows arrive under a lit window and score
## "NERVES x2") and lets go only at a shadow or a look. The shadow always
## comes before a look and lasts at least Tuning.min_warning, so it is never
## caught. It does not mind the dog and takes the prize cow first.


func _must_let_go(run: Run) -> bool:
	for w: Watcher in [run.farmer, run.grandma]:
		if w.state == Watcher.State.SHADOW or w.state == Watcher.State.LOOK:
			return true
	return false


func _skip(_run: Run, _item: Liftable) -> bool:
	return false


func _target(run: Run) -> Liftable:
	for item in run.liftables:
		if item.kind == K.PRIZE and _reachable(run, item):
			return item
	return super._target(run)
