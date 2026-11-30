extends SceneTree
# Checks that grass leans away from the hero (run 173): the forest gives the grass, and only the
# grass, a `part` distance in world/model_foliage.gdshader, the shader reads the hero's place from
# a global uniform the project declares, and the player sets it each frame.
#   godot --headless --path . -s tests/test_grass.gd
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
	await frames(5)
	var land: Node = scene.get_node("Land")
	var grass: Array = land.get_children().filter(func(n): return n is MultiMeshInstance3D and n.name.begins_with("Grass"))
	var others: Array = land.get_children().filter(func(n): return n is MultiMeshInstance3D and not n.name.begins_with("Grass") and n.material_override is ShaderMaterial)
	check("the grass leans away within GRASS_PART", not grass.is_empty() and grass.all(func(n): return is_equal_approx(n.material_override.get_shader_parameter("part"), land.GRASS_PART)), str(grass.size()))
	check("...and nothing else does (trees, bushes, rocks)", not others.is_empty() and others.all(func(n): var p = n.material_override.get_shader_parameter("part"); return p == null or p == 0.0))
	check("the shader reads the hero's place from a global the project declares", FileAccess.get_file_as_string("res://world/model_foliage.gdshader").contains("global uniform vec3 hero_position")
		and ProjectSettings.has_setting("shader_globals/hero_position"))
	check("the player sets it each frame", FileAccess.get_file_as_string("res://player/player.gd").contains("global_shader_parameter_set(\"hero_position\""))
	quit(1 if failures > 0 else 0)
