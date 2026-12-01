extends SceneTree
# Checks the earth thrown up where a skeleton climbs out (creatures/spawn_dirt.gd, run 122): a
# skeleton coming up in a wave run leaves clods, a ring of dust and a churned patch (one of the
# level's capped ground marks), with no light; a floating wraith, which does not climb out, does
# not; a training skeleton in the sandbox does not either.
#   godot --headless --path . -s tests/test_spawn_dirt.gd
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
	var waves = scene.get_node("Waves")
	var mage: Node3D = scene.get_node("Player")
	waves.intro_left = 0.0
	waves.break_left = 999.0
	var marks_before := get_nodes_in_group("burst_mark").size()
	var lights_before := scene.find_children("*", "OmniLight3D", true, false).size()
	var at: Vector3 = mage.global_position + Vector3(0, 0, -7)
	waves._spawn("minion", Vector2(at.x, at.z))
	await frames(3)
	check("a skeleton climbing out leaves a churned patch", get_nodes_in_group("burst_mark").size() == marks_before + 1)
	var bits: Array = scene.find_children("*", "CPUParticles3D", true, false).filter(func(p): return p.one_shot and p.global_position.distance_to(at) < 2.0)
	check("...and throws up clods and dust", bits.size() >= 2, str(bits.size()))
	check("...with no light (a wave raises many at once)", scene.find_children("*", "OmniLight3D", true, false).size() == lights_before)
	var marks_now := get_nodes_in_group("burst_mark").size()
	waves._spawn("wraith", Vector2(at.x + 4.0, at.z))
	await frames(3)
	check("a wraith, which floats, throws up no earth", get_nodes_in_group("burst_mark").size() == marks_now)
	for i in 20:
		waves._spawn("minion", Vector2(at.x + i * 0.5, at.z - 3.0))
	await frames(3)
	check("the patches count among the level's capped ground marks", get_nodes_in_group("burst_mark").size() <= preload("res://spells/burst_layers.gd").MAX_MARKS)
	# Run 243: a splitling throws up bone, not the place's earth.
	var at2: Vector3 = mage.global_position + Vector3(6, 0, -6)
	waves._spawn("splitling", Vector2(at2.x, at2.z))
	await frames(3)
	var chips: Array = scene.find_children("*", "CPUParticles3D", true, false).filter(func(p): return p.one_shot and p.global_position.distance_to(at2) < 2.0 and p.mesh is BoxMesh)
	check("a splitling throws up bone chips, not earth", chips.size() == 1 and chips[0].mesh.material.albedo_color.is_equal_approx(SpawnDirt.BONES["clod"]), str(chips.size()))
	print("FAILURES: ", failures)
	quit(failures)
