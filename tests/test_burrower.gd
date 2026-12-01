extends SceneTree
# Checks the burrower (run 247, creatures/burrow.gd): it comes in wave runs from wave 7, not
# before; far from the mage it sinks into the ground, untouchable meanwhile, a ring warns where
# it will come up, and it comes up beside the mage; then it rests before it burrows again.
#   godot --headless --path . -s tests/test_burrower.gd
const Waves = preload("res://world/waves.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var early := 0
	var late := 0
	for i in 40:
		early += Waves.lineup(6, rng).count("burrower")
		late += Waves.lineup(10, rng).count("burrower")
	check("no burrowers before wave 7", early == 0, str(early))
	check("...some from then on", late > 0, str(late))

	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var waves = scene.get_node("Waves")
	var mage: Node3D = scene.get_node("Player")
	waves.intro_left = 0.0
	waves.break_left = 999.0
	var at: Vector3 = mage.global_position + Vector3(0, 0, -12)
	var b: Node = waves._spawn("burrower", Vector2(at.x, at.z))
	check("a burrower knows how to burrow", b.burrow != null)
	var went_under := false
	var rings := 0
	for i in 500:
		await physics_frame
		if b.burrow.phase == "under":
			went_under = went_under or (not b.is_in_group("creature") and not b.visual.visible)
			rings = maxi(rings, scene.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() == SkeletonBurrow.FUSE).size())
		if went_under and b.burrow.phase == "":
			break
	check("far from the mage it goes under, untouchable and unseen", went_under)
	check("...a ring warns where it will come up", rings > 0, str(rings))
	var flat := Vector2(b.global_position.x - mage.global_position.x, b.global_position.z - mage.global_position.z).length()
	check("...and it comes up beside the mage", b.burrow.phase == "" and b.is_in_group("creature") and b.visual.visible and flat < SkeletonBurrow.BESIDE + 0.8, "%.1f m" % flat)
	check("...then rests before burrowing again", b.burrow._rest > 0.0)
	scene.queue_free()
	await frames(5)
	print("burrower: %d failures" % failures)
	quit(1 if failures > 0 else 0)
