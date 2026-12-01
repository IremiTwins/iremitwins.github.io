extends SceneTree
# Checks the snow puffs (player/step_puff.gd, run 258): only a place whose row says so (the
# frozen ruins) puffs; a puff starts behind the feet, is thrown up and back, a shade darker
# than the snow's dust, and is gone after PUFF_LIFE; running there leaves puffs, walking and
# the forest do not.
#   godot --headless --path . -s tests/test_step_puff.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func puffs() -> Array:
	return root.find_children("StepPuff", "CPUParticles3D", true, false)

func run_level(place: String, run: bool) -> int:
	Biomes.current = place
	Settings.arena = place
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var most := 0
	Input.action_press("move_right")
	if run:
		Input.action_press("run")
	for i in 90:
		await frames(1)
		most = maxi(most, puffs().size())
	Input.action_release("move_right")
	Input.action_release("run")
	scene.queue_free()
	await frames(3)
	return most

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	Biomes.current = "forest"
	check("the forest's ground does not puff", not StepPuff.here())
	Biomes.current = "frozen_ruins"
	check("the frozen ruins' snow does", StepPuff.here())
	var holder := Node3D.new()
	root.add_child(holder)
	await frames(1)   # the tree is not up yet in _initialize
	var puff := StepPuff.puff(holder, Vector3(2, 0, 3), Vector3(4, 0, 0))
	check("a puff starts behind the feet", puff.global_position.x < 2.0 and absf(puff.global_position.z - 3.0) < 0.01, str(puff.global_position))
	check("...thrown up and back", puff.direction.y > 0.4 and puff.direction.x < 0.0, str(puff.direction))
	var dust: Color = Biomes.now()["rise"]["dust"]
	var first: Color = puff.color_ramp.get_color(0)
	check("...a shade darker than the snow's dust", first.r < dust.r and first.g < dust.g, str(first))
	check("...a handful of bits, once", puff.amount == StepPuff.BITS and puff.one_shot)
	await create_timer(StepPuff.PUFF_LIFE + 0.5).timeout
	check("...gone after its life", not is_instance_valid(puff))
	holder.queue_free()
	var running: int = await run_level("frozen_ruins", true)
	check("running in the ruins kicks up puffs", running >= 1, str(running))
	var walking: int = await run_level("frozen_ruins", false)
	check("walking does not", walking == 0, str(walking))
	var forest: int = await run_level("forest", true)
	check("running in the forest does not", forest == 0, str(forest))
	Biomes.current = "forest"
	Settings.arena = "forest"
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
