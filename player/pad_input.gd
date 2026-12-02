class_name PadInput
extends RefCounted
## A gamepad in play, first slice (run 271): the left stick moves (the move actions), the right
## stick looks (polled each frame: `look`), the right trigger casts and the left trigger
## surge-casts (pressed once per pull: `triggers`), the face buttons pick slots 1 to 4, and
## clicking the left stick runs. The board and the menus stay mouse and keys for now.

const STICK_DEAD := 0.18      ## how far a stick must lean before it counts
const LOOK_SPEED := 2.6       ## radians a second the camera turns with the right stick right over (times the Mouse look speed setting)
const PITCH_SHARE := 0.6      ## up and down turn this much slower than left and right
const TRIGGER := 0.5          ## how far a trigger is pulled before it counts
const FACE_SLOTS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]   ## slots 1 to 4
const MOVES := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0]}
## Run 279: a light rumble for some of the camera's kicks: [weak motor, strong motor, seconds],
## scaled by the Screen shake setting (off: none).
const RUMBLE := {"hurt": [0.35, 0.7, 0.25], "surge": [0.5, 0.45, 0.35], "big_cast": [0.4, 0.15, 0.18]}
static var last_rumble := []   ## the last rumble asked for [weak, strong, seconds] (tests read it; [] for none)
const PAD_CAST := "pad_cast"          ## the triggers, as actions of their own: a pull is pressed once
const PAD_SURGE := "pad_surge"


## Puts the gamepad's sticks and buttons on the actions (PlayerKeys.setup makes the actions).
static func add_to_actions() -> void:
	for action in MOVES:
		var motion := InputEventJoypadMotion.new()
		motion.axis = MOVES[action][0]
		motion.axis_value = MOVES[action][1]
		InputMap.action_add_event(action, motion)
		InputMap.action_set_deadzone(action, STICK_DEAD)
	_button("run", JOY_BUTTON_LEFT_STICK)
	for i in FACE_SLOTS.size():
		_button("slot_%d" % (i + 1), FACE_SLOTS[i])
	for pair in [[PAD_CAST, JOY_AXIS_TRIGGER_RIGHT], [PAD_SURGE, JOY_AXIS_TRIGGER_LEFT]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0], TRIGGER)
			var pull := InputEventJoypadMotion.new()
			pull.axis = pair[1]
			pull.axis_value = 1.0
			InputMap.action_add_event(pair[0], pull)


static func _button(action: String, button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.button_index = button
	InputMap.action_add_event(action, press)


## Each frame, for the player `m`: the right stick turns the camera, and a trigger pulled is
## a click (cast, or surge-cast), once per pull.
static func update(m: CharacterBody3D, delta: float) -> void:
	if m.dead:
		return
	look(m, Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)), delta)
	triggers(m, Input.is_action_just_pressed(PAD_CAST), Input.is_action_just_pressed(PAD_SURGE))


## The right stick leaning `stick` (-1 to 1 each way) for `delta` seconds turns the camera.
static func look(m: CharacterBody3D, stick: Vector2, delta: float) -> void:
	if stick.length() < STICK_DEAD:
		return
	var speed := LOOK_SPEED * Settings.look * delta
	m.camera_pivot.rotation.y -= stick.x * speed
	m.spring_arm.rotation.x = clampf(m.spring_arm.rotation.x - stick.y * speed * PITCH_SHARE,
		deg_to_rad(m.min_pitch_degrees), deg_to_rad(m.max_pitch_degrees))


## A trigger pulled: the same as the cast (or surge-cast) key, pressed once.
static func triggers(m: CharacterBody3D, cast: bool, surge: bool) -> void:
	for pair in [[cast, "cast"], [surge, "surge_cast"]]:
		if pair[0]:
			var press := InputEventAction.new()
			press.action = pair[1]
			press.pressed = true
			PlayerKeys.handle(m, press)


## The camera kicked for `name` (player/camera_shake.gd): every gamepad rumbles a little, if
## that kick has a row in RUMBLE and the Screen shake setting is on.
static func rumble(name: String) -> void:
	if not RUMBLE.has(name) or Settings.shake <= 0.0:
		return
	var row: Array = RUMBLE[name]
	var scale := minf(Settings.shake, 1.0)
	last_rumble = [row[0] * scale, row[1] * scale, row[2]]
	for device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, last_rumble[0], last_rumble[1], last_rumble[2])
