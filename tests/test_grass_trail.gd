extends SceneTree
# Checks the trail of pressed grass (player/grass_trail.gd, run 254): a place every SPACING
# metres walked on the ground, never more than POINTS, each springing back over LIFE; none
# laid in the air; the shader reads exactly those globals, the project declares them, only the
# grass is pressed, and the player keeps the trail each frame.
#   godot --headless --path . -s tests/test_grass_trail.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var trail := GrassTrail.new()
	check("the shader's globals match POINTS", GrassTrail.GLOBALS.size() == GrassTrail.POINTS)
	var shader := FileAccess.get_file_as_string("res://world/model_foliage.gdshader")
	check("the shader reads each one", GrassTrail.GLOBALS.all(func(g): return shader.contains("global uniform vec4 " + g)), "")
	check("...and the project declares each", GrassTrail.GLOBALS.all(func(g): return ProjectSettings.has_setting("shader_globals/" + g)))
	# Standing still: one place where it stands, once it has moved a little.
	trail.update(Vector3.ZERO, true, 0.02)
	check("before walking, nothing is pressed", trail.places.is_empty() and trail.pressed(0).w == 0.0)
	var x := 0.0
	for i in 40:   # walk 4 m in 0.1 m steps, a frame each (0.02 s)
		x += 0.1
		trail.update(Vector3(x, 0, 0), true, 0.02)
	check("walking 4 m keeps POINTS places", trail.places.size() == GrassTrail.POINTS, str(trail.places.size()))
	var newest: Vector3 = trail.places[0][0]
	var next: Vector3 = trail.places[1][0]
	check("...newest first, near the hero", newest.distance_to(Vector3(x, 0, 0)) < GrassTrail.SPACING + 0.01, str(newest))
	check("...SPACING apart", absf(newest.distance_to(next) - GrassTrail.SPACING) < 0.11, "%.2f" % newest.distance_to(next))
	check("...the newest pressed hardest", trail.pressed(0).w > trail.pressed(GrassTrail.POINTS - 1).w and trail.pressed(0).w > 0.8)
	check("...and the shader's value carries the place", Vector3(trail.pressed(0).x, trail.pressed(0).y, trail.pressed(0).z) == newest)
	# In the air nothing is laid.
	trail.places.clear()
	for i in 20:
		x += 0.1
		trail.update(Vector3(x, 1.5, 0), false, 0.02)
	check("jumping, no grass is pressed", trail.places.is_empty(), str(trail.places.size()))
	# Standing still, they spring back.
	for i in 10:
		trail.update(Vector3(x, 0, 0), true, 0.02)
	check("landing presses it again", trail.places.size() <= 1)
	trail.update(Vector3(x, 0, 0), true, GrassTrail.LIFE * 0.5)
	var half: float = trail.pressed(0).w
	trail.update(Vector3(x, 0, 0), true, GrassTrail.LIFE * 0.6)
	check("after LIFE, all have sprung back", trail.places.is_empty() and trail.pressed(0).w == 0.0, "%.2f then %d" % [half, trail.places.size()])
	# In the level.
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var land: Node = scene.get_node("Land")
	var grass: Array = land.get_children().filter(func(n): return n is MultiMeshInstance3D and n.name.begins_with("Grass"))
	var others: Array = land.get_children().filter(func(n): return n is MultiMeshInstance3D and not n.name.begins_with("Grass") and n.material_override is ShaderMaterial)
	check("the grass is pressed by GRASS_PRESS", not grass.is_empty() and grass.all(func(n): return is_equal_approx(n.material_override.get_shader_parameter("press"), land.GRASS_PRESS)))
	check("...nothing else is", others.all(func(n): var p = n.material_override.get_shader_parameter("press"); return p == null or p == 0.0))
	var player = get_first_node_in_group("player")
	Input.action_press("move_forward")
	await frames(40)
	Input.action_release("move_forward")
	check("the player keeps the trail as it walks", player.grass_trail.places.size() >= 2, str(player.grass_trail.places.size()))
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
