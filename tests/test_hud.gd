extends SceneTree
# Checks the heads-up display: a clear screen by default, and a key sheet that is true and fits.
#   godot --headless --path . -s tests/test_hud.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new(); ev.physical_keycode = code; ev.keycode = code; ev.pressed = true
	return ev

func _initialize() -> void:
	Spellbook.use_saves = false
	for path in ["res://main.tscn", "res://forest.tscn"]:
		Game.mode = "sandbox"
		var scene: Node = load(path).instantiate()
		root.add_child(scene)
		await frames(30)
		var hud = scene.get_node("HUD/Status")
		var labels := scene.find_children("*", "Label", true, false).filter(func(l): return l.text.contains("WASD"))
		check(path.get_file() + ": no lines of controls across the top of the screen", labels.is_empty())
		check(path.get_file() + ": the key sheet is shut at the start", not hud.showing_keys)
		hud._unhandled_input(_key(KEY_K))
		check(path.get_file() + ": K opens the key sheet", hud.showing_keys)
		hud._unhandled_input(_key(KEY_K))
		check(path.get_file() + ": ...and K shuts it again", not hud.showing_keys)
		if path == "res://main.tscn":
			# Every action the game sets up is on the sheet, so it stays true when keys change.
			var covered := {}
			for row in hud.SHEET:
				for action in row[2]: covered[action] = true
			var missing := InputMap.get_actions().filter(func(a): return not String(a).begins_with("ui_") and not covered.has(a))
			check("every key the game listens for is on the key sheet", missing.is_empty(), str(missing))
			var unknown := covered.keys().filter(func(a): return not InputMap.has_action(a))
			check("...and the sheet names no key the game does not have", unknown.is_empty(), str(unknown))
			var box: Rect2 = hud.sheet_rect()
			check("the key sheet fits on the smallest screen (960x540)", Rect2(0, 0, 960, 540).encloses(box), str(box))
		scene.queue_free()
		await frames(5)
	# A screen that asks for a choice hides the HUD: its spoken line sat on the cards' hint.
	Game.mode = "waves"
	var run: Node = load("res://forest.tscn").instantiate()
	root.add_child(run)
	await frames(30)
	var status = run.get_node("HUD/Status")
	var overlay = run.get_node("Overlay/Screen")
	var mage = get_first_node_in_group("player")
	mage.say("Skeletons are coming.", 5.0)
	check("the HUD shows in a wave run", status.is_visible_in_tree())
	overlay.offer_cards(run.get_node("Waves").cards())
	check("the cards screen hides the HUD and its spoken line", not status.is_visible_in_tree())
	overlay.pick(2)
	await frames(2)
	check("...and picking a card brings it back", status.is_visible_in_tree())
	overlay.show_fallen(3, 4)
	check("the end-of-run screen hides the HUD too", not status.is_visible_in_tree())
	paused = false
	run.queue_free()
	await frames(5)
	print("FAILURES: ", failures)
	quit(failures)
