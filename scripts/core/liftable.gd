class_name Liftable
extends RefCounted
## Anything on the ground the beam can pull up: animals and junk.

enum Kind { CALF, COW, PRIZE, CHICKEN, SCARECROW, LAUNDRY, DOG }

var kind: Kind
var x := 0.0
var half_width := 0.0
var value := 0
## Seconds to reach the saucer with the beam on it alone.
var lift_time := 1.0
## 0 on the ground, 1 at the saucer.
var progress := 0.0
var vel_x := 0.0
## In the beam this frame (set by Run).
var held := false
## Stands where it is until the beam first lights: the calf a night starts
## with, so that a visitor's first hold takes it however long they look first.
var waits := false


static func make(kind_: Kind, x_: float, tuning: Tuning) -> Liftable:
	var item := Liftable.new()
	item.kind = kind_
	item.x = x_
	item.value = tuning.kind_points[kind_]
	item.lift_time = tuning.kind_lift_time[kind_]
	item.half_width = tuning.kind_half_width[kind_]
	return item


func is_cow() -> bool:
	return kind == Kind.CALF or kind == Kind.COW or kind == Kind.PRIZE


## Walks on its own (junk does not).
func walks() -> bool:
	return kind == Kind.CALF or kind == Kind.COW or kind == Kind.PRIZE or kind == Kind.CHICKEN or kind == Kind.DOG
