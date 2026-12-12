class_name Pilots
extends RefCounted
## The aliens a player can fly the saucer with, picked with left and right on
## the title. Only the picture changes: every pilot plays the same night.

const DEFAULT := &"green"
const IDS: Array[StringName] = [&"green", &"cyclops", &"grey", &"jelly"]


## The next pilot in `dir` (+1 right, -1 left), wrapping round.
static func step(id: StringName, dir: int) -> StringName:
	var i := IDS.find(or_default(id))
	return IDS[posmod(i + signi(dir), IDS.size())]


static func or_default(id: Variant) -> StringName:
	if (id is StringName or id is String) and IDS.has(StringName(id)):
		return StringName(id)
	return DEFAULT


## Sprite key in Style.SPRITES. The green pilot keeps the saucer's original
## names (`ufo`, `ufo_idle_strip`); heads are new and always carry the id.
static func key(base: StringName, id: StringName) -> StringName:
	var pilot := or_default(id)
	if pilot == DEFAULT and base != &"head":
		return base
	return StringName("%s_%s" % [base, pilot])
