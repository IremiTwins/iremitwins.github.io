extends SceneTree
# Headless playtest: load the main scene, cast seals, check the world responds.
# Run from the project folder:  godot --headless --path . -s tests/test_player.gd
# (Drawing with real mouse events cannot be simulated headless; that was checked in a browser.)

var failures := 0
var scene: Node
var p: CharacterBody3D
var book: Spellbook
var skels: Array = []

func check(label: String, ok: bool, detail: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + "  " + detail)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func of_script(name: String) -> Array:
	return scene.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with(name))

func zones(kind: String) -> Array:
	return get_nodes_in_group("zone").filter(func(z): return z.kind == kind)

## Puts a seal in a slot (the chosen one unless told otherwise).
func inscribe(parts: Dictionary, slot := -1) -> void:
	book.set_marks(book.active if slot < 0 else slot, InkWriter.ink_for(Seal.recipe(parts)))

## Puts a seal in the chosen slot and casts it with full mana.
func cast_seal(parts: Dictionary, wait := 20) -> bool:
	inscribe(parts)
	book.mana = book.mana_max
	p._cooldown = 0.0; p._casting = false
	var ok: bool = p.try_cast()
	await frames(wait)
	return ok

## Waits and returns where each burst happened.
func watch_bursts(frame_count: int) -> Array:
	var seen := {}
	var old := of_script("explosion.gd").map(func(b): return b.get_instance_id())   # still fading from earlier
	for i in frame_count:
		await physics_frame
		for b in of_script("explosion.gd"):
			if not b.get_instance_id() in old:
				seen[b.get_instance_id()] = b.global_position
	return seen.values()

## Clears the stage: no zones, pillars or wards, skeletons healthy and parked far apart.
func reset_stage() -> void:
	for z in get_nodes_in_group("zone"): z.expire()
	for n in of_script("pillar.gd") + of_script("ward.gd"): n.queue_free()
	for i in skels.size():
		skels[i]._respawn()
		skels[i].global_position = Vector3(-30 + i * 6, 0, 30)
		skels[i].velocity = Vector3.ZERO
	p.global_position = Vector3.ZERO; p.velocity = Vector3.ZERO
	await frames(20)

## Stands a skeleton somewhere, still.
func place(index: int, where: Vector3) -> CharacterBody3D:
	skels[index].global_position = where
	skels[index].velocity = Vector3.ZERO
	return skels[index]

func pour(essence: String, where: Vector3, radius := 1.5) -> void:
	Elements.infuse(p, essence, where + Vector3.UP * 0.3, radius)

func _initialize() -> void:
	Spellbook.use_saves = false
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await frames(90)
	p = scene.get_node("Player")
	book = p.spellbook
	var anim: AnimationPlayer = p.get_node("Visual/Mage/AnimationPlayer")
	var board = scene.get_node("Inscription/Board")
	for i in 6:
		skels.append(scene.get_node("Skeleton%d" % (i + 1)))
		skels[i].walk_speed = 0.0  # keep them still until the walking test
	var tutorial: Tutorial = scene.get_node("Tutorial")
	book.notes["lessons_hidden"] = true   # the lessons get their own section below
	p.cast_seconds_min = 0.25; p.cast_seconds_max = 0.25   # spells leave at once, as these checks expect; the cast bar has its own section
	book.notes["board"] = "ink"           # most of the board checks draw by hand; pieces get their own section
	# Regression: everything a spell adds to the level must already be in its place
	# the moment it appears (sparks used to fly from the centre of the world).
	var born_at_centre: Array = []
	scene.child_entered_tree.connect(func(node: Node):
		if node is Node3D and node.get_script() != null and node.position.length() < 0.01:
			# At the centre as it appears. That is only right if it stays there.
			(func(): if is_instance_valid(node) and node.position.length() > 0.5: born_at_centre.append(node.get_script().resource_path.get_file())).call_deferred())
	check("settles on floor, idle", p.is_on_floor() and anim.current_animation == "Idle")
	check("five starting seals", book.slots.map(func(s): return s["name"]) == ["Fire bolt", "Storm pool bolt", "Wind burst", "Earth burst", "Frost ward"], str(book.slots.map(func(s): return s["name"])))

	# --- Casting and mana ------------------------------------------------------------
	var gaze: Vector3 = p.spell_caster.gaze_point()
	check("fire bolt cast starts", p.try_cast())
	check("mana spent (8)", absf((60.0 - book.mana) - 8.0) < 0.5)
	await frames(17)
	check("the seal flashes in front of the mage", of_script("seal_flash.gd").size() == 1)
	var bursts := await watch_bursts(90)
	check("it bursts where the mage is looking", bursts.size() == 1 and bursts[0].distance_to(gaze) < 1.0, str(bursts))
	check("fire leaves flames on the ground for a moment", zones("flames").size() == 1)
	inscribe({"fire": 3, "rows": [0.0], "arrows": [-30.0, 0.0, 30.0]})
	book.mana = book.mana_max; p._cooldown = 0.0
	check("a seal that costs more than you can hold is refused, and says how to fix it", not p.try_cast() and p.message.contains("Press ="), p.message)
	book.step_mana_max(1)
	check("= raises the mana you can hold", book.mana_max == 80.0)
	for i in 8: book.step_mana_max(1)
	check("steps get bigger as it grows (20s to 200, then 100s)", book.mana_max == 400.0, str(book.mana_max))
	book.step_mana_max(-1); book.step_mana_max(-1); book.step_mana_max(-1)
	check("- lowers it the same way", book.mana_max == 180.0, str(book.mana_max))
	book.toggle_unlimited()
	p._cooldown = 0.0
	check("with unlimited mana the costly seal casts", p.try_cast())
	bursts = await watch_bursts(150)
	check("3 bolts x a row of 5 = 15 bursts", bursts.size() == 15, "bursts=%d" % bursts.size())
	book.toggle_unlimited()
	while book.mana_max > 60.0: book.step_mana_max(-1)

	# --- How the essences react ---------------------------------------------------------
	await reset_stage()
	var spot := Vector3(0, 0, -8)
	var a := place(0, spot)
	await frames(10)
	pour("fire", spot)
	check("fire burns: 1 damage now", a._health_left == 5 and a.status.burning > 0.0)
	await frames(100)
	check("...and more as it keeps burning", a._health_left <= 4, "health=%d" % a._health_left)

	await reset_stage()
	a = place(0, spot); await frames(10)
	pour("water", spot)
	check("water soaks and leaves a puddle", a.status.wet > 0.0 and a._health_left == 6 and zones("puddle").size() == 1)
	pour("fire", spot)
	check("fire on something wet only dries it; the puddle boils to steam", a._health_left == 6 and a.status.wet == 0.0 and zones("steam").size() == 1 and zones("puddle").size() == 0)
	place(0, spot)
	await frames(40)
	check("steam scalds whoever stands in it, once", a._health_left == 5, "health=%d" % a._health_left)
	pour("frost", spot)
	check("frost settles steam back into a puddle", zones("steam").size() == 0 and zones("puddle").size() == 1)

	await reset_stage()
	a = place(0, spot); await frames(10)
	pour("frost", spot)
	check("frost chills: half speed, no damage", a.status.chilled > 0.0 and a.status.speed_factor() == 0.5 and a._health_left == 6)
	pour("frost", spot)
	check("frost on something already chilled freezes it solid", a.status.frozen > 0.0 and not a.status.can_move())
	pour("wind", spot + Vector3(0.5, 0, 0))
	check("wind on something frozen shatters it: 3 damage", a._health_left == 3 and a.status.frozen == 0.0, "health=%d" % a._health_left)

	await reset_stage()
	a = place(0, spot); await frames(10)
	pour("water", spot); pour("frost", spot)
	check("water then frost: frozen at once, and the puddle is ice", a.status.frozen > 0.0 and zones("ice").size() == 1)
	pour("fire", spot)
	check("fire thaws it (left wet, unhurt) and melts the ice", a.status.frozen == 0.0 and a.status.wet > 0.0 and a._health_left == 6 and zones("ice").size() == 0 and zones("puddle").size() == 1)

	await reset_stage()
	a = place(0, spot)
	var b := place(1, spot + Vector3(4.5, 0, 0))   # outside the burst, inside leaping range
	var c := place(2, spot + Vector3(20, 0, 0))    # far away
	await frames(10)
	a.status.soak(); b.status.soak(); c.status.soak()
	pour("lightning", spot)
	check("lightning on something wet: 2 damage and a stun", a._health_left == 4 and a.status.stunned > 0.0)
	check("...and it leaps to another wet creature nearby", b._health_left == 4, "health=%d" % b._health_left)
	check("...but not to one far away", c._health_left == 6)
	check("a streak is drawn for each strike", of_script("arc.gd").filter(func(arc): return is_equal_approx(arc.width, 0.07)).size() == 2)

	await reset_stage()
	pour("water", spot, 2.75)
	a = place(0, spot + Vector3(2.3, 0, 0))   # in the puddle
	await frames(30)
	pour("lightning", spot + Vector3(-2.0, 0, 0), 1.5)   # touches the puddle's far side
	check("lightning runs through a puddle to whoever stands in it", a._health_left == 4, "health=%d" % a._health_left)

	await reset_stage()
	pour("fire", spot)
	var flames_before: float = zones("flames")[0].radius
	pour("wind", spot)
	check("wind fans flames wider", zones("flames").size() == 1 and zones("flames")[0].radius > flames_before * 1.4)
	pour("water", spot)
	check("water puts flames out", zones("flames").size() == 0)

	await reset_stage()
	a = place(0, spot); await frames(10)
	var crate: RigidBody3D = scene.get_node("Crates/Crate1")
	crate.global_position = spot + Vector3(0.3, 0.4, 0.5); crate.linear_velocity = Vector3.ZERO
	await frames(20)
	pour("earth", spot)
	await frames(90)
	check("earth: a pillar pushes up and lifts the skeleton on top of it, hurting it", of_script("pillar.gd").size() == 1 and a.global_position.y > 2.0 and a.is_on_floor() and a._health_left == 5, "y=%.2f health=%d" % [a.global_position.y, a._health_left])
	check("...and lifts loose things too", crate.global_position.y > 1.5, "crate y=%.2f" % crate.global_position.y)

	# --- Seals: forms ---------------------------------------------------------------------
	await reset_stage()
	book.active = 3
	await cast_seal({"earth": 1}, 150)
	check("earth under your own feet lifts you onto the pillar", p.global_position.y > 2.0 and p.is_on_floor(), "y=%.2f" % p.global_position.y)
	await reset_stage()

	gaze = p.spell_caster.gaze_point()
	await cast_seal({"earth": 1, "rows": [90.0], "arrows": [0.0]}, 1)
	await watch_bursts(110)
	var pillars := of_script("pillar.gd")
	pillars.sort_custom(func(x, y): return x.global_position.x < y.global_position.x)
	check("a line right through + a line out: a wall of 5 pillars across your view", pillars.size() == 5 and pillars[4].global_position.x - pillars[0].global_position.x > 6.0 and absf(pillars[0].global_position.z - pillars[4].global_position.z) < 0.5, "n=%d" % pillars.size())
	await reset_stage()
	pour("earth", Vector3(0.7, 0, -3.5))   # a pillar between the mage and where they look
	await frames(80)
	await cast_seal({"fire": 1, "arrows": [0.0]}, 1)
	bursts = await watch_bursts(100)
	check("a pillar is cover: a bolt stops on it", bursts.size() == 1 and bursts[0].z > -4.0, str(bursts))
	await reset_stage()

	await cast_seal({"fire": 1, "arrows": [-40.0, 0.0, 40.0]}, 1)
	bursts = await watch_bursts(120)
	bursts.sort_custom(func(x, y): return x.x < y.x)
	check("three lines out: three bolts, left / ahead / right", bursts.size() == 3 and bursts[0].x < -2.0 and bursts[2].x > 2.0, str(bursts))

	await cast_seal({"wind": 1, "dots": 2, "arrows": [0.0]}, 1)
	var first_seen := -1; var last_seen := -1; var count := {}
	var fading := of_script("explosion.gd").map(func(b): return b.get_instance_id())
	for i in 200:
		await physics_frame
		for burst in of_script("explosion.gd"):
			if not count.has(burst.get_instance_id()) and not burst.get_instance_id() in fading:
				count[burst.get_instance_id()] = true
				if first_seen < 0: first_seen = i
				last_seen = i
	check("two dots: the burst happens 3 times, a beat apart", count.size() == 3 and last_seen - first_seen > 70, "bursts=%d over %d frames" % [count.size(), last_seen - first_seen])

	await reset_stage()
	gaze = p.spell_caster.gaze_point()
	a = place(0, gaze + Vector3(-3.0, -0.3, 2.0))
	await frames(10)
	await cast_seal({"lightning": 1, "eye": true, "arrows": [0.0]}, 1)
	bursts = await watch_bursts(100)
	check("a small loop: the bolt seeks the nearest creature, not the crosshair", bursts.size() == 1 and bursts[0].distance_to(a.global_position) < 1.2 and a._health_left == 5, str(bursts))

	await reset_stage()
	gaze = p.spell_caster.gaze_point()
	book.active = 4
	await cast_seal({"frost": 1, "ward": true, "arrows": [0.0]}, 25)
	var wards := of_script("ward.gd")
	check("a ring inside + a line out: a ward on the ground where the mage looks", wards.size() == 1 and wards[0].global_position.distance_to(gaze) < 0.5)
	a = place(0, wards[0].global_position + Vector3(1, 0, 0)); await frames(12)
	check("a skeleton stepping in sets it off and is chilled", wards[0].charges == 2 and a.status.chilled > 0.0)
	wards[0].queue_free()

	# --- Seals: chains --------------------------------------------------------------------
	await reset_stage()
	p.global_position = Vector3(0, 0, 30); await frames(70)   # open ground; let earlier bursts fade
	gaze = p.spell_caster.gaze_point()
	inscribe({"fire": 1, "arrows": [-90.0, 90.0]}, 1)                  # slot 2: fire to the left and right
	inscribe({"wind": 1, "arrows": [0.0], "tokens": [1]}, 0)           # slot 1: a wind bolt that then sets off slot 2
	book.active = 0
	check("a chained seal costs more than its two parts", book.slots[0]["cost"] > 8 + book.slots[1]["cost"] - 1, "cost=%d" % book.slots[0]["cost"])
	while book.mana_max < book.slots[0]["cost"]: book.step_mana_max(1)
	book.mana = book.mana_max; p._cooldown = 0.0
	p.try_cast()
	bursts = await watch_bursts(160)
	bursts.sort_custom(func(x, y): return x.x < y.x)
	check("chain: the wind bolt lands, then slot 2's fire flies left and right from there", bursts.size() == 3 and bursts[1].distance_to(gaze) < 1.0 and absf(bursts[0].x - (gaze.x - 6.0)) < 1.0 and absf(bursts[2].x - (gaze.x + 6.0)) < 1.0, str(bursts))
	inscribe({"fire": 1, "tokens": [0]}, 1)   # now slot 2 chains back to slot 1: a loop
	check("two seals that chain to each other fizzle at the loop instead of running forever", Runes.hole_count(book.slots[0]["tree"]) == 1 and book.slots[0]["cost"] < 500, "cost=%d" % book.slots[0]["cost"])
	while book.mana_max > 60.0: book.step_mana_max(-1)

	# --- Skeletons ---------------------------------------------------------------------------
	await reset_stage()
	a = place(0, Vector3(6, 0, 0))
	a.walk_speed = 1.0
	await frames(240)
	check("skeleton walks to about 3 m and stops", absf(a.global_position.distance_to(p.global_position) - 3.0) < 0.3)
	a.hurt(6)
	await frames(65)
	check("out of health: it falls and rests on the floor", a._down and not a.is_in_group("creature") and absf(a.global_position.y) < 0.2)
	a.walk_speed = 0.0
	await frames(330)
	check("it gets back up at its start", not a._down and a._health_left == 6)

	# --- Inscription board -----------------------------------------------------------------
	book.active = 2
	p.open_inscription()
	await process_frame
	check("board opens and pauses the world", board.visible and paused)
	board._input(_key(KEY_X))
	_draw_stroke(board, _circle(Vector2(200, 210), 110))
	check("a circle alone: no spell, and it says what is missing", not Seal.is_complete(board._reading["recipe"]) and board._reading["notes"][0].begins_with("The circle is empty"))
	_draw_stroke(board, _shape("earth", Vector2(200, 205), 50))
	check("circle + earth reads as a burst around you", SealWords.describe(board._reading["recipe"]) == "A small burst of earth around you.", SealWords.describe(board._reading["recipe"]))
	_draw_stroke(board, [Vector2(60, 250), Vector2(200, 252), Vector2(340, 249)])
	check("a line right through: a row", board._reading["recipe"]["rows"] == [90.0], str(board._reading["recipe"]["rows"]))
	_draw_stroke(board, [Vector2(200, 150), Vector2(201, 100), Vector2(199, 50)])
	check("a line out: now the row flies", SealWords.describe(board._reading["recipe"]).begins_with("A bolt flies where you look and lands in a row"))
	_draw_stroke(board, [Vector2(230, 170)])
	check("a tap is a dot", board._reading["recipe"]["dots"] == 1)
	_draw_stroke(board, _circle(Vector2(170, 165), 12))
	check("a small loop is an eye", board._reading["recipe"]["eye"])
	board._pointer = Vector2(200, 270)
	board._input(_key(KEY_3))
	check("pressing the slot's own number is refused", board._reading["recipe"]["tokens"].is_empty() and board._status.contains("cannot hold itself"))
	board._input(_key(KEY_1))
	check("pressing another slot's number chains it in", board._reading["recipe"]["tokens"] == [0])
	_draw_stroke(board, [Vector2(60, 330), Vector2(90, 360), Vector2(60, 370), Vector2(100, 330), Vector2(70, 340), Vector2(110, 380), Vector2(80, 330)])
	board._input(_key(KEY_Z))
	check("Z undoes a scribble", board._marks.size() == 7)
	var held: float = book.mana_max
	board._input(_key(KEY_EQUAL))
	check("= works on the board too", book.mana_max > held)
	board._input(_key(KEY_MINUS))
	board._input(_key(KEY_ENTER))
	await process_frame
	check("Enter seals: world resumes, slot holds the new seal", not board.visible and not paused and book.slots[2]["name"] == "Earth bolt" and book.slots[2]["reading"]["recipe"]["tokens"] == [0], book.slots[2]["name"])
	p.open_inscription(); await process_frame
	board._input(_key(KEY_X)); board._input(_key(KEY_ESCAPE)); await process_frame
	check("Esc cancels: slot unchanged", book.slots[2]["name"] == "Earth bolt" and not paused)

	# --- Blends: two essences in one seal make a new element ------------------------------------
	var mid := Vector3(0, 0, -6)
	var s: CharacterBody3D
	await reset_stage(); s = place(0, mid); await frames(3); pour("steam", mid); await frames(40)
	check("steam (fire + water): a cloud that scalds whoever is in it", s._health_left == 5 and zones("steam").size() == 1 and zones("flames").is_empty())
	await reset_stage(); s = place(0, mid); await frames(3); pour("firestorm", mid); await frames(10)
	check("firestorm (fire + wind): sets alight, hurls, and burns wider than plain fire", s.status.burning > 0.0 and s._health_left == 5 and s.global_position.distance_to(mid) > 0.3 and zones("flames")[0].radius > 2.0, "r=%.2f" % zones("flames")[0].radius)
	await reset_stage(); s = place(0, mid); await frames(3); pour("magma", mid); await frames(40)
	check("magma (fire + earth): a pool that burns and traps", zones("magma").size() == 1 and s.status.burning > 0.0 and s.status.mired > 0.0 and is_equal_approx(s.status.speed_factor(), 0.3))
	await reset_stage(); s = place(0, mid); await frames(3); pour("rupture", mid); await frames(10)
	check("rupture (fire + frost): 2 damage and a hard blast, nothing left behind", s._health_left == 4 and get_nodes_in_group("zone").is_empty() and s.global_position.distance_to(mid) > 0.3)
	await reset_stage(); s = place(0, mid); place(1, mid + Vector3(1.4, 0, 0)); await frames(3); pour("plasma", mid); await frames(10)
	check("plasma (fire + lightning): 3 damage and a stun, but only close in", s._health_left == 3 and s.status.stunned > 0.0 and skels[1]._health_left == 6, "far=%d" % skels[1]._health_left)
	await reset_stage(); s = place(0, mid); await frames(3); pour("ice", mid); await frames(10)
	check("ice (water + frost): frozen solid in one go, ice underfoot", s.status.frozen > 0.0 and s._health_left == 6 and zones("ice").size() == 1)
	await reset_stage(); s = place(0, mid); await frames(3); pour("rain", mid); await frames(10)
	var rain_radius: float = zones("rain")[0].radius
	await frames(600)
	check("rain (water + wind): wide, and keeps things wet long after a splash would dry", rain_radius > 2.0 and s.status.wet > 5.0, "r=%.2f wet=%.1f" % [rain_radius, s.status.wet])
	await reset_stage(); s = place(0, mid); await frames(3); pour("stormpool", mid); await frames(10)
	var after_first: int = s._health_left
	await frames(200)
	check("storm pool (water + lightning): shocks at once, then again and again", after_first == 5 and s._health_left < 5 and s.status.wet > 0.0, "health=%d" % s._health_left)
	await reset_stage(); s = place(0, mid); await frames(3); pour("mud", mid); await frames(40)
	check("mud (water + earth): whoever is in it can barely walk", zones("mud").size() == 1 and is_equal_approx(s.status.speed_factor(), 0.3))
	await reset_stage(); s = place(0, mid); await frames(3); pour("blizzard", mid); await frames(10)
	var chilled_first: bool = s.status.chilled > 0.0 and s.status.frozen <= 0.0
	await frames(150)
	check("blizzard (frost + wind): chills, then freezes whoever stays in it", chilled_first and s.status.frozen > 0.0)
	await reset_stage(); s = place(0, mid); await frames(3); pour("hail", mid); await frames(10)
	check("hail (frost + lightning): 2 damage and chilled", s._health_left == 4 and s.status.chilled > 0.0)
	await reset_stage(); s = place(0, mid); await frames(3); pour("glacier", mid); await frames(40)
	check("glacier (frost + earth): a tall pillar of ice lifts it, frozen", s.status.frozen > 0.0 and s.global_position.y > 3.0 and of_script("pillar.gd")[0].icy, "y=%.2f" % s.global_position.y)
	await reset_stage(); s = place(0, mid); place(1, mid + Vector3(2.0, 0, 0)); await frames(3); pour("thunderclap", mid); await frames(10)
	check("thunderclap (wind + lightning): a long stun, reaching past the seal's own size", s.status.stunned > 2.0 and s._health_left == 5 and skels[1].status.stunned > 2.0)
	await reset_stage(); s = place(0, Vector3(0, 0, -9)); await frames(3)
	Elements.infuse(p, "boulder", Vector3(0, 0.3, -3), 1.5, Vector3.FORWARD); await frames(5)
	var rocks := of_script("boulder.gd")
	await frames(90)
	check("boulder (wind + earth): a rock rolls the way the spell was heading and flattens what it meets", rocks.size() == 1 and s._health_left == 4, "health=%d" % s._health_left)
	await frames(600)
	check("...and crumbles after a while", of_script("boulder.gd").is_empty())
	await reset_stage(); s = place(0, mid + Vector3(2.5, 0, 0)); place(1, mid + Vector3(-2.5, 0, 0)); await frames(3); pour("lodestone", mid); await frames(50)
	check("lodestone (lightning + earth): drags everything in reach to one point", s.global_position.distance_to(mid) < 1.6 and skels[1].global_position.distance_to(mid) < 1.6 and s._health_left == 6, "%.2f %.2f" % [s.global_position.distance_to(mid), skels[1].global_position.distance_to(mid)])

	# A drawn seal with two essences casts the blend, and the mage remembers finding it.
	await reset_stage()
	check("no blends found to begin with", book.notes["found"].is_empty())
	await cast_seal({"fire": 1, "water": 1, "arrows": [0.0]}, 90)
	check("a fire + water seal casts steam, not fire then water", zones("steam").size() == 1 and zones("flames").is_empty() and zones("puddle").is_empty())
	check("...and it is noted as a new blend", book.notes["found"] == ["steam"] and p.message.contains("New blend: Steam"), p.message)
	await cast_seal({"fire": 1, "water": 1, "arrows": [0.0]}, 30)
	check("...once only", book.notes["found"] == ["steam"])

	# Nothing under it: no patch hanging in the air, no pillar from nowhere.
	await frames(60)
	await reset_stage()
	pour("magma", Vector3(60, 0, 60)); pour("earth", Vector3(60, 0, 60)); await frames(10)
	check("off the edge of the world nothing is left hanging in the air", get_nodes_in_group("zone").is_empty() and of_script("pillar.gd").is_empty(), "%s %s" % [get_nodes_in_group("zone").map(func(z): return [z.kind, z.global_position]), of_script("pillar.gd").size()])

	# A chained bolt starts inside whatever the first one hit. It must still fly.
	await reset_stage()
	await frames(70)
	s = place(0, Vector3(0.7, 0, -6)); await frames(5)
	inscribe({"fire": 1, "arrows": [0.0]}, 1)
	p.spellbook.active = 0
	inscribe({"wind": 1, "arrows": [0.0], "tokens": [1]})
	book.toggle_unlimited(); p._cooldown = 0.0; p._casting = false; p.try_cast()
	bursts = await watch_bursts(120)
	book.toggle_unlimited()
	bursts.sort_custom(func(a, b): return a.z > b.z)
	check("a chained bolt leaves the creature the first one hit and flies on", bursts.size() == 2 and bursts[0].distance_to(bursts[1]) > 3.0, str(bursts))

	check("everything a spell adds appears in its place, never at the centre of the world", born_at_centre.is_empty(), str(born_at_centre))

	# --- The camera ---------------------------------------------------------------------------
	await reset_stage()
	var arm: SpringArm3D = p.get_node("CameraPivot/SpringArm3D")
	place(0, Vector3(0, 0, 2.5)); await frames(20)
	check("a creature behind the mage does not shove the camera forward", arm.get_hit_length() > 4.0, "%.2f" % arm.get_hit_length())
	pour("earth", Vector3(0, 0, 2.5)); await frames(40)
	check("...but a pillar there does", arm.get_hit_length() < 3.5, "%.2f" % arm.get_hit_length())

	# --- Loose things come back -------------------------------------------------------------
	var loose: RigidBody3D = scene.get_node("Crates").get_child(0)
	var crate_home: Vector3 = loose._start.origin
	loose.global_position = Vector3(200, 0, 200); loose.sleeping = false
	await frames(200)
	check("a loose thrown off the world comes back", loose.global_position.distance_to(crate_home) < 1.0, "%s home %s" % [loose.global_position, crate_home])

	# --- Health bars ---------------------------------------------------------------------------
	await reset_stage()
	check("skeletons report their health for the HUD's bars", skels[0].health_fraction() == 1.0 and skels[0].bar_position().y > 1.5)

	# --- Lessons --------------------------------------------------------------------------------
	await reset_stage()
	book.notes["lessons_hidden"] = false
	check("lessons run for a new mage", tutorial.running() and tutorial.index() == 0)
	p.spellbook.active = 3
	var before_lesson: String = book.slots[3]["name"]
	p.open_inscription(); await process_frame
	check("during a lesson the board still opens on the slot's own seal", not board._marks.is_empty() and SealWords.short_name(board._reading["recipe"]) == before_lesson and board._lesson == 0)
	board._input(_key(KEY_ENTER)); await process_frame
	check("sealing it unchanged keeps it", book.slots[3]["name"] == before_lesson)
	p.spellbook.active = 2   # the wind burst: it happens to fit lesson 1 as it stands
	p.open_inscription(); await process_frame
	board._input(_key(KEY_ENTER)); await process_frame
	check("a seal that was already there does not pass a lesson", tutorial.index() == 0)
	p.spellbook.active = 3
	p.open_inscription(); await process_frame
	board._input(_key(KEY_X))
	check("X empties the board, and the lesson's seal shows faintly to trace", board._marks.is_empty() and board._ghost_marks.size() >= 2)
	board._input(_key(KEY_ESCAPE)); await process_frame
	check("Esc keeps the slot's old seal", book.slots[3]["name"] == before_lesson and tutorial.index() == 0)
	p.open_inscription(); await process_frame
	board._input(_key(KEY_X))
	board._input(_key(KEY_BACKSPACE)); await process_frame
	check("Backspace cancels too (Esc can end full screen in a browser)", not board.visible and book.slots[3]["name"] == before_lesson)
	p.open_inscription(); await process_frame
	board._input(_key(KEY_X))
	_draw_stroke(board, _circle(Vector2(200, 200), 110)); _draw_stroke(board, _shape("wind", Vector2(200, 200), 46)); _draw_stroke(board, _circle(Vector2(200, 200), 80))
	board._input(_key(KEY_ENTER)); await process_frame
	check("a seal that misses the point does not pass the lesson", tutorial.index() == 0 and book.slots[3]["name"] == "Wind ward", book.slots[3]["name"])
	for i in Tutorial.LESSONS.size():
		p.open_inscription(); await process_frame
		board._input(_key(KEY_X))
		for mark in board._ghost_marks:   # trace the example
			BoardInk.add_mark(board, mark.duplicate(true))
		var shown_done: bool = board._lesson_passed()
		board._input(_key(KEY_ENTER)); await process_frame
		check("lesson %d: tracing its seal passes it" % (i + 1), shown_done and tutorial.index() == i + 1 and p.message != "", p.message)
	check("after the last lesson they are finished", tutorial.finished() and not tutorial.running())
	p.open_inscription(); await process_frame
	check("...and the board opens on the slot's own seal again", not board._marks.is_empty() and board._lesson == -1)
	board._input(_key(KEY_ESCAPE)); await process_frame
	tutorial.toggle()
	check("T starts them again", tutorial.running() and tutorial.index() == 0)
	tutorial.toggle()
	check("T puts them away", not tutorial.running())

	# --- The board with pieces instead of ink ---------------------------------------------------
	book.notes["lessons_hidden"] = true
	book.notes["board"] = "pieces"
	p.spellbook.active = 2
	inscribe({"wind": 1})
	p.open_inscription(); await process_frame
	check("pieces: the board opens on the slot's seal", board._mode == "pieces" and board._recipe["wind"] == 1)
	board._input(_key(KEY_X))
	check("pieces: X empties the circle but keeps it", board._marks.size() == 1 and not Seal.is_complete(board._reading["recipe"]))
	BoardMouse.add_piece(board, "essence", "fire"); BoardMouse.add_piece(board, "essence", "water"); BoardMouse.add_piece(board, "arrow")
	check("pieces: fire, water and a line out read as a steam bolt", SealWords.short_name(board._reading["recipe"]) == "Steam bolt", SealWords.short_name(board._reading["recipe"]))
	BoardMouse.add_piece(board, "essence", "earth")
	check("pieces: a third kind of essence is refused, with a reason", board._recipe["earth"] == 0 and board._status.contains("two essences"))
	BoardMouse.add_piece(board, "arrow"); BoardMouse.add_piece(board, "arrow")
	check("pieces: more lines out fan to either side", board._reading["recipe"]["arrows"].size() == 3 and board._recipe["arrows"] == [0.0, -30.0, 30.0], str(board._recipe["arrows"]))
	# Drag the tip of the first line (straight up) round to the right.
	var tip: Vector2 = BoardLayout.to_screen(board, Vector2(200, 208 - 150))
	board._input(_mouse_button(tip, true)); board._input(_mouse_move(BoardLayout.to_screen(board, Vector2(330, 208)))); board._input(_mouse_button(BoardLayout.to_screen(board, Vector2(330, 208)), false))
	check("pieces: dragging a line's tip aims it", board._recipe["arrows"].has(90.0) and not board._recipe["arrows"].has(0.0) and is_equal_approx(absf(board._reading["recipe"]["arrows"].max()), 90.0), str(board._reading["recipe"]["arrows"]))
	board._input(_key(KEY_Z))
	check("pieces: Z undoes the drag", board._recipe["arrows"].has(0.0), str(board._recipe["arrows"]))
	BoardMouse.add_piece(board, "stamp", "fork"); BoardMouse.add_piece(board, "stamp", "curse"); BoardMouse.add_piece(board, "stamp", "curse")
	check("pieces: a stamp is clicked on, and clicked off again", board._reading["recipe"]["fork"] and not board._reading["recipe"]["curse"])
	BoardMouse.add_piece(board, "stamp", "fork")
	board._input(_key(KEY_E))
	check("E loads an example seal to take apart", SealWords.short_name(board._reading["recipe"]) == SealWords.short_name(Seal.recipe(Seal.EXAMPLES[0]["seal"])) and board._status.contains("Wildfire"))
	board._input(_key(KEY_Z))
	BoardMouse.add_piece(board, "ward"); BoardMouse.add_piece(board, "eye"); BoardMouse.add_piece(board, "dot"); BoardMouse.add_piece(board, "dot"); BoardMouse.add_piece(board, "row"); BoardMouse.add_piece(board, "token", 0); BoardMouse.add_piece(board, "token", 2)
	var full: Dictionary = board._reading["recipe"]
	check("pieces: every kind of piece reads back as itself", full["ward"] and full["eye"] and full["dots"] == 2 and full["rows"].size() == 1 and full["tokens"] == [0] and full["arrows"].size() == 3, str(full))
	check("pieces: a seal cannot chain itself", board._status.contains("cannot hold itself"))
	# Right-click the fire mark in the circle.
	var fire_mark: Dictionary = board._marks.filter(func(m): return m["k"] == "glyph" and m["rune"] == "fire")[0]
	board._input(_mouse_button(BoardLayout.to_screen(board, fire_mark["c"]), true, MOUSE_BUTTON_RIGHT))
	check("pieces: right click takes a piece out", board._recipe["fire"] == 0 and board._recipe["water"] == 1)
	# Click a piece in the side column with the real mouse path.
	var layout: Vector2 = BoardLayout.layout_origin(board)
	var frost_at: Vector2 = BoardColumns.essence_box(board, layout, 1).get_center()
	board._input(_mouse_move(frost_at)); board._input(_mouse_button(frost_at, true)); board._input(_mouse_button(frost_at, false))
	check("pieces: clicking an essence in the side column adds it (water + frost = ice)", board._recipe["frost"] == 1 and Seal.element_of(board._reading["recipe"]) == "ice")
	board._input(_mouse_button(frost_at, true)); board._input(_mouse_button(Vector2(5, 5), false))
	check("pieces: a piece let go away from the circle is not added", board._recipe["frost"] == 1)
	board._input(_key(KEY_TAB))
	check("Tab switches to drawing by hand and keeps the seal", board._mode == "ink" and book.notes["board"] == "ink" and board._reading["recipe"]["frost"] == 1)
	_draw_stroke(board, _shape("frost", Vector2(200, 262), 30))
	board._input(_key(KEY_TAB))
	check("Tab back to pieces takes hand-drawn marks along", board._mode == "pieces" and board._recipe["frost"] == 2)
	board._input(_key(KEY_ENTER)); await process_frame
	check("pieces: the seal is sealed into the slot", book.slots[2]["tree"] != null and book.slots[2]["reading"]["recipe"]["frost"] == 2, book.slots[2]["name"])
	# Lessons with pieces.
	book.notes["lessons_hidden"] = false
	book.notes["lesson"] = 0
	for i in Tutorial.LESSONS.size():
		p.open_inscription(); await process_frame
		board._input(_key(KEY_X))
		var want: Dictionary = tutorial.example(p.spellbook.active)
		var pointed: Array = BoardColumns.wanted(board)
		check("pieces: lesson %d points at what to click" % (i + 1), not pointed.is_empty() and pointed.all(func(piece): return piece["kind"] in ["essence", "arrow", "row", "dot", "ward", "eye", "token", "stamp"]), str(pointed))
		for essence in Elements.ESSENCES:
			for n in want[essence]: BoardMouse.add_piece(board, "essence", essence)
		for n in want["arrows"].size(): BoardMouse.add_piece(board, "arrow")
		for n in want["rows"].size(): BoardMouse.add_piece(board, "row")
		for n in want["dots"]: BoardMouse.add_piece(board, "dot")
		if want["ward"]: BoardMouse.add_piece(board, "ward")
		if want["eye"]: BoardMouse.add_piece(board, "eye")
		for slot in want["tokens"]: BoardMouse.add_piece(board, "token", slot)
		for stamp in Seal.TRAITS:
			if want[stamp]: BoardMouse.add_piece(board, "stamp", stamp)
		check("pieces: lesson %d points at nothing once its seal is in place" % (i + 1), BoardColumns.wanted(board).is_empty(), str(BoardColumns.wanted(board)))
		board._input(_key(KEY_ENTER)); await process_frame
		check("pieces: lesson %d can be passed by clicking" % (i + 1), tutorial.index() == i + 1, tutorial.instruction() if not tutorial.finished() else "")
	book.notes["lessons_hidden"] = true

	# --- The cast bar: casting takes time, and beats along it can change the spell -------------------
	await frames(200)
	await reset_stage()
	p.cast_seconds_min = 0.7; p.cast_seconds_max = 2.6
	book.unlimited = false
	p.spellbook.active = 0
	inscribe({"fire": 1, "arrows": [0.0]})
	await start_cast()
	check("a cheap seal casts quickly and has one beat", is_equal_approx(p._cast_length, 0.7 + 8 * 0.02) and p.beats.list.size() == 1 and not p.cast_view().is_empty(), "%.2f" % p._cast_length)
	await frames(30)
	check("the spell has not left yet half-way along the bar", of_script("bolt.gd").is_empty() and p._casting)
	await frames(40)
	check("...and leaves when the bar is full", zones("flames").size() + of_script("bolt.gd").size() >= 1 and p.cast_view().is_empty())
	inscribe({"earth": 3, "rows": [90.0, 0.0], "dots": 4, "arrows": [-30.0, 0.0, 30.0], "ward": true})
	book.mana_max = 2000.0
	await start_cast()
	check("a costly seal takes longer and has three beats", is_equal_approx(p._cast_length, 2.6) and p.beats.list.size() == 3, "%.2f cost %d" % [p._cast_length, book.slots[0]["cost"]])
	await frames(260); await reset_stage()
	book.mana_max = 60.0

	inscribe({"fire": 1, "arrows": [0.0]})
	await start_cast(); await until_beat(0)
	var mana_then: float = book.mana
	var length_then: float = p._cast_length
	p._beat_press("perfect")
	check("the cast button on the beat: mana back, a faster cast, one size bigger, and it is shown", is_equal_approx(book.mana - mana_then, 2.0) and p._cast_length < length_then - 0.1 and p.beats.list[0]["state"] == "hit"
		and p._cast_recipe["fire"] == 2 and p.beat_pop["text"] == "PERFECT, BIGGER!" and p.beat_pop["time"] > 0.5, "mana +%.1f, %.2f -> %.2f" % [book.mana - mana_then, length_then, p._cast_length])
	await frames(120); await reset_stage()

	await start_cast(); await until_beat(0)
	mana_then = book.mana
	p._beat_press("essence", "water")
	check("an essence key on the beat blends it in, for nothing", p.cast_view()["name"] == "Steam bolt" and book.mana >= mana_then, "%s, mana -%.1f" % [p.cast_view()["name"], mana_then - book.mana])
	await frames(140)
	check("...and the blend is what lands", zones("steam").size() == 1 and zones("flames").is_empty() and book.slots[0]["name"] == "Fire bolt")
	await reset_stage()

	await start_cast()
	p._beat_press("essence", "water")   # far too early
	check("a press off the beat wastes the beat and changes nothing", p.beats.list[0]["state"] == "missed" and p.beats.list[0]["label"] == "early" and p.cast_view()["name"] == "Fire bolt")
	await until_beat(0)
	p._beat_press("essence", "water")
	check("...so mashing does not work", p.cast_view()["name"] == "Fire bolt")
	await frames(140)
	check("...and the seal is cast as written", zones("flames").size() == 1 and zones("steam").is_empty())
	await reset_stage()

	await start_cast(); await until_beat(0)
	p._beat_press("more")
	check("E on the beat: two more bolts", p._cast_recipe["arrows"].size() == 3 and p.beats.list[0]["label"] == "3 bolts")
	bursts = await watch_bursts(140)
	check("...which all fly", bursts.size() == 3, str(bursts))
	await reset_stage()

	await start_cast(); await until_beat(0)
	p._beat_press("self")
	bursts = await watch_bursts(120)
	check("G on the beat: the spell goes off around the mage instead", bursts.size() == 1 and bursts[0].distance_to(p.global_position) < 1.5, str(bursts))
	await reset_stage()

	await start_cast(); await until_beat(0)
	p._beat_press("bigger")
	check("R on the beat: one size bigger", p._cast_recipe["fire"] == 2 and p.cast_view()["name"] == SealWords.short_name(Seal.recipe({"fire": 2, "arrows": [0.0]})))
	await frames(140); await reset_stage()

	inscribe({"fire": 1, "water": 1, "arrows": [0.0]})
	await start_cast(); await until_beat(0)
	p._beat_press("essence", "earth")
	check("a third kind of essence is refused on a beat too", p.beats.list[0]["state"] == "missed" and p._cast_recipe["earth"] == 0)
	await frames(140); await reset_stage()

	inscribe({"fire": 1, "arrows": [0.0]})
	# Moving while casting: walking yes, running no (without the boon).
	p.global_position = Vector3(0, 0.1, 0); await frames(5)
	var usual: float = p.cast_seconds_min
	p.cast_seconds_min = 3.0   # a long cast, so there is time to walk every way under it
	await start_cast()
	p.cast_seconds_min = usual
	Input.action_press("move_forward"); Input.action_press("run")
	await frames(30)
	var cast_pace: float = Vector2(p.velocity.x, p.velocity.z).length()
	check("the mage can walk while casting, but not run", p._casting and cast_pace > 1.0 and cast_pace < p.walk_speed + 0.2, "%.2f" % cast_pace)
	check("...and the legs walk under the cast", anim.current_animation == "SpellcastingWalk", anim.current_animation)
	Input.action_release("move_forward"); Input.action_release("run"); Input.action_press("move_back")
	await frames(25)
	check("...backwards when backing away from the aim", anim.current_animation.ends_with("Back"), anim.current_animation)
	Input.action_release("move_back"); Input.action_press("move_right")
	await frames(25)
	check("...and sideways when stepping aside", anim.current_animation.ends_with("Right") or anim.current_animation.ends_with("Left"), anim.current_animation)
	Input.action_release("move_right")
	await frames(20)
	check("...and stands again when the mage stops", not anim.current_animation.ends_with("Right") and anim.current_animation.begins_with("Spellcast"), anim.current_animation)
	Input.action_press("move_forward"); Input.action_press("run")
	await frames(130)
	await frames(100); await reset_stage()
	book.run_while_casting = true
	p.global_position = Vector3(0, 0.1, 0); await frames(5)
	await start_cast()
	await frames(30)
	check("with Light Feet the mage runs while casting", Vector2(p.velocity.x, p.velocity.z).length() > 3.0)
	Input.action_release("move_forward"); Input.action_release("run")
	book.run_while_casting = false
	await frames(100); await reset_stage()
	p.global_position = Vector3(0, 0.1, 0); p.velocity = Vector3.ZERO; await frames(10)

	# Surge.
	book.surge = 0.0
	var before_beat: float = book.surge
	await start_cast(); await until_beat(0)
	p._beat_press("more")
	check("a beat that lands fills the surge a little", book.surge > before_beat)
	await frames(140); await reset_stage()
	book.surge = 0.0
	s = place(0, Vector3(0, 0, -6)); await frames(3)
	s.status.hurt(2)
	var from_hurt: float = book.surge
	s.status.hurt(9)
	check("hurting a creature fills it, and finishing one off fills it more", from_hurt > 0.05 and book.surge > from_hurt + 0.2, "%.2f %.2f" % [from_hurt, book.surge])
	check("a surge cast is refused until it is full", not p.try_cast(true) and p.message.contains("Surge is"), p.message)
	inscribe({"lightning": 4, "ward": true, "eye": true, "rows": [90.0], "dots": 4, "arrows": [0.0]})
	p._cooldown = 0.0
	check("the seal costs far more than the mage can hold", book.slots[0]["cost"] > book.mana_max and not p.try_cast())
	p.gain_surge(1.0)
	var mana_at_surge: float = book.mana
	p._cooldown = 0.0
	check("with a full surge it is cast anyway, for nothing, and the surge is spent", p.try_cast(true) and book.surge == 0.0 and book.mana >= mana_at_surge)
	await frames(260); await reset_stage()

	# Every beat of a longer cast: the spell is cast twice.
	inscribe({"fire": 1, "dots": 3, "rows": [90.0], "arrows": [0.0]})
	book.mana_max = 600.0
	await start_cast()
	check("this seal has more than one beat", p.beats.list.size() >= 2, "%d (%.2f s, cost %d)" % [p.beats.list.size(), p._cast_length, book.slots[0]["cost"]])
	for i in p.beats.list.size():
		await until_beat(i)
		p._beat_press(["bigger", "more", "bigger"][i])
	check("hitting every beat is flawless", p.beats.flawless and p.beat_pop["text"].begins_with("FLAWLESS"))
	var landings := await watch_bursts(200)
	check("...and the whole spell is cast twice", landings.size() >= 2 * 3 * 5, str(landings.size()))
	await frames(260); await reset_stage()
	book.mana_max = 60.0

	# --- The five stamped marks ---
	inscribe({"fire": 1, "arrows": [0.0], "trail": true})
	await start_cast()
	bursts = await watch_bursts(140)
	check("trail: the bolt leaves bursts along its path as well as where it lands", bursts.size() >= 3, str(bursts.size()))
	# Run 77: the first burst along the way is clear of the mage (past its own reach), so the
	# mage's own trail does not swallow the view.
	var clear_of: float = p.spell_caster.trail_reach(SealTree.burst(Seal.recipe({"fire": 1}), Runes.make("here"))) + p.spell_caster.trail_clear
	var nearest_drop: float = bursts.map(func(at): return Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length()).min() if not bursts.is_empty() else 0.0
	check("...and the first is clear of the mage", nearest_drop >= clear_of - 0.6, "%.1f m (clear past %.1f)" % [nearest_drop, clear_of])
	await reset_stage()
	inscribe({"fire": 2, "arrows": [0.0], "fork": true})
	book.mana_max = 600.0
	await start_cast()
	bursts = await watch_bursts(180)
	check("fork: one landing, then three more further on", bursts.size() == 4, str(bursts))
	await reset_stage()
	for i in 4: place(i, Vector3(-3.0 + i * 2.5, 0, -9.0 - (i % 2)))
	await frames(4)
	inscribe({"lightning": 1, "arrows": [0.0], "bounce": true, "eye": true})
	await start_cast()
	await frames(200)
	var struck := skels.slice(0, 4).filter(func(sk): return sk._health_left < 6).size()
	check("bounce: the bolt jumps on to three more creatures", struck == 4, str(struck))
	await reset_stage()
	inscribe({"frost": 1, "orbit": true})
	await start_cast()
	bursts = await watch_bursts(330)
	var ring_ok: bool = bursts.all(func(b): return absf(Vector2(b.x - p.global_position.x, b.z - p.global_position.z).length() - 3.5) < 0.6)
	check("orbit: eight bursts in a ring around the mage", bursts.size() == 8 and ring_ok, "%d %s" % [bursts.size(), ring_ok])
	await reset_stage()
	s = place(0, Vector3(0.3, 0, -7)); place(1, Vector3(2.0, 0, -7)); await frames(4)
	inscribe({"wind": 1, "earth": 1, "arrows": [0.0], "curse": true, "eye": true})
	await start_cast()
	await frames(120)
	check("curse: nothing happens when it lands; the creature is marked", of_script("boulder.gd").is_empty() and s.get_children().any(func(c): return c is MeshInstance3D and c.mesh is TorusMesh))
	s.status.hurt(9); await frames(20)
	check("...and the spell goes off where it falls", of_script("boulder.gd").size() == 1)
	await frames(200); await reset_stage()
	inscribe({"fire": 1, "arrows": [0.0], "curse": true})
	p.global_position = Vector3(0, 0.1, 0)
	await start_cast(); await frames(110)
	check("a curse with no creature near fizzles", zones("flames").is_empty())
	await reset_stage()
	book.mana_max = 60.0
	book.mana = book.mana_max
	p.cast_seconds_min = 0.25; p.cast_seconds_max = 0.25
	check("the beat keys are bound", ["beat_more", "beat_bigger", "beat_self", "beat_fire", "beat_earth"].all(func(action): return InputMap.has_action(action)))

	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN; wheel.pressed = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	p.spellbook.active = 4
	p._unhandled_input(wheel)
	var after_down: int = p.spellbook.active
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	p._unhandled_input(wheel); p._unhandled_input(wheel)
	check("the mouse wheel steps through the seals and wraps round", after_down == 0 and p.spellbook.active == 3, "%d %d" % [after_down, p.spellbook.active])

	# --- Saving -------------------------------------------------------------------------------
	Spellbook.use_saves = true
	book.set_marks(4, InkWriter.ink_for(Seal.recipe({"water": 2, "arrows": [0.0]})))
	book.step_mana_max(1)
	var reloaded := Spellbook.new()
	root.add_child(reloaded)
	check("the spellbook is saved and loads back the same, notes included", reloaded.slots[4]["name"] == "Water bolt" and reloaded.mana_max == book.mana_max
		and reloaded.notes["found"] == book.notes["found"] and reloaded.notes["found"].has("steam") and reloaded.notes["lessons_hidden"], "%s / %s" % [reloaded.slots[4]["name"], reloaded.mana_max])
	reloaded.queue_free()
	# A save file that is damaged or from an older build must not crash the game.
	for broken in [{"version": 1}, {"version": 1, "marks": [1, 2, 3, 4, 5]}, {"version": 1, "marks": [[], [], [], [], []], "notes": "x", "mana_max": 1e9}, "junk"]:
		var file := FileAccess.open(Spellbook.SAVE_PATH, FileAccess.WRITE)
		file.store_var(broken)
		file.close()
		var survivor := Spellbook.new()
		root.add_child(survivor)
		check("a damaged save is survived", survivor.slots.size() == 5 and survivor.mana_max <= 5000.0 and survivor.notes["found"] is Array, str(broken).left(40))
		survivor.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Spellbook.SAVE_PATH))
	Spellbook.use_saves = false

	# --- Movement still works ----------------------------------------------------------------
	await reset_stage()
	p.global_position = Vector3(0, 0, 5); p.velocity = Vector3.ZERO
	await frames(30)
	Input.action_press("move_forward")
	await frames(60)
	check("walk speed ~1.8 + walk animation", absf(Vector2(p.velocity.x, p.velocity.z).length() - 1.8) < 0.05 and anim.current_animation == "Walking_A")
	Input.action_press("run")
	await frames(60)
	check("run speed ~4.5 + run animation", absf(Vector2(p.velocity.x, p.velocity.z).length() - 4.5) < 0.05 and anim.current_animation == "Running_A")
	Input.action_release("run"); Input.action_release("move_forward")
	await frames(60)
	Input.action_press("jump"); await frames(1); Input.action_release("jump")
	await frames(2)
	var pushed_off: bool = anim.current_animation == "Jump_Start"
	var landed := false
	var peak := 0.0
	for i in 120:
		await physics_frame
		peak = maxf(peak, p.global_position.y)
		landed = landed or anim.current_animation == "Jump_Land"
	check("jump", peak > 1.0 and p.is_on_floor(), "peak=%.2f" % peak)
	check("a jump pushes off and lands with its own animations", pushed_off and landed)
	# The dodge: a tap of Shift.
	await frames(30)
	var from: Vector3 = p.global_position
	Input.action_press("move_forward"); await frames(20)
	Input.action_press("run"); await frames(4); Input.action_release("run"); await frames(2)
	var dodging: bool = p.dodging.left > 0.0 and anim.current_animation == "Dodge_Forward"
	var quick: float = Vector2(p.velocity.x, p.velocity.z).length()
	check("a tap of Shift is a dodge: a quick hop the way the mage is going", dodging and quick > p.run_speed, "%s %.1f" % [anim.current_animation, quick])
	check("...and nothing hurts the mage during it", p._grace > 0.0)
	check("...and it cannot be done again at once", not p.dodge(Vector3.FORWARD))
	Input.action_release("move_forward"); await frames(80)
	from = p.global_position
	var facing: float = p.visual.rotation.y
	check("standing still, the dodge hops backwards", p.dodge(Vector3.ZERO))
	await frames(30)
	var hop: Vector3 = p.global_position - from
	check("...away from where the mage faces, still facing it", hop.length() > 1.0 and hop.normalized().dot(p.visual.global_basis.z) > 0.8 and absf(angle_difference(facing, p.visual.rotation.y)) < 0.3, "%.2f" % hop.length())
	Input.action_press("run"); await frames(40)
	check("holding Shift is still running, not a dodge", p.dodging.left <= 0.0)
	Input.action_release("run"); await frames(60)
	p.global_position = Vector3(100, 0, 100)
	await frames(240)
	check("respawns after falling off", p.global_position.distance_to(Vector3.ZERO) < 0.5)

	print("FAILURES: ", failures)
	quit(failures)

func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new(); ev.physical_keycode = code; ev.keycode = code; ev.pressed = true
	return ev
func _circle(c: Vector2, r: float) -> Array:
	var pts: Array = []
	for i in 41: pts.append(c + Vector2(cos(TAU * i / 40.0), sin(TAU * i / 40.0)) * r)
	return pts
func _shape(rune: String, c: Vector2, s: float) -> Array:
	var shape := InkReader.glyph_points(rune, c, s)
	var pts: Array = []
	for i in range(1, shape.size()):
		for t in 4: pts.append(shape[i - 1].lerp(shape[i], t / 4.0))
	pts.append(shape[shape.size() - 1])
	return pts
func _draw_stroke(board, pts: Array) -> void:
	board._stroke = pts
	BoardInk.finish_stroke(board)
func _mouse_button(at: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new(); ev.position = at; ev.button_index = button; ev.pressed = pressed
	return ev
func _mouse_move(at: Vector2) -> InputEventMouseMotion:
	var ev := InputEventMouseMotion.new(); ev.position = at
	return ev

func start_cast() -> void:
	book.mana = book.mana_max
	p._cooldown = 0.0; p._casting = false
	p.try_cast()
	await physics_frame
func until_beat(i: int) -> void:
	while p._cast_time < p.beats.list[i]["at"]:
		await physics_frame
