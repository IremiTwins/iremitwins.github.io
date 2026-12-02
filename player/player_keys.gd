class_name PlayerKeys
extends RefCounted
## The keys, and (since run 235) what they do in play (`handle`). The input actions are made in code so the project works straight away,
## without anything having to be set up in Project Settings > Input Map.
## (The K key sheet on the HUD lists them for the player.)

## The key that adds each essence to a spell on a beat.
const ESSENCE_KEYS := {"fire": KEY_Z, "frost": KEY_X, "water": KEY_C, "wind": KEY_V, "lightning": KEY_B, "earth": KEY_N}


static func setup() -> void:
	_add_action("move_forward", [KEY_W, KEY_UP])
	_add_action("move_back", [KEY_S, KEY_DOWN])
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("run", [KEY_SHIFT])
	_add_action("jump", [KEY_SPACE])
	_add_action("cast", [KEY_F], [MOUSE_BUTTON_LEFT])
	_add_action("surge_cast", [KEY_H], [MOUSE_BUTTON_RIGHT])
	_add_action("block", [], [MOUSE_BUTTON_RIGHT])   # the Knight's shield (player/knight.gd)
	_add_action("charge", [KEY_E])   # the Knight: the chosen seal on the sword (E is also "more bolts" while casting)
	_add_action("inscribe", [KEY_Q])
	_add_action("mana_down", [KEY_MINUS, KEY_KP_SUBTRACT])
	_add_action("mana_up", [KEY_EQUAL, KEY_KP_ADD])
	_add_action("mana_unlimited", [KEY_0])
	_add_action("lessons", [KEY_T])
	_add_action("fullscreen", [KEY_F11])
	_add_action("mute", [KEY_M])
	_add_action("menu", [KEY_F1])
	_add_action("beat_more", [KEY_E])
	_add_action("beat_bigger", [KEY_R])
	_add_action("beat_self", [KEY_G])
	for essence in ESSENCE_KEYS:
		_add_action("beat_" + essence, [ESSENCE_KEYS[essence]])
	_add_action("switch_level", [KEY_F2])
	for i in Spellbook.SLOT_COUNT:
		_add_action("slot_%d" % (i + 1), [KEY_1 + i])
	PadInput.add_to_actions()   # run 271: a gamepad moves, casts and picks slots too (player/pad_input.gd)


## The essence whose beat key this event presses, or "".
static func essence_pressed(event: InputEvent) -> String:
	for essence in ESSENCE_KEYS:
		if event.is_action_pressed("beat_" + essence):
			return essence
	return ""

## The keys about the game rather than the mage: mana (sandbox only), the menu, lessons, the
## training yard, sound and full screen. Returns true if `event` was one of them (the mage
## asks this after its own keys, before the slot numbers).
static func game_key(mage: Node, event: InputEvent) -> bool:
	if mage.spellbook.in_run() and (event.is_action_pressed("mana_down") or event.is_action_pressed("mana_up") or event.is_action_pressed("mana_unlimited")):
		mage.say("Mana cannot be changed during a wave run. F1 goes back to the menu.")
	elif event.is_action_pressed("menu"):
		Game.mode = ""
		mage.get_tree().change_scene_to_file("res://forest.tscn")
	elif event.is_action_pressed("mana_down") or event.is_action_pressed("mana_up"):
		mage.spellbook.step_mana_max(1 if event.is_action_pressed("mana_up") else -1)
		mage.say("You can now hold %d mana." % int(mage.spellbook.mana_max))
	elif event.is_action_pressed("mana_unlimited"):
		mage.spellbook.toggle_unlimited()
		mage.say("Unlimited mana: seals cost nothing." if mage.spellbook.unlimited else "Mana counts again.")
	elif event.is_action_pressed("lessons"):
		var tutorial: Tutorial = mage._tutorial()
		if tutorial != null:
			mage.say(tutorial.toggle())
	elif event.is_action_pressed("switch_level"):
		# The forest is the game; the training yard is flat, open ground for trying seals out.
		var level: Node = mage.get_parent()   # the level the mage stands in (current_scene, except under loop/shot.gd)
		var in_forest: bool = level != null and level.scene_file_path == "res://forest.tscn"
		Game.mode = "sandbox" if in_forest else ""   # the yard is always a sandbox; the forest asks
		mage.get_tree().change_scene_to_file("res://main.tscn" if in_forest else "res://forest.tscn")
	elif event.is_action_pressed("mute"):
		mage.say("Sound on." if Settings.toggle_sound() else "Sound off. M turns it back on.")
	elif event.is_action_pressed("fullscreen"):
		var window := mage.get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	else:
		return false
	return true


static func _add_action(action: StringName, keys: Array, mouse_buttons: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button in mouse_buttons:
		var event := InputEventMouseButton.new()
		event.button_index = button
		InputMap.action_add_event(action, event)


## Run 235 (out of player/player.gd): what each key and button does in play, for the player `m`
## (mouse look, casting or swinging, the shield, beats, the board, seal slots, the game keys).
static func handle(m: CharacterBody3D, event: InputEvent) -> void:
	if m.dead:
		return
	# Mouse look: left/right turns the camera around the player, up/down tilts it.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		m.camera_pivot.rotation.y -= event.relative.x * m.mouse_sensitivity * Settings.look
		m.spring_arm.rotation.x = clampf(
			m.spring_arm.rotation.x - event.relative.y * m.mouse_sensitivity * Settings.look,
			deg_to_rad(m.min_pitch_degrees),
			deg_to_rad(m.max_pitch_degrees))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		var overlay := m.get_tree().get_first_node_in_group("overlay")   # Start pauses (run 278)
		if overlay != null and overlay.screen == "":
			overlay.pause()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# The mouse wheel steps through the seals, wrapping round at either end.
		var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		m.spellbook.active = posmod(m.spellbook.active + step, Spellbook.SLOT_COUNT)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# The first click only grabs the mouse; it does not cast.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("cast") and m.knight != null and not m._casting:
		m.knight.swing()   # the Knight swings the sword instead of casting (it turns to the aim below)
	elif event.is_action_pressed("cast"):
		if m._casting:
			m._beat_press("perfect")
		else:
			m.try_cast()
	elif m.knight != null and event.is_action("block"):
		m.knight.shield_held = event.is_pressed()   # the Knight's right click is the shield; H still surge-casts
	elif event.is_action_pressed("surge_cast"):
		if not m._casting:
			m.try_cast(true)
	elif m.knight != null and not m._casting and event.is_action_pressed("charge"):
		m.knight.charge()   # E: the chosen seal's element on the sword (player/knight.gd)
	elif event.is_action_pressed("beat_more"):
		m._beat_press("more")
	elif event.is_action_pressed("beat_bigger"):
		m._beat_press("bigger")
	elif event.is_action_pressed("beat_self"):
		m._beat_press("self")
	elif essence_pressed(event) != "":
		m._beat_press("essence", essence_pressed(event))
	elif event.is_action_pressed("inscribe"):
		m.open_inscription()
		m.get_viewport().set_input_as_handled()
	elif game_key(m, event):   # mana, menu, lessons, level, sound, full screen
		pass
	else:
		for i in Spellbook.SLOT_COUNT:
			if event.is_action_pressed("slot_%d" % (i + 1)):
				m.spellbook.active = i
