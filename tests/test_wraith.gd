extends SceneTree
# Checks the wraith (a floating skeleton: creatures/hover.gd, run 109): it floats about HEIGHT
# above the ground; a spell going off on the ground under it misses it; one going off up beside
# it (where a bolt flying into it lands) hits; when it falls it drops to the ground; it comes in
# wave runs from wave 5.
#   godot --headless --path . -s tests/test_wraith.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var mage: Node3D = scene.get_node("Player")
	var waves = scene.get_node("Waves")
	waves.intro_left = 0.0
	waves.drop_chance = 0.0
	var land = scene.get_node("Land")
	var at: Vector3 = mage.global_position + Vector3(0, 0, -9)
	var w: Node = waves._spawn("wraith", Vector2(at.x, at.z))
	w.walk_speed = 0.0
	await frames(150)
	var ground: float = land.height(w.global_position.x, w.global_position.z)
	var up: float = w.global_position.y - ground
	check("a wraith floats about HEIGHT above the ground", absf(up - SkeletonHover.HEIGHT) < SkeletonHover.BOB + 0.35, "%.2f m up" % up)
	var glow: Node3D = w.visual.get_node_or_null("KindPool")
	check("its faint glow lies on the ground below it, not up with it (run 222)", glow != null and absf(glow.global_position.y - ground - KindFx.POOL_LIFT) < 0.3, str(glow.global_position.y - ground) if glow != null else "none")
	var before: int = w.health
	var under := Vector3(w.global_position.x, ground + 0.3, w.global_position.z)
	Elements.infuse(mage, "fire", under, 3.0)
	await frames(2)
	check("fire on the ground under it misses it", w.health == before and w.status.burning <= 0.0, "health %d of %d" % [w.health, before])
	Elements.infuse(mage, "lightning", under, 3.0)
	await frames(2)
	check("...so does lightning striking the ground under it", w.health == before and w.status.stunned <= 0.0)
	Elements.infuse(mage, "fire", w.global_position + Vector3(0.6, 1.0, 0), 1.5)
	await frames(2)
	check("a spell going off up beside it (a bolt flying into it) hits", w.health < before or w.status.burning > 0.0, "health %d of %d" % [w.health, before])
	w.status.hurt(99)
	await frames(90)
	var down: float = w.global_position.y - land.height(w.global_position.x, w.global_position.z) if is_instance_valid(w) else 0.0
	check("when it falls it drops to the ground", not is_instance_valid(w) or down < 0.6, "%.2f m up" % down)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var early := 0
	var later := 0
	for i in 40:
		early += Waves.lineup(4, rng).count("wraith")
		later += Waves.lineup(9, rng).count("wraith")
	check("wraiths come from wave 5, not before", early == 0 and later > 0, "%d, %d" % [early, later])
	# Every awkward kind still comes in a late wave (before AWKWARD_MOST, the kinds tried last never did).
	var seen := {}
	for i in 60:
		for kind in Waves.lineup(12, rng):
			seen[kind] = true
	var missing: Array = ["brute", "ember", "frost", "hexer", "stalker", "burster", "shield", "wraith", "minion"].filter(func(k): return not seen.has(k))
	check("by wave 12 every kind comes, plain ones too", missing.is_empty(), str(missing))
	print("FAILURES: ", failures)
	quit(failures)
