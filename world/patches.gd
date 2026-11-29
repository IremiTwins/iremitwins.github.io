class_name Patches
extends RefCounted
## The patches spells leave on the ground and what spells do to them, split out of
## world/elements.gd (the rulebook, which calls these): the table of reactions, applying a
## spell's row to the patches it lands on (and keeping those found in a wave run), listing
## the reactions for the grimoire, laying a patch or topping one up, and finding the patches
## a spell lands on. What a patch does while it lies there is world/zone.gd.

const ZONE := preload("res://world/zone.gd")
const MAX_ZONES := 24

## What each spell does to the patches it lands on: {spell: {patch kind: what it becomes}},
## "" = the patch goes. One home for every reaction: Elements.infuse() applies the row before
## the rest of what the spell does; reactions() lists the ones that turn a patch into another (the
## grimoire shows those once found, Records.reactions). Lightning's own reaction (running
## through water) is in Elements._strike(); wind fanning flames is in Elements.infuse().
const CHANGES := {
	"fire": {"puddle": "steam", "rain": "steam", "ice": "puddle", "mud": "", "blizzard": ""},
	"water": {"flames": "", "magma": ""},
	"frost": {"puddle": "ice", "rain": "blizzard", "stormpool": "ice", "mud": "ice", "flames": "", "steam": "puddle", "magma": ""},
	"wind": {"steam": "", "rain": "", "blizzard": ""},
	"steam": {"flames": "", "ice": "puddle", "blizzard": ""},
	"firestorm": {"puddle": "steam", "rain": "steam", "ice": "puddle", "blizzard": "", "mud": ""},
	"magma": {"puddle": "steam", "ice": "steam", "rain": "steam", "mud": ""},
	"ice": {"puddle": "ice", "rain": "ice", "stormpool": "ice", "mud": "ice", "flames": "", "steam": "ice", "magma": ""},
	"rain": {"flames": "", "magma": ""},
	"stormpool": {"flames": ""},
	"mud": {"flames": "", "puddle": "", "ice": ""},
	"blizzard": {"flames": "", "puddle": "ice", "rain": "", "steam": ""},
	"glacier": {"flames": "", "puddle": "ice"},
}


## Turns zones of some kinds into other kinds. `changes` maps a kind to what
## it becomes; "" means it is simply gone.
static func change(zones: Array, changes: Dictionary) -> void:
	for zone in zones:
		if not changes.has(zone.kind):
			continue
		if changes[zone.kind] == "":
			zone.expire()
		else:
			if Game.mode == "waves":   # found in a wave run: kept for the grimoire
				Records.found_reaction(zone.kind, changes[zone.kind])
			zone.become(changes[zone.kind])


## The reactions that turn one kind of patch into another, in CHANGES order, each
## once: [{"from": kind, "to": kind, "by": [spells that do it]}].
static func reactions() -> Array:
	var found: Array = []
	for spell in CHANGES:
		for from in CHANGES[spell]:
			var to: String = CHANGES[spell][from]
			if to == "":
				continue
			var same: Array = found.filter(func(r): return r["from"] == from and r["to"] == to)
			if same.is_empty():
				found.append({"from": from, "to": to, "by": [spell]})
			else:
				same[0]["by"].append(spell)
	return found


## Leaves a patch on the ground, or tops up one of the same kind that is already there.
static func lay(world: Node, kind: String, ground, radius: float) -> void:
	if ground == null:
		return
	var existing: Array = world.get_tree().get_nodes_in_group("zone")
	for zone in existing:
		if zone.kind == kind and zone.global_position.distance_to(ground) < maxf(zone.radius, radius) * 0.6:
			zone.radius = maxf(zone.radius, radius)
			zone.become(kind)
			return
	if existing.size() >= MAX_ZONES:
		existing[0].expire()
	var zone := ZONE.new()
	zone.kind = kind
	zone.radius = radius
	Elements.place(world, zone, ground)


## The patches a spell going off at `center` with this reach lands on.
static func touching(world: Node, center: Vector3, radius: float) -> Array:
	var found: Array = []
	for zone in world.get_tree().get_nodes_in_group("zone"):
		var flat: Vector3 = zone.global_position - center
		if Vector2(flat.x, flat.z).length() < radius + zone.radius and absf(flat.y) < radius + 1.0:
			found.append(zone)
	return found
