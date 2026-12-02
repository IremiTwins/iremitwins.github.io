extends SceneTree
# Checks the gamepad's first slice (player/pad_input.gd, run 271): the left stick is on the move
# actions and moves the hero, clicking it runs, the face buttons pick slots 1 to 4, the right
# stick turns the camera (scaled by the look setting, pitch clamped), and a trigger pulled casts
# once per pull (right) or surge-casts (left).
#   godot --headless --path . -s tests/test_pad.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func has_pad(action: String, kind: String) -> bool:
	return InputMap.action_get_events(action).any(func(e): return e.get_class() == kind)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	Settings.hero = "mage"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		check("the left stick is on %s" % action, has_pad(action, "InputEventJoypadMotion"))
	check("clicking the left stick runs", has_pad("run", "InputEventJoypadButton"))
	check("the face buttons pick slots 1 to 4", range(1, 5).all(func(i): return has_pad("slot_%d" % i, "InputEventJoypadButton")))
	check("the triggers are actions of their own", has_pad(PadInput.PAD_CAST, "InputEventJoypadMotion") and has_pad(PadInput.PAD_SURGE, "InputEventJoypadMotion"))
	# The left stick moves the hero.
	var start: Vector3 = p.global_position
	var lean := InputEventJoypadMotion.new()
	lean.axis = JOY_AXIS_LEFT_Y
	lean.axis_value = -1.0
	Input.parse_input_event(lean)
	await frames(40)
	lean.axis_value = 0.0
	Input.parse_input_event(lean)
	check("the left stick pushed up walks the hero", Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length() > 0.8, str(p.global_position - start))
	# A face button picks a slot.
	p.spellbook.active = 0
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_Y
	press.pressed = true
	PlayerKeys.handle(p, press)
	check("Y picks slot 4", p.spellbook.active == 3, str(p.spellbook.active))
	p.spellbook.active = 0
	# The right stick turns the camera.
	var yaw: float = p.camera_pivot.rotation.y
	PadInput.look(p, Vector2(1.0, 0.0), 0.5)
	check("the right stick right over for half a second turns the camera LOOK_SPEED x 0.5", is_equal_approx(yaw - p.camera_pivot.rotation.y, PadInput.LOOK_SPEED * 0.5 * Settings.look), str(yaw - p.camera_pivot.rotation.y))
	yaw = p.camera_pivot.rotation.y
	PadInput.look(p, Vector2(0.1, 0.0), 0.5)
	check("...a stick barely leaning does nothing", p.camera_pivot.rotation.y == yaw)
	PadInput.look(p, Vector2(0.0, 1.0), 10.0)
	check("...and looking down stops where the mouse would", is_equal_approx(p.spring_arm.rotation.x, deg_to_rad(p.min_pitch_degrees)))
	p.spring_arm.rotation.x = 0.0
	# The right trigger casts.
	p.spellbook.unlimited = true
	PadInput.triggers(p, true, false)
	check("the right trigger casts the chosen seal", p._casting)
	# Run 278: Start pauses; the d-pad and A choose on the screens of cards; B goes on.
	p._casting = false
	var overlay = get_first_node_in_group("overlay")
	var start_button := InputEventJoypadButton.new()
	start_button.button_index = JOY_BUTTON_START
	start_button.pressed = true
	PlayerKeys.handle(p, start_button)
	check("Start pauses", overlay.screen == "paused", overlay.screen)
	var pad := func(button: JoyButton) -> void:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = true
		overlay._input(e)
	pad.call(JOY_BUTTON_DPAD_RIGHT)
	check("the d-pad lands on the first card", overlay.pad_choice == 0 and overlay._box(0).has_point(overlay._mouse))
	pad.call(JOY_BUTTON_DPAD_RIGHT)
	check("...and moves to the next", overlay.pad_choice == 1 and overlay._box(1).has_point(overlay._mouse))
	pad.call(JOY_BUTTON_A)
	check("A takes it (Settings)", overlay.screen == "settings", overlay.screen)
	overlay.close_settings()
	check("(back on the pause screen)", overlay.screen == "paused")
	pad.call(JOY_BUTTON_B)
	check("B goes on", overlay.screen == "" and not paused, overlay.screen)
	# Run 279: a light rumble when hurt, a surge or a big seal, scaled by the shake setting.
	PadInput.last_rumble = []
	var shaker := CameraShake.new()
	shaker.kick("beat")
	check("a beat does not rumble", PadInput.last_rumble.is_empty())
	shaker.kick("hurt")
	check("being hurt rumbles", PadInput.last_rumble.size() == 3 and PadInput.last_rumble[1] > 0.0)
	var was_shake := Settings.shake
	Settings.shake = 0.5
	shaker.kick("hurt")
	check("...half as hard at half shake", is_equal_approx(PadInput.last_rumble[1], PadInput.RUMBLE["hurt"][1] * 0.5))
	Settings.shake = 0.0
	PadInput.last_rumble = []
	shaker.kick("surge")
	check("...and none with shake off", PadInput.last_rumble.is_empty())
	Settings.shake = was_shake
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
