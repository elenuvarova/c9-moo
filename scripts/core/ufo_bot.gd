class_name UfoBot
extends RefCounted
## A careful player for --demo and the soak test. It flies to a cow, beams it
## up, and lets go the moment any window lights up, so it is never caught.
## It leaves alone cows by the kennel while the dog sleeps there.
## Without a run (menus) it taps the button about once a second.
## It plays through the same Run as a person, so its nights are real nights.

## Menus: one tap per this many seconds, held for TAP_HOLD.
const MENU_TAP := 1.0
const TAP_HOLD := 0.1
## Beam once the saucer is this close to its target (px); fly until then.
const AIM := 2.0

const K := Liftable.Kind

var _clock := 0.0
## Direction of the slow patrol when there is nothing to beam up.
var _patrol := 1.0


func decide(run: Run, dt := 1.0 / 60.0) -> Dictionary:
	_clock += dt
	if run == null or run.is_over:
		return {"move": Vector2.ZERO, "beam": fmod(_clock, MENU_TAP) < TAP_HOLD}
	if _must_let_go(run):
		return {"move": Vector2.ZERO, "beam": false}
	var target := _target(run)
	if target == null:
		return {"move": _patrol_move(run), "beam": false}
	var aim_x := clampf(target.x, run.tuning.ufo_min_x, run.tuning.ufo_max_x)
	var gap := aim_x - run.ufo_pos.x
	if absf(gap) > AIM:
		return {"move": Vector2(signf(gap), 0.0), "beam": false}
	return {"move": Vector2.ZERO, "beam": true}


## Careful: any lit window (a lamp, a shadow or a look).
func _must_let_go(run: Run) -> bool:
	return run.window_lit()


## The cow highest up (it is already on its way); on a tie, the nearest.
func _target(run: Run) -> Liftable:
	var best: Liftable = null
	for item in run.liftables:
		if not item.is_cow() or not _reachable(run, item) or _skip(run, item):
			continue
		if best == null or item.progress > best.progress + 0.0001:
			best = item
		elif absf(item.progress - best.progress) <= 0.0001 \
				and absf(item.x - run.ufo_pos.x) < absf(best.x - run.ufo_pos.x):
			best = item
	return best


## Careful: a cow this close to a dog asleep on the ground would wake it.
func _skip(run: Run, item: Liftable) -> bool:
	var t := run.tuning
	if absf(item.x - t.dog_x) >= t.dog_radius + t.beam_half_width:
		return false
	for other in run.liftables:
		if other.kind == K.DOG and other.progress <= 0.0:
			return true
	return false


## The saucer can get its beam over it (cows walking in from beyond the edge
## cannot be reached yet).
func _reachable(run: Run, item: Liftable) -> bool:
	var t := run.tuning
	var reach := t.beam_half_width + item.half_width * (t.grab_scale - 1.0)
	return item.x >= t.ufo_min_x - reach and item.x <= t.ufo_max_x + reach


## Nothing to beam: cross the field and turn at the edges, so the input keeps
## changing and the night never ends as idle.
func _patrol_move(run: Run) -> Vector2:
	var t := run.tuning
	if run.ufo_pos.x >= t.ufo_max_x - AIM:
		_patrol = -1.0
	elif run.ufo_pos.x <= t.ufo_min_x + AIM:
		_patrol = 1.0
	return Vector2(_patrol, 0.0)
