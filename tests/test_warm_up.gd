extends SceneTree
# Checks the shader warm-up (world/warm_up.gd): when the title screen first shows, one of
# every element's burst and every ground patch is set off out of sight in the forest itself,
# drawn even though the menu pauses the game, then cleared away; only once a visit; and it
# does not touch the game's state (no creature hurt, nothing left behind).
#   godot --headless --path . -s tests/test_warm_up.gd
const Burst = preload("res://spells/explosion.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = ""
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var warm: Node = scene.get_node_or_null("WarmUp")
	check("the title screen starts a warm-up in the forest", warm != null and WarmUp.done)
	if warm == null:
		quit(1)
		return
	check("...that runs while the menu pauses the game", paused and warm.process_mode == Node.PROCESS_MODE_ALWAYS)
	var bursts := warm.get_children().filter(func(c): return c.get_script() == Burst)
	check("one burst of every element", bursts.size() == Elements.INFO.size(), str(bursts.size()))
	var zones := warm.get_children().filter(func(c): return c is Zone)
	check("one of every ground patch", zones.size() == Zone.KINDS.size(), str(zones.size()))
	check("...and an ember's glow on the ground (run 209)", warm.get_children().any(func(c): return c.name.begins_with("KindPool")))
	check("...and a fragment's column of light (run 217)", warm.get_children().any(func(c): return c.name.begins_with("Column")))
	var camera := scene.get_viewport().get_camera_3d()
	var far := camera.global_position.distance_to(warm.global_position)
	check("out in front of the camera, at most DEPTH away", far > 3.0 and far <= WarmUp.DEPTH + 0.1 and (warm.global_position - camera.global_position).dot(-camera.global_basis.z) > 0.0, "%.1f" % far)
	var mage = get_first_node_in_group("player")
	var health: int = mage.health
	await create_timer(WarmUp.TIME + 0.5, true).timeout
	await frames(3)
	check("then it is cleared away", not is_instance_valid(warm) or warm.is_queued_for_deletion())
	check("...with nothing left behind", get_nodes_in_group("zone").is_empty() and get_nodes_in_group("burst_mark").is_empty(),
		"%d zones, %d marks" % [get_nodes_in_group("zone").size(), get_nodes_in_group("burst_mark").size()])
	check("...and the mage untouched", mage.health == health)
	check("only once a visit", WarmUp.start(scene) == null)
	scene.queue_free()
	await frames(5)
	print("warm_up: %d failures" % failures)
	quit(1 if failures > 0 else 0)
