class_name SpellCaster
extends Node
## Makes a spell happen in the 3D world.
##
## Give it a spell tree (see runes.gd) and it walks the tree: effect runes do
## things (launch a bolt, lay a ward, pour an essence somewhere), value runes
## answer questions (where is the mage looking? who tripped the ward?).
## What an essence then does to the world is decided in world/elements.gd.
##
## A missing part of a spell (a hole) is not an error: that part fizzles in a
## small grey puff and the rest of the spell carries on.

const BOLT := preload("res://spells/bolt.tscn")
const WARD := preload("res://spells/ward.tscn")
const BURST := preload("res://spells/explosion.tscn")
const FUSE := preload("res://spells/fuse.gd")
const SHARDS := preload("res://spells/shards.gd")
const MANA_SPARK := preload("res://spells/mana_spark.gd")

@export var gaze_range := 40.0       ## how far the mage can "look", in metres
@export var push_force := 9.0        ## how hard Push shoves a creature
@export var then_delay := 0.4        ## seconds between the two halves of Then
@export var echo_delay := 0.12       ## seconds between Echo's repeats
@export var pulse_delay := 0.7       ## seconds between Pulse's repeats
@export var row_delay := 0.07        ## seconds between the bursts of a Row
@export var chain_reach := 6.0       ## how far "ahead" a chained seal's bolts fly, in metres
@export var seek_range := 9.0        ## how far Seek looks for a creature, in metres
@export var bounce_range := 10.0     ## how far a bounce can jump, in metres
@export var orbit_reach := 3.5       ## how far out from the mage an orbiting burst circles, in metres
@export var orbit_delay := 0.5       ## seconds between an orbit's steps
@export var curse_range := 4.0       ## how near its point a creature must be for a curse to stick
@export var wait_delay := 0.8        ## seconds a Delay mark holds the spell back (a fuse burns down meanwhile)
@export var shatter_window := 1.0    ## seconds after a Shatter spell in which a creature falling counts as its kill
@export var pull_reach := 2.5        ## a Pull drags in creatures within this many times the burst's reach
@export var pull_force := 7.0        ## how hard a Pull drags them in
@export var pull_delay := 0.35       ## seconds between the pull and the spell going off
@export var return_short := 3.0      ## how far in front of the mage a returning bolt stops and bursts, in metres
@export var trail_clear := 1.0       ## Trail: metres past its own burst's reach the bolt flies before it drops the first one
@export var grow_start := 5.0        ## Grow: a bolt that flew less than this many metres lands at its usual size
@export var grow_per_metre := 0.05   ## Grow: how much wider its burst is for each metre flown past that
@export var grow_most := 2.0         ## Grow: the most a burst can grow (2 = twice as wide)
@export var siphon_window := 1.5     ## Siphon: seconds after it goes off in which a creature falling counts as its kill
@export var comet_rise := 0.4        ## Comet: how high its arc goes, as a share of how far it flies
@export var comet_low := 3.0         ## Comet: the lowest arc, in metres (a short throw still goes up)
@export var comet_high := 9.0        ## Comet: the highest arc, in metres

## The mage. Set by the player script.
var caster: Node3D
## Where bolts start from (the staff hand). Set by the player script.
var hand: Node3D


## Casts a spell. `tree` is the spell's root node.
func cast(tree) -> void:
	# The direction the camera faces, flat along the ground. Everything in
	# the spell that says "ahead", "left" or "right" is measured from this.
	var aim := -get_viewport().get_camera_3d().global_basis.z
	aim.y = 0.0
	_run(tree, {"aim": aim.normalized() if aim.length() > 0.01 else Vector3.FORWARD}, 0.0)


# --- Effects: runes that do something -----------------------------------------

## Runs one effect node after `delay` seconds.
## `env` holds what the surrounding spell has worked out so far:
##   "aim"    the direction the mage was aiming when they cast
##   "land"   where the bolt landed          "it"  who tripped the ward
##   "turn"   how far Echo has swung the aim, in degrees (+ = right)
##   "shift"  how far along its line a Row has moved the next burst
##   "held"   where the mage stood when a Delay started (the spell goes off there, not where they moved to)
func _run(node, env: Dictionary, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if node == null:
		_fizzle(env)
		return
	var kids: Array = node["k"]
	match node["r"]:
		"infuse":
			var essence = _value(kids[0], env)
			var area = _value(kids[1], env)
			if essence == null or area == null:
				_fizzle(env)
			else:
				var heading: Vector3 = env["aim"].rotated(Vector3.UP, -deg_to_rad(env.get("turn", 0.0)))
				Elements.infuse(caster, essence, area["pos"], area["r"], heading, env.get("spare", false), env.get("above", false))
		"bolt":
			_launch(hand.global_position + Vector3.UP * 0.25, _value(kids[0], env), kids[1], env, 0.0, null, node.get("comet", false))
		"dart":
			var from = _value(kids[0], env)
			_launch(from + Vector3.UP * 0.4 if from != null else null, _value(kids[1], env), kids[2], env, 0.05, null, node.get("comet", false))
		"trailbolt":
			_launch(hand.global_position + Vector3.UP * 0.25, _value(kids[0], env), kids[1], env, 0.0, kids[2])
		"traildart":
			var start = _value(kids[0], env)
			_launch(start + Vector3.UP * 0.4 if start != null else null, _value(kids[1], env), kids[2], env, 0.05, kids[3])
		"bounce":
			_bounce(kids[0], env, env.get("land"), [], Runes.BOUNCES)
		"curse":
			var near = _value(kids[0], env)
			var victim = _creature_near(near, curse_range) if near != null else null
			if victim == null:
				_fizzle(env)
			else:
				_curse(victim, kids[1], env)
		"orbit":
			# The same thing again and again while the aim swings all the way round. The mage is spared.
			var steps := Runes.repeats(node)
			var around := _with(env, "spare", true)
			for i in steps:
				_run(kids[0], _with(around, "turn", env.get("turn", 0.0) + 360.0 * i / steps), i * orbit_delay)
		"ward":
			var area = _value(kids[0], env)
			var floor_point = Elements.ground_below(caster, area["pos"]) if area != null else null
			if floor_point == null:   # nowhere to draw it: no place given, or no ground there
				_fizzle(env)
			else:
				var ward := WARD.instantiate()
				ward.radius = area["r"]
				ward.caster = caster
				# Each time something enters, run that part, which may refer to Intruder.
				ward.triggered.connect(func(intruder: Node3D): _run(kids[1], _with(env, "it", intruder), 0.0))
				Elements.place(_world(), ward, floor_point)
		"push":
			var creature = _value(kids[0], env)
			if creature == null:
				_fizzle(env)
			else:
				_push(creature)
		"shatter":
			# Watch the creatures in reach of where it goes off; each that falls soon after
			# sets off the smaller copy where it fell.
			for victim in _in_reach(kids[0], env):
				_watch_fall(victim, kids[1], env)
			_run(kids[0], env, 0.0)
		"siphon":
			# Each creature in reach that falls soon after gives mana back (a blue spark flies to the mage).
			for victim in _in_reach(kids[0], env):
				_watch_siphon(victim)
			_run(kids[0], env, 0.0)
		"pull":
			# Everything near where it will go off is dragged in toward the middle, then it goes off.
			var infuse: Variant = Runes.find(kids[0], "infuse")
			var area: Variant = _value(infuse["k"][1], env) if infuse != null else null
			if area != null:
				var reach: float = area["r"] * pull_reach + 1.0
				for creature in get_tree().get_nodes_in_group("creature"):
					var offset: Vector3 = area["pos"] - creature.global_position
					offset.y = 0.0
					if creature != caster and creature.has_method("apply_push") and offset.length() < reach and offset.length() > 0.3:
						creature.apply_push(offset.normalized() * pull_force * clampf(offset.length() / reach + 0.4, 0.4, 1.0) + Vector3.UP * 1.5)
				var ring := FUSE.new()
				ring.time = pull_delay
				ring.radius = reach
				ring.color = Seal.COLORS["stamp"]
				var floor_point = Elements.ground_below(caster, area["pos"])
				Elements.place(_world(), ring, floor_point if floor_point != null else area["pos"])
			_run(kids[0], env, pull_delay if area != null else 0.0)
		"aura":
			var element = _value(kids[0], env)
			if element == null or not caster.has_method("wrap_in"):
				_fizzle(env)
			else:
				caster.wrap_in(element, node.get("n", 1))
		"grow":
			# Bigger the further the bolt flew: every area in it is that much wider.
			_run(kids[0], _with(env, "scale", grow_scale(env.get("flown", 0.0))), 0.0)
		"wait":
			# Held back a beat where it will go off, with a fuse showing where and when.
			var held := env if env.has("held") else _with(env, "held", caster.global_position)
			_fuse(kids[0], held, Runes.first_essence(kids[0]))
			_run(kids[0], held, wait_delay)
		"both":
			_run(kids[0], env, 0.0)
			_run(kids[1], env, 0.0)
		"then":
			_run(kids[0], env, 0.0)
			_run(kids[1], env, then_delay)
		"echo":
			var turns := Runes.echo_turns(node)
			var gap: float = node.get("gap", echo_delay)   # Mirror's copies go off together
			for i in turns.size():
				_run(kids[0], _with(env, "turn", env.get("turn", 0.0) + turns[i]), i * gap)
		"pulse":
			for i in Runes.repeats(node):
				_run(kids[0], env, i * pulse_delay)
		"row":
			# A line of bursts centred on the spot, running at the row's angle from the aim.
			var count := Runes.repeats(node)
			var along: Vector3 = env["aim"].rotated(Vector3.UP, -deg_to_rad(node.get("angle", 0.0) + env.get("turn", 0.0)))
			for i in count:
				var shift: Vector3 = along * node.get("gap", 2.0) * (i - (count - 1) / 2.0)
				_run(kids[0], _with(env, "shift", env.get("shift", Vector3.ZERO) + shift), i * row_delay)


## How much bigger a Grow seal bursts after its bolt flew `flown` metres (1 = its usual size).
func grow_scale(flown: float) -> float:
	return clampf(1.0 + (flown - grow_start) * grow_per_metre, 1.0, grow_most)


## How far a trail's burst reaches (metres), from its size rune and element, so the first
## drop can wait until it is clear of the mage. 0 if it has no burst.
func trail_reach(behind) -> float:
	var infuse = Runes.find(behind, "infuse")
	if infuse == null or infuse["k"][1] == null or not Runes.R.has(infuse["k"][1]["r"]) or not Runes.R[infuse["k"][1]["r"]].has("reach"):
		return 0.0
	var element: String = infuse["k"][0]["r"] if infuse["k"][0] != null else "fire"
	return Elements.reach_of(element, Runes.R[infuse["k"][1]["r"]]["reach"])


## Sends a bolt from one point to another. When it lands, runs `on_landing`.
## `grace` is how long it passes through things at the start (a chained bolt starts inside whatever was just hit).
## `behind`, if given, is run every few metres of the flight, as if the bolt had landed there.
func _launch(from, to, on_landing, env: Dictionary, grace := 0.0, behind = null, comet := false) -> void:
	if from == null or to == null:
		_fizzle(env)
		return
	var bolt := BOLT.instantiate()
	bolt.target = to
	bolt.shooter = caster
	bolt.grace = grace
	if comet:   # up in an arc and down onto the spot: over cover, and onto a shield from above
		bolt.arc_height = clampf(from.distance_to(to) * comet_rise, comet_low, comet_high)
	var essence := Runes.first_essence(on_landing)
	bolt.tint = Elements.INFO[essence]["color"] if essence != "" else Color(0.8, 0.8, 0.9)
	var landing := _with(env, "above", comet)   # what a comet brings down comes from above (no shield stops it)
	bolt.landed.connect(func(where: Vector3): _run(on_landing, _with(_with(landing, "land", where), "flown", from.distance_to(where)), 0.0))
	if behind != null:
		bolt.trail_gap = 2.6
		bolt.trail_start = trail_reach(behind) + trail_clear
		bolt.passed.connect(func(where: Vector3): _run(behind, _with(env, "land", where), 0.0))
	Elements.place(_world(), bolt, from)
	Sound.at(_world(), "cast_bolt", from, -3.0 if grace > 0.0 else 0.0)


# --- Values: runes that answer a question --------------------------------------

## Works out what a value node means right now (sigil/rune_values.gd).
func _value(node, env: Dictionary):
	return RuneValues.of(self, node, env)


## The point in the world the mage is looking at: whatever is under the crosshair.
## The point floats a little off the surface, so a bolt reaches it instead of
## grazing the ground just short of it.
func gaze_point() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var screen_center := get_viewport().get_visible_rect().size / 2.0
	var origin := camera.project_ray_origin(screen_center)
	var direction := camera.project_ray_normal(screen_center)
	# Start the ray near the mage, not at the camera, so things between the
	# camera and the mage's back don't count.
	var start := origin + direction * origin.distance_to(caster.global_position) * 0.8
	var end := origin + direction * gaze_range
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [caster.get_rid()]
	var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] + hit["normal"] * 0.3 if not hit.is_empty() else end


## Swings a point around the mage by `degrees` (+ = to the mage's right), keeping its height.
func _turned(point: Vector3, degrees: float) -> Vector3:
	if degrees == 0.0:
		return point
	var offset := point - caster.global_position
	var flat := Vector3(offset.x, 0.0, offset.z).rotated(Vector3.UP, -deg_to_rad(degrees))
	return caster.global_position + flat + Vector3(0.0, offset.y, 0.0)


## The position of the creature nearest to `point` (not the mage), or `point` itself if none is in range.
func _nearest_creature_to(point: Vector3) -> Vector3:
	var best := point
	var best_distance := seek_range
	for creature in get_tree().get_nodes_in_group("creature"):
		var distance: float = creature.global_position.distance_to(point)
		if creature != caster and distance < best_distance:
			best_distance = distance
			best = creature.global_position + Vector3.UP * 0.3
	return best


## The creature nearest to `point` within `reach` (not the mage, and not one in `skip`), or null.
func _creature_near(point: Vector3, reach: float, skip: Array = []) -> Node3D:
	var best: Node3D = null
	var best_distance := reach
	for creature in get_tree().get_nodes_in_group("creature"):
		var distance: float = creature.global_position.distance_to(point)
		if creature != caster and not creature in skip and distance < best_distance:
			best_distance = distance
			best = creature
	return best


## Jumps from `from` to the nearest creature not yet visited, does `effect` there, and goes again.
func _bounce(effect, env: Dictionary, from, visited: Array, left: int) -> void:
	if from == null or left <= 0:
		return
	if visited.is_empty():   # whoever the bolt itself just hit does not count as a jump
		for creature in get_tree().get_nodes_in_group("creature"):
			if creature.global_position.distance_to(from) < 1.3:
				visited.append(creature)
	var next := _creature_near(from, bounce_range, visited)
	if next == null:
		return
	visited.append(next)
	var bolt := BOLT.instantiate()
	bolt.target = next.global_position + Vector3.UP * 0.6
	bolt.shooter = caster
	bolt.grace = 0.05
	bolt.speed = 22.0
	var essence := Runes.first_essence(effect)
	bolt.tint = Elements.INFO[essence]["color"] if essence != "" else Color(0.8, 0.8, 0.9)
	bolt.landed.connect(func(where: Vector3):
		_run(effect, _with(_with(env, "land", where), "above", false), 0.0)
		_bounce(effect, env, where, visited, left - 1))
	Elements.place(_world(), bolt, from + Vector3.UP * 0.4)
	Sound.at(_world(), "cast_bolt", from, -6.0, 1.3)


## Marks a creature. When it falls, `effect` happens where it fell (Intruder = that creature).
func _curse(victim: Node3D, effect, env: Dictionary) -> void:
	if not victim.has_signal("fell"):
		_fizzle(env)
		return
	# The mark: a dark ring turning over its head until it falls.
	var mark := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.26
	ring.outer_radius = 0.34
	ring.rings = 12
	ring.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.72, 0.35, 0.95)
	ring.material = material
	mark.mesh = ring
	mark.position.y = 2.25
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	victim.add_child(mark)
	mark.create_tween().set_loops().tween_property(mark, "rotation:x", TAU, 2.0).from(0.0)
	Sound.at(_world(), "frost", victim.global_position, -8.0, 0.6)
	victim.fell.connect(func(_who):
		if is_instance_valid(mark):
			mark.queue_free()
		_run(effect, _with(env, "it", victim), 0.0), CONNECT_ONE_SHOT)


# --- Small effects -------------------------------------------------------------------

## Shoves a creature. Others are shoved away from the mage; the mage is
## shoved away from where they are looking.
func _push(creature: Node3D) -> void:
	var away: Vector3
	if creature == caster:
		away = caster.global_position + Vector3.UP - gaze_point()
	else:
		away = creature.global_position - caster.global_position
		away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.UP
	creature.apply_push(away.normalized() * push_force + Vector3.UP * 2.5)
	_puff(creature.global_position + Vector3.UP * 0.8, 0.7, Color(0.94, 0.48, 0.64))


## The small grey puff of a spell part that had nothing to do.
func _fizzle(env: Dictionary) -> void:
	var where: Vector3 = env.get("land", hand.global_position + Vector3.UP * 0.3)
	_puff(where, 0.35, Color(0.6, 0.62, 0.68))
	Sound.at(_world(), "fizzle", where)


func _puff(where: Vector3, radius: float, color: Color) -> void:
	var puff := BURST.instantiate()
	puff.radius = radius
	puff.tint = color
	puff.spark_tint = Color(color.r, color.g, color.b) * 0.9
	Elements.place(_world(), puff, where)


# --- Small helpers ---------------------------------------------------------------

## A copy of `env` with one more thing known.
## The creatures in reach of the first burst in `node` (where it would go off now), not the mage.
func _in_reach(node, env: Dictionary) -> Array:
	var infuse: Variant = Runes.find(node, "infuse")
	var area: Variant = _value(infuse["k"][1], env) if infuse != null else null
	if area == null:
		return []
	var reach: float = area["r"] * 1.3 + 0.5
	return get_tree().get_nodes_in_group("creature").filter(func(c):
		return c != caster and c.has_signal("fell") and c.global_position.distance_to(area["pos"]) < reach)


## For a moment (shatter_window), if `victim` falls, `effect` happens where it fell.
func _watch_fall(victim: Node3D, effect, env: Dictionary) -> void:
	var on_fall := func(_who):
		if is_instance_valid(victim):
			var shards := SHARDS.new()
			shards.color = Seal.COLORS.get(Runes.first_essence(effect), Seal.COLORS["stamp"])
			Elements.place(_world(), shards, victim.global_position)
			_run(effect, _with(env, "land", victim.global_position + Vector3.UP * 0.3), 0.0)
	victim.fell.connect(on_fall, CONNECT_ONE_SHOT)
	await get_tree().create_timer(shatter_window, false).timeout
	if is_instance_valid(victim) and victim.fell.is_connected(on_fall):
		victim.fell.disconnect(on_fall)


## For a moment (siphon_window), if `victim` falls, the mage gets Runes.SIPHON_MANA back.
func _watch_siphon(victim: Node3D) -> void:
	var on_fall := func(_who):
		# Once per creature, however many repeats of the spell were watching it.
		if is_instance_valid(victim) and is_instance_valid(caster) and not victim.has_meta("siphoned"):
			victim.set_meta("siphoned", true)
			var book = caster.get("spellbook")
			if book != null:
				book.mana = minf(book.mana + Runes.SIPHON_MANA, book.mana_max)
			var spark := MANA_SPARK.new()
			spark.to = caster
			Elements.place(_world(), spark, victim.global_position + Vector3.UP * 0.8)
	victim.fell.connect(on_fall, CONNECT_ONE_SHOT)
	await get_tree().create_timer(siphon_window, false).timeout
	if is_instance_valid(victim) and victim.fell.is_connected(on_fall):
		victim.fell.disconnect(on_fall)


## The Delay mark's fuse: a ring closing in where the held spell's first burst will be.
func _fuse(node, env: Dictionary, essence: String) -> void:
	var infuse: Variant = Runes.find(node, "infuse")
	var area: Variant = _value(infuse["k"][1], env) if infuse != null else null
	var spot: Vector3 = area["pos"] if area != null else env.get("land", env["held"])
	var floor_point = Elements.ground_below(caster, spot)
	var fuse := FUSE.new()
	fuse.time = wait_delay
	fuse.radius = area["r"] if area != null else 1.0
	fuse.color = Seal.COLORS.get(essence, Seal.COLORS["stamp"])
	Elements.place(_world(), fuse, floor_point if floor_point != null else spot)


func _with(env: Dictionary, key: String, value) -> Dictionary:
	var copy := env.duplicate()
	copy[key] = value
	return copy


## Spell effects are added to the level, not to the mage, so they stay put when the mage moves.
func _world() -> Node:
	return caster.get_parent()
