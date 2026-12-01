extends SceneTree
# Checks the ripples a step leaves in water (player/step_ripple.gd, run 263): only on a wet
# patch (puddle, rain, storm pool; not ice or mud), a ring at the feet that spreads and is gone
# after TIME, and walking through a puddle leaves them.
#   godot --headless --path . -s tests/test_step_ripple.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func ripples() -> Array:
	return root.find_children("StepRipple", "MeshInstance3D", true, false)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var feet: Vector3 = player.global_position
	check("no water, no ripple", StepRipple.step(world, feet) == null)
	var wet := ["puddle", "rain", "stormpool"]
	var dry := ["ice", "mud", "flames"]
	for kind in wet + dry:
		Patches.lay(world, kind, feet + Vector3(30, 0, 30), 2.0)
		await frames(1)
		var patch = get_nodes_in_group("zone").back() if not get_nodes_in_group("zone").is_empty() else null
		var found = StepRipple.wet_at(self, feet + Vector3(30, 0, 30))
		check("%s %s ripples" % [kind, "makes" if kind in wet else "never"], (found != null) == (kind in wet))
		if patch != null and is_instance_valid(patch):
			patch.queue_free()
		await frames(1)
	Patches.lay(world, "puddle", feet, 3.0)
	await frames(2)
	var ring: MeshInstance3D = StepRipple.step(world, feet)
	check("a step in a puddle leaves a ripple at the feet", ring != null and Vector2(ring.global_position.x - feet.x, ring.global_position.z - feet.z).length() < 0.01 and ring.global_position.y > feet.y)
	check("...as wide as REACH", ring != null and is_equal_approx((ring.mesh as PlaneMesh).size.x, StepRipple.REACH * 2.0))
	await create_timer(StepRipple.TIME + 0.3).timeout
	check("...gone after TIME", not is_instance_valid(ring))
	var most := 0
	Input.action_press("move_forward")
	for i in 60:
		await frames(1)
		most = maxi(most, ripples().size())
	Input.action_release("move_forward")
	check("walking through the puddle leaves ripples", most >= 1, str(most))
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
