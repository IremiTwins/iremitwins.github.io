class_name SealNumbers
extends RefCounted
## The numbers under a seal's words on the board (Nika, 2026-11-29: "add more information
## here like damage, effects, and duration"): how hard each burst hits, at this size, and what
## it leaves on whoever it hits and on the ground, with how long. Read from the game's own
## constants (creatures/status.gd, world/zone.gd, world/elements.gd), so they stay true.
##
## HITS, one row per element: its direct damage before size (world/elements.gd's infuse), and
## what else it does, as keys of EFFECTS.
const HITS := {
	"fire": [1, ["burn"]], "water": [0, ["soak"]], "frost": [0, ["chill"]], "wind": [0, ["shove"]],
	"lightning": [1, ["stun", "wet_double"]], "earth": [1, ["pillar"]],
	"steam": [0, ["scald"]], "firestorm": [1, ["burn", "shove"]], "magma": [1, ["burn"]],
	"rupture": [2, ["shove"]], "plasma": [3, ["burn", "stun"]], "ice": [0, ["freeze"]],
	"rain": [0, ["soak"]], "stormpool": [1, ["soak", "stun"]], "mud": [0, ["slow"]],
	"blizzard": [0, ["chill"]], "hail": [2, ["chill"]], "glacier": [1, ["freeze"]],
	"thunderclap": [1, ["long_stun", "shove"]], "boulder": [0, ["boulder"]], "lodestone": [0, ["drag"]],
}
## What the patch each element leaves on the ground is called here (world/zone.gd KINDS has how long it lasts).
const PATCH_WORDS := {"flames": "flames", "puddle": "a puddle", "steam": "a scalding cloud", "magma": "magma",
	"ice": "ice", "rain": "rain", "stormpool": "a charged pool", "mud": "mud", "blizzard": "a blizzard"}
## The patch each element leaves (as world/elements.gd lays them).
const PATCHES := {"fire": "flames", "water": "puddle", "steam": "steam", "firestorm": "flames", "magma": "magma",
	"ice": "ice", "rain": "rain", "stormpool": "stormpool", "mud": "mud", "blizzard": "blizzard", "glacier": "ice"}


const BOULDER := preload("res://world/boulder.gd")
## The colour of the numbers line on the board.
const COLOR := Color(1.0, 0.82, 0.4)
## Its size, in the board's font.
const SIZE := 14
## At most this many lines (the reading under the board has to end on screen, run 142).
const LINES := 1
## A wide reading (a long description, full width) puts them on the cost's line, this far after it.
const BESIDE_GAP := 24.0


## One line of numbers for a seal, e.g. "Hits for 2 (wide: x1.5) · burns 3 s · leaves flames 4 s".
## "" for a seal with no essence.
static func line(recipe: Dictionary) -> String:
	if Seal.essence_count(recipe) == 0:
		return ""
	var element := Seal.element_of(recipe)
	var row: Array = HITS.get(element, [0, []])
	var index := Seal.size_index(recipe)
	var power: float = Elements.POWER_BY_SIZE[index]
	var parts: Array = []
	if row[0] > 0:
		var hit := ceili(row[0] * power)
		parts.append("Hits for %d%s" % [hit, " (%s: x%s)" % [Seal.SIZE_WORDS[index], _num(power)] if power != 1.0 else ""])
	for effect in row[1]:
		parts.append(_effect(effect, power))
	if PATCHES.has(element):
		var kind: String = PATCHES[element]
		parts.append("leaves %s %s s" % [PATCH_WORDS[kind], _num(Zone.KINDS[kind]["life"])])
	parts.append("reach %s m" % _num(snappedf(Elements.reach_of(element, Seal.burst_radius(recipe)), 0.1)))
	var text := " · ".join(parts)
	return text.substr(0, 1).to_upper() + text.substr(1)


static func _effect(effect: String, power: float) -> String:
	match effect:
		"burn": return "burns %s s (1 every %s s)" % [_num(Status.BURN_TIME), _num(Status.BURN_TICK)]
		"soak": return "soaks %s s" % _num(Status.WET_TIME)
		"chill": return "chills %s s" % _num(Status.CHILL_TIME)
		"freeze": return "freezes %s s" % _num(Status.FREEZE_TIME)
		"stun": return "stuns %s s" % _num(Status.STUN_TIME)
		"long_stun": return "stuns %s s" % _num(Elements.LONG_STUN)
		"wet_double": return "twice on the wet"
		"shove": return "shoves"
		"pillar": return "a pillar throws it up"
		"scald": return "scalds whoever stands in it"
		"slow": return "slows"
		"boulder": return "a boulder rolls on, %d to each it meets" % BOULDER.HIT_DAMAGE
		"drag": return "drags all to the middle"
	return effect


static func _num(x: float) -> String:
	x = snappedf(x, 0.1)
	return str(int(x)) if is_equal_approx(x, roundf(x)) else str(x)
