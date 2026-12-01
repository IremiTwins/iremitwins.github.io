extends SceneTree
# Checks a rolling boulder's trail (run 228, world/boulder.gd): while it rolls it throws up dust
# and small stones, kept at its foot (not turning with it) and in the place's colours; when it
# stops rolling the trail stops.
#   godot --headless --path . -s tests/test_boulder_trail.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var p = get_first_node_in_group("player")
	var at: Vector3 = p.global_position + Vector3(0, 0, -8)
	var ground = Elements.ground_below(p, at + Vector3.UP * 5.0)
	Forces.roll_boulder(p.get_parent(), ground if ground != null else at, 2.5, Vector3.RIGHT)
	await frames(10)
	var boulder: RigidBody3D = p.get_parent().get_children().filter(func(n): return n is RigidBody3D and n.get("_trail") != null).back()
	var trail: Array = boulder._trail
	check("a rolling boulder has a trail of dust and stones", trail.size() == 2 and trail.all(func(b): return b is CPUParticles3D and b.emitting), str(trail.size()))
	check("...kept at its foot, not turning with it", trail.all(func(b): return b.top_level and absf(b.global_position.y - (boulder.global_position.y - boulder.radius * 0.85)) < 0.05))
	check("...dust in the place's colour, a little lighter", trail[0].color_ramp.get_color(0).is_equal_approx(Color(Color(Biomes.now()["rise"]["dust"]).lightened(boulder.DUST_LIGHTER), 0.9)))
	boulder.linear_velocity = Vector3.ZERO
	boulder.freeze = true
	await frames(3)
	check("standing still, it trails nothing", trail.all(func(b): return not b.emitting))
	scene.queue_free()
	await frames(5)
	print("boulder_trail: %d failures" % failures)
	quit(1 if failures > 0 else 0)
