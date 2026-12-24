class_name MissionReport
extends RefCounted
## The report to base at the end of a night: the haul counted by kind, a
## title for how the night ended, and one deadpan remark from base.

const K := Liftable.Kind


## [{"kind", "count"}] in Liftable.Kind order, kinds with nothing left out.
static func lines(haul: Array[Dictionary]) -> Array[Dictionary]:
	var counts := _counts(haul)
	var out: Array[Dictionary] = []
	for kind in K.values():
		if counts[kind] > 0:
			out.append({"kind": kind, "count": counts[kind]})
	return out


## Score that earns "Earth is out of cows": a share of the night's length, as
## points grow with it (top_remark_rate points a second of night).
static func top_score(tuning: Tuning) -> int:
	return roundi(tuning.top_remark_rate * tuning.run_time_cap)


## Chickens that earn "Wrong animal": a share of the night's length, as they
## come with it (chicken_remark_rate chickens a second of night).
static func chicken_count(tuning: Tuning) -> int:
	return roundi(tuning.chicken_remark_rate * tuning.run_time_cap)


## Base's remark: the first matching rule in docs/design.md wins. `top`: the
## score for rule 4, from top_score(). `chickens`: the count for rule 8, from
## chicken_count().
static func remark(haul: Array[Dictionary], score: int, times_caught: int, top := 45, chickens := 18) -> String:
	var c := _counts(haul)
	var cows: int = c[K.CALF] + c[K.COW] + c[K.PRIZE]
	if haul.is_empty():
		return "You had one job."
	if c[K.DOG] > 0:
		return "The dog has taken command of the ship."
	if cows == 0:
		return "None of this moos."
	if score >= top:
		return "Earth is out of cows. Well done."
	if c[K.PRIZE] > 0:
		return "The one with the ribbon outranks you now."
	if c[K.LAUNDRY] > 0:
		return "The crew thanks you for the long johns."
	if c[K.SCARECROW] > 0:
		return "It does not moo. We checked."
	if c[K.CHICKEN] >= chickens:
		return "Wrong animal. Please re-read the briefing."
	if times_caught >= 2:
		return "The slipper has been filed as evidence."
	return "Acceptable. The cows seem unbothered."


## The stamp on the report: how the night ended, in a word and a line, or
## [] when it just stopped (nobody at the controls).
static func stamp(cause: StringName, times_caught: int) -> PackedStringArray:
	match cause:
		&"dawn":
			return PackedStringArray(["SHIFT OVER", "the rooster crowed"])
		&"no_lives":
			return PackedStringArray(["BUSTED", "caught %d times" % times_caught])
	return PackedStringArray()


static func _counts(haul: Array[Dictionary]) -> Dictionary:
	var counts := {}
	for kind in K.values():
		counts[kind] = 0
	for entry in haul:
		counts[entry["kind"]] += 1
	return counts
