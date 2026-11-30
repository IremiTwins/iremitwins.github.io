extends SceneTree
# Checks the forest level: it builds, the mage and skeletons stand on it, and spells work on sloping ground.
#   godot --headless --path . -s tests/test_forest.gd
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
	await frames(90)
	var p = scene.get_node("Player")
	var land = scene.get_node("Land")
	check("the forest is the level the game starts in", ProjectSettings.get_setting("application/run/main_scene") == "res://forest.tscn")
	check("the mage stands on the ground in the clearing", p.is_on_floor() and absf(p.global_position.y) < 0.2, str(p.global_position))
	var standing := 0
	for i in 6:
		var s = scene.get_node("Skeleton%d" % (i + 1))
		if s.is_on_floor() and absf(s.global_position.y - land.height(s.global_position.x, s.global_position.z)) < 0.3: standing += 1
	check("all six skeletons stand on the ground", standing == 6, str(standing))
	var trees := 0
	for kind in land.get_children():
		if kind.name.begins_with("Trees"): trees += kind.multimesh.instance_count
	check("there are a few hundred trees, each with a trunk to bump into", trees >= 250 and land.get_node("Trunks").get_child_count() == trees, str(trees))
	var in_clearing := false
	for trunk in land.get_node("Trunks").get_children():
		if Vector2(trunk.position.x, trunk.position.z).length() < 14.0: in_clearing = true
	check("the clearing is clear", not in_clearing)
	check("the ground rolls, and climbs at the edge to fence the level in", absf(land.height(30, 30) - land.height(40, 12)) > 0.2 and land.height(74, 0) > 5.0, "%.2f %.2f %.2f" % [land.height(30, 30), land.height(40, 12), land.height(74, 0)])
	# Out on a slope: stand there, pour things, and see that they land on the ground, not above or below it.
	var slope := Vector3(34, 0, -26)
	slope.y = land.height(slope.x, slope.z)
	p.global_position = slope + Vector3(0, 1, 6); await frames(60)
	check("the mage can stand on sloping ground", p.is_on_floor(), str(p.global_position))
	Elements.infuse(p, "mud", slope + Vector3.UP * 0.3, 2.0); Elements.infuse(p, "earth", slope + Vector3(5, 0.5, 0), 1.5); await frames(60)
	var zones := get_nodes_in_group("zone")
	check("a patch laid on a slope sits on the ground", zones.size() == 1 and absf(zones[0].global_position.y - slope.y) < 0.2, str(zones.map(func(z): return z.global_position)))
	var pillars := scene.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("pillar.gd"))
	check("a pillar rises out of the slope", pillars.size() == 1 and pillars[0].global_position.y > land.height(slope.x + 5, slope.z) - 1.5)
	p.spellbook.toggle_unlimited()
	p.spellbook.set_marks(0, InkWriter.ink_for(Seal.recipe({"fire": 1, "water": 1, "arrows": [0.0]})))
	p.spellbook.active = 0
	p.cast_seconds_min = 0.25; p.cast_seconds_max = 0.25
	check("a spell can be cast in the forest", p.try_cast())
	await frames(120)
	check("...and its steam lands", get_nodes_in_group("zone").any(func(z): return z.kind == "steam"))
	var ambience: Array = land.get_children().filter(func(c): return c is AudioStreamPlayer)
	check("the forest has a looping background sound", ambience.size() == 1 and ambience[0].playing and ambience[0].stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	var heard_before := scene.get_children().filter(func(c): return c is AudioStreamPlayer3D).size()
	Elements.infuse(p, "steam", p.global_position + Vector3(0, 0.3, -6), 2.0); await frames(2)
	var heard: Array = scene.get_children().filter(func(c): return c is AudioStreamPlayer3D)
	check("a blend is heard as its two essences together", heard.size() - heard_before == 2, str(heard.size() - heard_before))
	check("every sound the game names exists", Sound.FILES.values().all(func(stream): return stream is AudioStreamWAV and stream.get_length() > 0.03))
	check("M is bound to turn the sound off", InputMap.has_action("mute"))
	check("F2 is bound to switch levels", InputMap.has_action("switch_level"))
	print("FAILURES: %d" % failures)
	quit(failures)
