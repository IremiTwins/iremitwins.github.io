class_name Elements
extends RefCounted
## The rulebook of the world: every element, what it does when it is poured
## into a place, and how it reacts with what is already there. Spells only
## say "this element, here, this big".
##
## There are six essences a mage can draw. Two different essences in one seal
## do not act one after the other: they blend into a new element with its own
## behaviour (fire + water is steam, wind + earth is a rolling boulder...).
## BLENDS lists all fifteen.
##
## Creature states (wet, burning, frozen...) live in creatures/status.gd.
## Ground patches (puddle, ice, flames, magma...) live in world/zone.gd.

const BURST := preload("res://spells/explosion.tscn")
const ZONE := preload("res://world/zone.gd")
const PILLAR := preload("res://world/pillar.gd")
const BOULDER := preload("res://world/boulder.gd")
const ARC := preload("res://world/arc.gd")

const ESSENCES := ["fire", "frost", "water", "wind", "lightning", "earth"]

## Every element: its name, what it does in a few words, and its colour.
const INFO := {
	# The six essences.
	"fire": {"name": "Fire", "note": "burns, throws things", "color": Color("ff8a4a")},
	"frost": {"name": "Frost", "note": "chills and slows", "color": Color("bfe6ff")},
	"water": {"name": "Water", "note": "soaks, leaves a puddle", "color": Color("4f9df0")},
	"wind": {"name": "Wind", "note": "shoves hard", "color": Color("8fe0c8")},
	"lightning": {"name": "Lightning", "note": "stuns and hurts", "color": Color("ffe45c")},
	"earth": {"name": "Earth", "note": "a stone pillar pushes up", "color": Color("c39a6b")},
	# The fifteen blends.
	"steam": {"name": "Steam", "note": "a scalding cloud that lingers", "color": Color("e8eef5")},
	"firestorm": {"name": "Firestorm", "note": "a wide wave of fire that hurls things", "color": Color("ffb03a")},
	"magma": {"name": "Magma", "note": "a molten pool that burns and traps", "color": Color("ff5a1f")},
	"rupture": {"name": "Rupture", "note": "heat and cold tear apart: a hard blast", "color": Color("f3d7ff")},
	"plasma": {"name": "Plasma", "note": "a small, searing strike", "color": Color("ff9df0")},
	"ice": {"name": "Ice", "note": "freezes everything solid at once", "color": Color("9fd8ff")},
	"rain": {"name": "Rain", "note": "a wide downpour that keeps things wet", "color": Color("6f8fd8")},
	"stormpool": {"name": "Storm pool", "note": "charged water that keeps shocking", "color": Color("7fb0ff")},
	"mud": {"name": "Mud", "note": "a bog that traps whoever walks in", "color": Color("8a6238")},
	"blizzard": {"name": "Blizzard", "note": "a lingering storm that freezes over time", "color": Color("dff2ff")},
	"hail": {"name": "Hail", "note": "a sharp, chilling barrage", "color": Color("c8e0f0")},
	"glacier": {"name": "Glacier", "note": "a tower of ice that freezes what it lifts", "color": Color("a8e4ff")},
	"thunderclap": {"name": "Thunderclap", "note": "a wide shockwave with a long stun", "color": Color("fff3a0")},
	"boulder": {"name": "Boulder", "note": "a rolling rock that flattens", "color": Color("9a8a78")},
	"lodestone": {"name": "Lodestone", "note": "drags everything to one point", "color": Color("b48cff")},
}

## What each spell does to the patches it lands on: {spell: {patch kind: what it becomes}},
## "" = the patch goes. One home for every reaction: infuse() applies the row before the rest
## of what the spell does; reactions() lists the ones that turn a patch into another (the
## grimoire shows those once found, Records.reactions). Lightning's own reaction (running
## through water) is in _strike(); wind fanning flames is in infuse().
const ZONE_CHANGES := {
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

## What two different essences become together. Keys are the two names in alphabetical order, joined by "+".
const BLENDS := {
	"fire+water": "steam", "fire+wind": "firestorm", "earth+fire": "magma",
	"fire+frost": "rupture", "fire+lightning": "plasma", "frost+water": "ice",
	"water+wind": "rain", "lightning+water": "stormpool", "earth+water": "mud",
	"frost+wind": "blizzard", "frost+lightning": "hail", "earth+frost": "glacier",
	"lightning+wind": "thunderclap", "earth+wind": "boulder", "earth+lightning": "lodestone",
}

const FIRE_FORCE := 7.0       ## how hard each element throws things
const WATER_FORCE := 3.0
const WIND_FORCE := 12.0
const RUPTURE_FORCE := 10.0
const EARTH_JOLT := 8.0       ## how hard a rising pillar hits (enough to shatter something frozen)
const BOULDER_SPEED := 12.0   ## metres per second
const LODESTONE_PULL := 13.0  ## the fastest a lodestone drags something, in metres per second
const LONG_STUN := 3.0        ## seconds a thunderclap stuns for
const CHAIN_RANGE := 6.0      ## how far lightning leaps between wet creatures, in metres
const MAX_ZONES := 24


## The element two essences make together ("" if they are the same or unknown).
static func blend_of(a: String, b: String) -> String:
	var pair := [a, b]
	pair.sort()
	return BLENDS.get("+".join(pair), "")


## The two essences a blend is made of ([] for a plain essence).
static func parts_of(element: String) -> Array:
	for key in BLENDS:
		if BLENDS[key] == element:
			return key.split("+")
	return []


## How far an element reaches when poured into an area of this radius.
## Most fill the area. A few spread wider, and plasma is tight.
static func reach_of(element: String, radius: float) -> float:
	if element in ["firestorm", "rain", "blizzard", "thunderclap", "lodestone"]:
		return radius * 1.5
	if element == "plasma":
		return maxf(radius * 0.6, 1.0)
	return radius


## Adds something to the level at a position. The position is set first, so
## that anything the node does the moment it appears (sparks, above all)
## happens there and not at the centre of the world.
static func place(world: Node, node: Node3D, where: Vector3) -> void:
	node.position = world.to_local(where) if world is Node3D else where
	world.add_child(node)


## Pours `element` into the ball of space around `center`.
## `aim` is the flat direction the spell was heading (boulders roll that way).
## `spare` keeps the mage out of it wherever it is (bursts that circle the mage on purpose).
static func infuse(caster: Node3D, element: String, center: Vector3, radius: float, aim := Vector3.FORWARD, spare := false) -> void:
	var world := caster.get_parent()
	var reach := reach_of(element, radius)
	_show_burst(world, element, center, reach)
	var zones := _zones_touching(world, center, reach)
	# A floating skeleton is out of reach of a spell going off below it (creatures/hover.gd).
	var bodies := _bodies_in(caster, center, reach).filter(func(b): return not SkeletonHover.out_of_reach(b, center))
	# A burst centred on the mage spares the mage.
	if spare or center.distance_to(caster.global_position) < 0.5:
		bodies.erase(caster)
	# A shield skeleton facing the spell blocks it (creatures/shield.gd): no harm and no
	# burning, chilling or soaking, though a shove still moves it. Lightning comes from the sky.
	var shielded: Array = [] if element == "lightning" else bodies.filter(func(b): return SkeletonShield.blocks(b, center))
	for body in shielded:
		SkeletonShield.show_block(body, center)
	var statuses := _statuses(bodies.filter(func(b): return not b in shielded))
	var ground = ground_below(caster, center)   # null when there is no ground under it
	_change_zones(zones, ZONE_CHANGES.get(element, {}))

	match element:
		# --- The six essences ---
		"fire":
			for status in statuses:
				if status.ignite() == "burning":
					status.hurt(1)
			_shove(bodies, center, reach, FIRE_FORCE)
			_lay_zone(world, "flames", ground, reach * 0.7)
		"water":
			for status in statuses:
				status.soak()
			_shove(bodies, center, reach, WATER_FORCE)
			_lay_zone(world, "puddle", ground, reach)
		"frost":
			for status in statuses:
				status.chill()
		"wind":
			for zone in zones:
				if zone.kind == "flames":
					zone.grow(1.5)
			_shove(bodies, center, reach, WIND_FORCE)
		"lightning":
			_strike(world, center, bodies, zones)
		"earth":
			_raise_pillar(world, ground, reach, statuses, false)

		# --- The fifteen blends ---
		"steam":
			for status in statuses:
				status.chilled = 0.0
			_lay_zone(world, "steam", ground, reach)   # the cloud does the scalding
		"firestorm":
			for status in statuses:
				if status.ignite() == "burning":
					status.hurt(1)
			_shove(bodies, center, reach, WIND_FORCE)
			_lay_zone(world, "flames", ground, reach)
		"magma":
			for status in statuses:
				status.ignite()
				status.hurt(1)
			_lay_zone(world, "magma", ground, reach * 0.85)
		"rupture":
			for status in statuses:
				status.burning = 0.0
				status.chilled = 0.0
				status.hurt(2)
			_shove(bodies, center, reach, RUPTURE_FORCE)
		"plasma":
			for status in statuses:
				status.ignite()
				status.stun(Status.STUN_TIME)
				status.hurt(3)
		"ice":
			for status in statuses:
				status.freeze()
			_lay_zone(world, "ice", ground, reach)
		"rain":
			for status in statuses:
				status.soak()
			_lay_zone(world, "rain", ground, reach)
		"stormpool":
			for status in statuses:
				status.soak()
				status.stun(Status.STUN_TIME)
				status.hurt(1)
			_lay_zone(world, "stormpool", ground, reach)
		"mud":
			for status in statuses:
				status.mire(1.0)
			_lay_zone(world, "mud", ground, reach * 1.2)
		"blizzard":
			for status in statuses:
				status.chill()
			_lay_zone(world, "blizzard", ground, reach)
		"hail":
			for status in statuses:
				status.hurt(2)
				status.chill()
		"glacier":
			_raise_pillar(world, ground, reach, statuses, true)
			_lay_zone(world, "ice", ground, reach)
		"thunderclap":
			for status in statuses:
				status.stun(LONG_STUN)
				status.hurt(1)
			_shove(bodies, center, reach, WIND_FORCE)
		"boulder":
			_roll_boulder(world, center, radius, aim)
		"lodestone":
			_drag_together(world, center, reach, bodies)


# --- Throwing and dragging ----------------------------------------------------------

## Pushes every body away from the centre. A frozen creature shatters instead of flying.
static func _shove(bodies: Array, center: Vector3, radius: float, force: float) -> void:
	for body in bodies:
		var offset: Vector3 = (body.global_position + Vector3.UP * 0.5) - center
		var falloff := clampf(1.0 - offset.length() / (radius + 1.0), 0.25, 1.0)  # weaker further away
		var push := (offset.normalized() + Vector3.UP * 0.6).normalized() * force * falloff
		if body is RigidBody3D:
			body.apply_central_impulse(push * body.mass)
		elif body.is_in_group("creature"):
			var status := body.get_node_or_null("Status") as Status
			if status != null and status.jolt(force):
				continue
			body.apply_push(push)


## Lodestone: everything in reach is dragged to the centre, faster the further away it is.
static func _drag_together(world: Node, center: Vector3, radius: float, bodies: Array) -> void:
	for body in bodies:
		var offset: Vector3 = center - body.global_position
		offset.y = 0.0
		if offset.length() < 0.3:
			continue
		var pull := offset.normalized() * minf(offset.length() * 2.5, LODESTONE_PULL) + Vector3.UP * 2.5
		_show_arc(world, center, body.global_position + Vector3.UP * 0.6)
		if body is RigidBody3D:
			body.apply_central_impulse(pull * body.mass)
		elif body.is_in_group("creature"):
			body.apply_push(pull)


static func _roll_boulder(world: Node, center: Vector3, radius: float, aim: Vector3) -> void:
	var boulder := BOULDER.new()
	boulder.radius = clampf(radius * 0.45, 0.6, 1.5)
	place(world, boulder, center + Vector3.UP * boulder.radius)
	boulder.linear_velocity = aim.normalized() * BOULDER_SPEED


# --- Lightning -------------------------------------------------------------------------

## Strikes everyone in the area, everyone standing in water or steam the
## area touches, and then leaps from each wet victim to other wet creatures nearby.
static func _strike(world: Node, center: Vector3, bodies: Array, zones: Array) -> void:
	var targets: Array = bodies.filter(func(body): return body.get_node_or_null("Status") != null)
	for zone in zones:
		if zone.kind in Zone.CONDUCTORS:
			for creature in zone.creatures():
				if not creature in targets and creature.get_node_or_null("Status") != null:
					targets.append(creature)
	var struck: Array = []
	var leaping_from: Array = []
	for target in targets:
		struck.append(target)
		_show_arc(world, center, target.global_position + Vector3.UP * 0.8)
		if target.get_node("Status").zap():
			leaping_from.append(target)
	while not leaping_from.is_empty():
		var source: Node3D = leaping_from.pop_back()
		for other in world.get_tree().get_nodes_in_group("creature"):
			var status := other.get_node_or_null("Status") as Status
			if status == null or other in struck or status.wet <= 0.0:
				continue
			if other.global_position.distance_to(source.global_position) > CHAIN_RANGE:
				continue
			struck.append(other)
			_show_arc(world, source.global_position + Vector3.UP * 0.8, other.global_position + Vector3.UP * 0.8)
			status.zap()
			leaping_from.append(other)


# --- Earth ---------------------------------------------------------------------------------

## A pillar pushes up, lifting whatever stands there. Creatures on the spot
## are hurt by stone, or frozen solid by a pillar of ice.
static func _raise_pillar(world: Node, ground, radius: float, statuses: Array, icy: bool) -> void:
	if ground == null:
		return
	var pillar := PILLAR.new()
	pillar.radius = clampf(radius * (0.6 if icy else 0.45), 0.7, 2.2)
	pillar.icy = icy
	for status in statuses:
		var flat: Vector3 = status.get_parent().global_position - ground
		flat.y = 0.0
		if flat.length() > pillar.radius + 0.5:
			continue
		if icy:
			status.freeze()
		elif not status.jolt(EARTH_JOLT):
			status.hurt(1)
	place(world, pillar, ground)
	pillar.rise_from(ground)


# --- Ground patches -------------------------------------------------------------------------

## Turns zones of some kinds into other kinds. `changes` maps a kind to what
## it becomes; "" means it is simply gone.
static func _change_zones(zones: Array, changes: Dictionary) -> void:
	for zone in zones:
		if not changes.has(zone.kind):
			continue
		if changes[zone.kind] == "":
			zone.expire()
		else:
			if Game.mode == "waves":   # found in a wave run: kept for the grimoire
				Records.found_reaction(zone.kind, changes[zone.kind])
			zone.become(changes[zone.kind])


## The reactions that turn one kind of patch into another, in ZONE_CHANGES order, each
## once: [{"from": kind, "to": kind, "by": [spells that do it]}].
static func reactions() -> Array:
	var found: Array = []
	for spell in ZONE_CHANGES:
		for from in ZONE_CHANGES[spell]:
			var to: String = ZONE_CHANGES[spell][from]
			if to == "":
				continue
			var same: Array = found.filter(func(r): return r["from"] == from and r["to"] == to)
			if same.is_empty():
				found.append({"from": from, "to": to, "by": [spell]})
			else:
				same[0]["by"].append(spell)
	return found


## Leaves a patch on the ground, or tops up one of the same kind that is already there.
static func _lay_zone(world: Node, kind: String, ground, radius: float) -> void:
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
	place(world, zone, ground)


static func _zones_touching(world: Node, center: Vector3, radius: float) -> Array:
	var found: Array = []
	for zone in world.get_tree().get_nodes_in_group("zone"):
		var flat: Vector3 = zone.global_position - center
		if Vector2(flat.x, flat.z).length() < radius + zone.radius and absf(flat.y) < radius + 1.0:
			found.append(zone)
	return found


# --- Helpers -----------------------------------------------------------------------------------

static func _statuses(bodies: Array) -> Array:
	var found: Array = []
	for body in bodies:
		var status := body.get_node_or_null("Status") as Status
		if status != null:
			found.append(status)
	return found


## Every movable body within the ball, once each.
static func _bodies_in(caster: Node3D, center: Vector3, radius: float) -> Array:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, center)
	var found: Array = []
	for result in caster.get_world_3d().direct_space_state.intersect_shape(query, 48):
		var body: Node3D = result["collider"]
		if (body is RigidBody3D or body.is_in_group("creature")) and not body in found:
			found.append(body)
	return found


## The point on the solid ground under `point`, or null if there is none within reach.
## Creatures and loose objects do not count as ground.
static func ground_below(caster: Node3D, point: Vector3):
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point + Vector3.DOWN * 25.0)
	var exclude: Array[RID] = []
	for node in caster.get_tree().get_nodes_in_group("creature"):
		exclude.append(node.get_rid())
	query.exclude = exclude
	for attempt in 8:   # look past loose objects (crates, boulders) to the ground beneath them
		var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return null
		if not hit["collider"] is RigidBody3D:
			return hit["position"]
		exclude.append(hit["rid"])
		query.exclude = exclude
	return null


static func _show_burst(world: Node, element: String, center: Vector3, radius: float) -> void:
	var burst := BURST.instantiate()
	var color: Color = INFO[element]["color"]
	burst.radius = radius
	burst.tint = color
	burst.element = element
	Sound.burst(world, element, center, radius)
	# Sparks keep their fiery colours for anything with fire in it; otherwise they take the element's colour.
	burst.spark_tint = Color.WHITE if element == "fire" or "fire" in parts_of(element) else Color(color.r * 1.3, color.g * 1.3, color.b * 1.3)
	burst.flash_strength = 0.5 if element == "fire" else 0.32
	place(world, burst, center)


static func _show_arc(world: Node, from: Vector3, to: Vector3) -> void:
	var arc := ARC.new()
	arc.from = from
	arc.to = to
	world.add_child(arc)
