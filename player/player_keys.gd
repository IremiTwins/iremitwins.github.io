class_name PlayerKeys
extends RefCounted
## The keys. The input actions are made in code so the project works straight away,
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


## The essence whose beat key this event presses, or "".
static func essence_pressed(event: InputEvent) -> String:
	for essence in ESSENCE_KEYS:
		if event.is_action_pressed("beat_" + essence):
			return essence
	return ""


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
