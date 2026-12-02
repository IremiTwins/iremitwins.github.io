extends SceneTree
# Checks the landing ring (player/land_ring.gd, run 274): nothing for a soft landing (under
# MIN_FALL), a ring from REACH_MIN to REACH_MAX by how hard, gone after TIME with its puff,
# and a real jump raises one.
#   godot --headless --path . -s tests/test_land_ring.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	check("a soft landing raises nothing", LandRing.reach_for(LandRing.MIN_FALL - 0.5) == 0.0)
	check("the softest that counts: REACH_MIN", is_equal_approx(LandRing.reach_for(LandRing.MIN_FALL), LandRing.REACH_MIN))
	check("a hard one: REACH_MAX, no more", is_equal_approx(LandRing.reach_for(LandRing.HARD_FALL), LandRing.REACH_MAX) and is_equal_approx(LandRing.reach_for(99.0), LandRing.REACH_MAX))
	check("harder is wider", LandRing.reach_for(8.0) > LandRing.reach_for(5.0))
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	var world: Node = p.get_parent()
	check("no ring for a step down", LandRing.land(world, p.global_position, 1.0) == null)
	var ring: MeshInstance3D = LandRing.land(world, p.global_position, 8.0)
	check("a ring at the feet, as wide as its reach", ring != null and is_equal_approx((ring.mesh as PlaneMesh).size.x, LandRing.reach_for(8.0) * 2.0)
		and Vector2(ring.global_position.x - p.global_position.x, ring.global_position.z - p.global_position.z).length() < 0.01)
	check("...with a puff of dust", not world.find_children("LandPuff", "", false, false).is_empty())
	await create_timer(1.2).timeout
	check("...both gone soon after", not is_instance_valid(ring) and world.find_children("LandPuff", "", false, false).is_empty())
	var saw := false
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	for i in 120:
		await frames(1)
		if not world.find_children("LandRing", "", false, false).is_empty():
			saw = true
	check("a jump lands with a ring", saw)
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
