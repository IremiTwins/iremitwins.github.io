extends CharacterBody3D
## The player: a mage who can walk, run, jump and cast drawn seals.
##
## Controls
##   WASD / arrow keys   move (relative to the camera)
##   Shift               run
##   Space               jump
##   Left click or F     cast the chosen seal (aimed at the crosshair)
##   1 to 5              choose a spell slot
##   Q                   open the inscription board and redraw the chosen slot
##   - and =             less / more mana to play with        0   unlimited mana on / off
##   T                   lessons on / off                     F11 full screen
##   F2                  switch between the forest and the training yard
##   M                   sound on / off
##   While the cast bar fills, on a beat:
##     the cast button again   perfect: mana back, faster, one size bigger
##   Right click or H        cast with a full surge: free, whatever it costs
##     Z X C V B N             add fire / frost / water / wind / lightning / earth
##     E  R  G                 more bolts / bigger / on yourself
##   Mouse               look around (click the window to capture the mouse, Esc to release)
##
## This script is movement, the camera and the timing of a cast. The slots
## and mana are kept by the Spellbook child; what a spell does to the world
## is up to the SpellCaster child.
##
## Every number under "Tuning" shows up in the Inspector when you select the
## Player node, so you can change the feel of the game without touching code.

# --- Tuning -----------------------------------------------------------------
signal died

@export_group("Movement")
@export var walk_speed := 1.8          ## metres per second
@export var run_speed := 4.5           ## metres per second while holding Shift
@export var jump_velocity := 5.5       ## upward speed at the start of a jump
@export var acceleration := 14.0       ## how quickly you reach full speed on the ground
@export var air_acceleration := 3.0    ## how much you can steer in mid-air
@export var turn_speed := 12.0         ## how quickly the body turns to face its movement

@export_group("Casting")
## Casting takes time, and the more a seal costs the longer it takes. While
## the cast bar fills, beats pass along it. A key pressed on a beat changes
## the spell that is about to leave (see _beat_press).
@export var cast_seconds_min := 0.7        ## the quickest any seal casts
@export var cast_seconds_per_mana := 0.02  ## extra seconds for each point of mana the seal costs
@export var cast_seconds_max := 2.6        ## the slowest
@export var cast_recovery := 0.35          ## seconds after the spell leaves before the mage can move or cast again
@export var cast_release_time := 0.25      ## how far into the casting gesture the spell leaves the hand
@export var beat_window := 0.11            ## a press this close to a beat (seconds either side) counts
@export var perfect_refund := 0.25         ## share of the seal's cost given back for a perfect beat

@export var max_health := 10               ## in a wave run; outside one the mage cannot be hurt

const HURT_GRACE := 0.7   ## seconds after being hit during which nothing else can hit
const ESSENCE_KEYS := {"fire": KEY_Z, "frost": KEY_X, "water": KEY_C, "wind": KEY_V, "lightning": KEY_B, "earth": KEY_N}
const MAX_LIVE_MARKS := 4    ## essence marks a spell can hold, counting ones added mid-cast
const MAX_LIVE_BOLTS := 11
@export var beat_surge := 0.07             ## how much of the surge one beat fills

@export_group("Camera")
@export var mouse_sensitivity := 0.003
@export var min_pitch_degrees := -70.0  ## how far the camera can look down
@export var max_pitch_degrees := 25.0   ## how far the camera can look up

# The speed each animation was drawn for. The animation is played faster or
# slower to match how fast the mage is really moving, so the feet slide less.
const SEAL_FLASH := preload("res://spells/seal_flash.tscn")
const WALK_ANIM_SPEED := 1.0
const RUN_ANIM_SPEED := 2.4
# Casting on the move: the arms cast while the legs walk. Each cast animation gets
# a copy for every way the legs can go, made once at the start (see _make_cast_walks).
# Each entry: the animation the legs come from, and how fast the legs play.
const LEGS := {
	"Walk": ["Walking_A", 1.7],
	"Back": ["Walking_Backwards", 1.7],
	"Left": ["Running_Strafe_Left", 0.9],
	"Right": ["Running_Strafe_Right", 0.9],
	"Run": ["Running_A", 1.7],
}
const CAST_ANIMS := ["Spellcasting", "Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Long"]
const DODGE_TAP := 0.2         ## Shift let go within this many seconds is a dodge, not a run
const DODGE_SPEED := 9.0       ## metres per second at the start of a dodge
const DODGE_SECONDS := 0.32    ## how long a dodge carries the mage (nothing can hurt the mage meanwhile)
const DODGE_REST := 0.9        ## seconds before the next dodge

# --- Node references --------------------------------------------------------
@onready var visual: Node3D = $Visual
@onready var anim: AnimationPlayer = $Visual/Mage/AnimationPlayer
@onready var staff_hand: Node3D = $Visual/Mage/Rig/Skeleton3D/handslot_r
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var spell_caster: SpellCaster = $SpellCaster
@onready var spellbook: Spellbook = $Spellbook

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _spawn_position: Vector3

## The latest thing the game wants to tell the player (shown by the HUD).
var message := ""
var message_time := 0.0

# Casting state
var _casting := false
var _cast_time := 0.0
var _fired := false
var _cooldown := 0.0
var _aim_direction := Vector3.FORWARD
var health := 10
var dead := false
var _cast_anim := ""       ## the cast animation playing, without its legs ("Spellcast_Shoot")
var _cast_anim_speed := 1.0
var _busy := 0.0           ## seconds a one-off animation (landing, flinch, dodge) still has before walking/idle may replace it
var _shift_held := -1.0    ## seconds Shift has been down (-1 = it is up)
var _dodge_left := 0.0     ## seconds of the dodge in progress left
var _dodge_rest := 0.0     ## seconds until the mage may dodge again
var _dodge_way := Vector3.ZERO
var _dodge_way_is_back := false   ## the dodge in progress is a hop backwards (the mage keeps facing forwards)
var _air_time := 0.0
var hurt_flash := 0.0      ## seconds of red at the edge of the screen left (the HUD draws it)
var _grace := 0.0          ## seconds left during which the mage cannot be hit again
var _cast_length := 0.7    ## seconds from starting this cast to the spell leaving
var _gestured := false     ## has the casting gesture started yet?
var _beats: Array = []     ## the beats of this cast: {"at": seconds, "state": "open" | "hit" | "missed", "label": text}
var _cast_recipe = null    ## what is being cast, including anything added on a beat
var _cast_cost := 0        ## what it costs as it stands
var _cast_changed := false
var _flawless := false     ## every beat of this cast was hit: it is cast twice
var _surging := false      ## this cast is paid for by the surge
var beat_pop := {"text": "", "color": Color.WHITE, "time": 0.0}   ## big words for a moment (the HUD draws them)
var _spell_in_hand = null  ## the spell being cast right now
var _slot_in_hand := 0     ## the slot it came from
var _was_on_floor := true
var _stride := 0.0         ## metres walked since the last footstep sound
var _shake := 0.0          ## how hard the camera is shaking right now, in metres
var _camera_side := 0.7    ## the camera's normal offset to the right


func _ready() -> void:
	_setup_input_actions()
	_setup_model()
	spell_caster.caster = self
	spell_caster.hand = staff_hand
	var board := get_tree().get_first_node_in_group("inscription")
	if board != null:
		board.sealed.connect(_on_inscription_sealed)
	_spawn_position = global_position
	AudioServer.set_bus_mute(0, spellbook.notes["muted"])
	health = max_health
	var tutorial := _tutorial()
	if tutorial != null:
		tutorial.book = spellbook
	# The camera is only stopped by the level itself (layer 16), not by creatures or loose crates.
	spring_arm.collision_mask = 16
	spring_arm.add_excluded_object(get_rid())  # the camera should not collide with the player
	if not (Game.mode == "" and get_tree().get_first_node_in_group("overlay") != null):   # not while the menu is up
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	# Mouse look: left/right turns the camera around the player, up/down tilts it.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.y -= event.relative.x * mouse_sensitivity * Settings.look
		spring_arm.rotation.x = clampf(
			spring_arm.rotation.x - event.relative.y * mouse_sensitivity * Settings.look,
			deg_to_rad(min_pitch_degrees),
			deg_to_rad(max_pitch_degrees))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# The mouse wheel steps through the seals, wrapping round at either end.
		var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		spellbook.active = posmod(spellbook.active + step, Spellbook.SLOT_COUNT)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# The first click only grabs the mouse; it does not cast.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("cast"):
		if _casting:
			_beat_press("perfect")
		else:
			try_cast()
	elif event.is_action_pressed("surge_cast"):
		if not _casting:
			try_cast(true)
	elif event.is_action_pressed("beat_more"):
		_beat_press("more")
	elif event.is_action_pressed("beat_bigger"):
		_beat_press("bigger")
	elif event.is_action_pressed("beat_self"):
		_beat_press("self")
	elif ESSENCE_KEYS.keys().any(func(essence): return event.is_action_pressed("beat_" + essence)):
		for essence in ESSENCE_KEYS:
			if event.is_action_pressed("beat_" + essence):
				_beat_press("essence", essence)
	elif event.is_action_pressed("inscribe"):
		open_inscription()
		get_viewport().set_input_as_handled()
	elif spellbook.in_run() and (event.is_action_pressed("mana_down") or event.is_action_pressed("mana_up") or event.is_action_pressed("mana_unlimited")):
		say("Mana cannot be changed during a wave run. F1 goes back to the menu.")
	elif event.is_action_pressed("menu"):
		Game.mode = ""
		get_tree().change_scene_to_file("res://forest.tscn")
	elif event.is_action_pressed("mana_down") or event.is_action_pressed("mana_up"):
		spellbook.step_mana_max(1 if event.is_action_pressed("mana_up") else -1)
		say("You can now hold %d mana." % int(spellbook.mana_max))
	elif event.is_action_pressed("mana_unlimited"):
		spellbook.toggle_unlimited()
		say("Unlimited mana: seals cost nothing." if spellbook.unlimited else "Mana counts again.")
	elif event.is_action_pressed("lessons"):
		var tutorial := _tutorial()
		if tutorial != null:
			say(tutorial.toggle())
	elif event.is_action_pressed("switch_level"):
		# The forest is the game; the training yard is flat, open ground for trying seals out.
		var in_forest := get_tree().current_scene.scene_file_path == "res://forest.tscn"
		Game.mode = "sandbox" if in_forest else ""   # the yard is always a sandbox; the forest asks
		get_tree().change_scene_to_file("res://main.tscn" if in_forest else "res://forest.tscn")
	elif event.is_action_pressed("mute"):
		spellbook.set_note("muted", not spellbook.notes["muted"])
		AudioServer.set_bus_mute(0, spellbook.notes["muted"])
		say("Sound off. M turns it back on." if spellbook.notes["muted"] else "Sound on.")
	elif event.is_action_pressed("fullscreen"):
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	else:
		for i in Spellbook.SLOT_COUNT:
			if event.is_action_pressed("slot_%d" % (i + 1)):
				spellbook.active = i


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	message_time = maxf(message_time - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	hurt_flash = maxf(hurt_flash - delta, 0.0)
	beat_pop["time"] = maxf(beat_pop["time"] - delta, 0.0)
	if dead:   # only falling is left
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return

	# Gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump (not while casting).
	if Input.is_action_just_pressed("jump") and is_on_floor() and not _casting:
		velocity.y = jump_velocity
		Sound.at(get_parent(), "jump", global_position, -6.0)
		_play_once("Jump_Start", 0.3, 1.6, 0.22)   # skip the crouch: the mage is already leaving the ground

	# Which way is the player pushing, relative to where the camera is looking?
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_pivot.rotation.y)

	# Speed up / slow down smoothly towards the wanted velocity.
	# While casting the mage can walk but not run (unless a boon says otherwise).
	var may_run: bool = not _casting or spellbook.run_while_casting
	var speed := run_speed if Input.is_action_pressed("run") and may_run else walk_speed
	var accel := acceleration if is_on_floor() else air_acceleration
	var wanted := direction * speed
	_update_dodge(delta, direction)
	if _dodge_left > 0.0:   # mid-dodge: carried along, slowing to a run by the end
		wanted = _dodge_way * lerpf(run_speed, DODGE_SPEED, _dodge_left / DODGE_SECONDS)
		accel = 200.0
	velocity.x = move_toward(velocity.x, wanted.x, accel * delta)
	velocity.z = move_toward(velocity.z, wanted.z, accel * delta)

	var falling_speed := -velocity.y
	move_and_slide()
	_step_sounds(delta, falling_speed)

	# Landing: a short crouch after a real fall (hardly any after a hop while running).
	if is_on_floor() and _air_time > 0.3 and not _casting and _dodge_left <= 0.0:
		_play_once("Jump_Land", 0.3 if direction == Vector3.ZERO else 0.12, 1.7)
	_air_time = 0.0 if is_on_floor() else _air_time + delta

	# Turn the body: towards the target while casting, otherwise towards travel.
	var face := _aim_direction if _casting else (-_dodge_way if _dodge_way_is_back else _dodge_way) if _dodge_left > 0.0 else direction
	if face.length() > 0.01:
		var target_yaw := atan2(-face.x, -face.z)
		var turn := turn_speed * (2.0 if _casting else 1.0)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, minf(turn * delta, 1.0))

	_update_cast(delta)
	_update_animation()

	# Fell off the world? Go back to the start.
	if global_position.y < -20.0:
		global_position = _spawn_position
		velocity = Vector3.ZERO


# --- Spells ------------------------------------------------------------------

## Starts casting the chosen slot's seal, if the mage is ready and can pay
## for it. Returns true if the cast started.
## `with_surge`: spend a full surge instead of mana (right click).
func try_cast(with_surge := false) -> bool:
	if _casting or _cooldown > 0.0 or dead:
		return false
	var problem := spellbook.pay_for_chosen(with_surge)
	if problem != "":
		say(problem)
		return false
	_spell_in_hand = spellbook.chosen()["tree"]
	_slot_in_hand = spellbook.active
	_casting = true
	_fired = false
	_gestured = false
	_cast_time = 0.0
	_cast_cost = spellbook.chosen()["cost"]
	_cast_recipe = spellbook.chosen()["reading"]["recipe"].duplicate(true)
	_cast_changed = false
	_flawless = false
	_surging = with_surge
	if with_surge:
		_pop("SURGE!", Color(1.0, 0.8, 0.3))
	_cast_length = clampf(cast_seconds_min + _cast_cost * cast_seconds_per_mana, cast_seconds_min, cast_seconds_max) * spellbook.cast_haste
	# Longer casts have more beats: more chances to change the spell on its way out.
	_beats = []
	for share in ([0.55] if _cast_length < 1.0 else [0.4, 0.75] if _cast_length < 1.8 else [0.3, 0.55, 0.8]):
		_beats.append({"at": _cast_length * share, "state": "open", "label": ""})
	_cooldown = _cast_length + cast_recovery
	# Turn to face where the camera is facing.
	var forward := -camera_pivot.global_basis.z
	_aim_direction = Vector3(forward.x, 0.0, forward.z).normalized()
	anim.speed_scale = 1.0
	_busy = 0.0
	_play_cast("Spellcasting", 1.0)   # gathering the spell, until it is time for the gesture
	_glow_hand()
	Sound.at(get_parent(), "cast_burst", global_position + Vector3.UP, -4.0)
	return true


## The gesture that sends the spell off. It fits the spell: a throw for a bolt, both
## arms raised for a burst, a long weave for a ward. (The last two are slow
## animations, so they are played faster to fit.)
func _play_gesture() -> void:
	_gestured = true
	if _cast_recipe["ward"]:
		_play_cast("Spellcast_Long", 2.6)
	elif _cast_recipe["arrows"].is_empty():
		_play_cast("Spellcast_Raise", 2.4)
	else:
		_play_cast("Spellcast_Shoot", 1.0)


## Starts a cast animation, with legs to match how the mage is moving.
func _play_cast(base: String, speed: float) -> void:
	_cast_anim = base
	_cast_anim_speed = speed
	anim.play(base + _legs(), 0.1, speed)


## Which legs go under a cast right now: "" standing, or one of LEGS, by which way the mage
## is moving compared with the way the body faces.
func _legs() -> String:
	var moving := Vector3(velocity.x, 0.0, velocity.z)
	if moving.length() < 0.4 or not is_on_floor():
		return ""
	if moving.length() > (walk_speed + run_speed) * 0.5:
		return "Run"
	var ahead := -visual.global_basis.z
	var along := moving.normalized().dot(ahead)
	if absf(along) > 0.6:
		return "Walk" if along > 0.0 else "Back"
	return "Right" if moving.dot(visual.global_basis.x) > 0.0 else "Left"


## While a cast plays, swaps its legs when the mage starts, stops or changes the way it walks.
## The arms carry on from where they were.
func _update_cast_legs() -> void:
	var wanted := _cast_anim + _legs()
	if _cast_anim == "" or anim.current_animation == wanted or not anim.current_animation.begins_with(_cast_anim):
		return
	var so_far := anim.current_animation_position
	anim.play(wanted, 0.18, _cast_anim_speed)
	if _cast_anim != "Spellcasting":   # the gathering pose is held, so it has no place to keep
		anim.seek(minf(so_far, anim.current_animation_length), true)


# --- Beats: changing the spell while it is being cast -------------------------------------

## A key pressed during a cast. If it lands on a beat, the spell changes:
##   "perfect"  (the cast button again) some mana back, and the rest of the cast goes twice as fast
##   "essence"  one more mark of that essence: bigger, or a blend if it is a second kind
##   "more"     two more bolts (or, for a spell that does not fly, one bolt: it flies)
##   "bigger"   one more mark of what it already holds
##   "self"     no bolts: it goes off around the mage
## Each beat takes one press. A press off the beat wastes the next beat, so
## mashing does not work. Doing nothing costs nothing.
func _beat_press(kind: String, value = null) -> void:
	if not _casting or _fired:
		return
	var beat: Dictionary = {}
	for candidate in _beats:
		if candidate["state"] == "open":
			beat = candidate
			break
	if beat.is_empty():
		return
	if absf(_cast_time - beat["at"]) > beat_window * spellbook.beat_ease:
		beat["state"] = "missed"
		beat["label"] = "early" if _cast_time < beat["at"] else "late"
		Sound.ui(self, "ui_error", -10.0)
		return
	var result := _change_cast(kind, value)
	beat["state"] = "hit" if result[0] else "missed"
	beat["label"] = result[1]
	if not result[0]:
		Sound.ui(self, "ui_error", -10.0)
		return
	# A beat that lands is worth something every time: the change is free, the
	# surge fills, and the screen says so. Each one in a row rings higher.
	var hits := _beats.filter(func(b): return b["state"] == "hit").size()
	gain_surge(beat_surge)
	_shake = maxf(_shake, 0.05)
	Sound.ui(self, "ui_seal", -3.0, 1.1 + 0.25 * hits)
	_pop(result[1].to_upper() + "!", Color(1.0, 0.88, 0.4))
	# Every beat of a cast with two or more: the whole spell is cast a second time, for nothing.
	if _beats.size() >= 2 and hits == _beats.size():
		_flawless = true
		_pop("FLAWLESS!  CAST TWICE", Color(0.6, 1.0, 0.7))
		Sound.ui(self, "chime_lesson", -3.0, 1.3)


## Big words in the middle of the screen for a moment (the HUD draws them).
func _pop(text: String, color: Color) -> void:
	beat_pop = {"text": text, "color": color, "time": 1.0}


## Fills the surge. Called when the mage hurts something or hits a beat.
func gain_surge(amount: float) -> void:
	var was_full: bool = spellbook.surge >= 1.0
	spellbook.surge = minf(spellbook.surge + amount, 1.0)
	if spellbook.surge >= 1.0 and not was_full:
		say("Surge is full. Right click casts the chosen seal for nothing, whatever it costs.", 6.0)
		Sound.ui(self, "chime_blend", -5.0, 0.8)


## Applies one change to the spell being cast. Returns [did it work, a word or two for the cast bar].
func _change_cast(kind: String, value) -> Array:
	if kind == "perfect":
		if not spellbook.unlimited and not _surging:
			spellbook.mana = minf(spellbook.mana + _cast_cost * perfect_refund, spellbook.mana_max)
		# The spell is also one size bigger, if it can be.
		var kinds_now := Seal.essences_of(_cast_recipe)
		var grown := not kinds_now.is_empty() and Seal.essence_count(_cast_recipe) < MAX_LIVE_MARKS
		if grown:
			_cast_recipe[kinds_now[0]] += 1
			_cast_changed = true
		# Everything still to come happens in half the time.
		for beat in _beats:
			if beat["at"] > _cast_time:
				beat["at"] = _cast_time + (beat["at"] - _cast_time) * 0.5
		_cast_length = _cast_time + (_cast_length - _cast_time) * 0.5
		_cooldown = (_cast_length - _cast_time) + cast_recovery
		return [true, "perfect, bigger" if grown else "perfect"]
	var changed: Dictionary = _cast_recipe.duplicate(true)
	var label := ""
	var kinds := Seal.essences_of(changed)
	match kind:
		"essence":
			if not spellbook.knows(value):
				return [false, "no scroll for " + value]
			if not value in kinds and kinds.size() >= 2:
				return [false, "two essences at most"]
			if Seal.essence_count(changed) >= MAX_LIVE_MARKS:
				return [false, "full"]
			changed[value] += 1
			label = Seal.element_word(changed)
		"bigger":
			if kinds.is_empty() or Seal.essence_count(changed) >= MAX_LIVE_MARKS:
				return [false, "full" if not kinds.is_empty() else "nothing to grow"]
			changed[kinds[0]] += 1
			label = "bigger"
		"more":
			if changed["arrows"].is_empty():
				changed["arrows"] = [0.0]
				label = "it flies"
			elif changed["arrows"].size() + 2 > MAX_LIVE_BOLTS:
				return [false, "full"]
			else:
				var spread := 30.0
				while changed["arrows"].has(spread):
					spread += 30.0
				changed["arrows"].append_array([-spread, spread])
				label = "%d bolts" % changed["arrows"].size()
		"self":
			if changed["arrows"].is_empty():
				return [false, "already on you"]
			changed["arrows"] = []
			label = "on yourself"
	if not Seal.is_complete(changed):
		return [false, "nothing to change"]
	# A change made on a beat costs nothing: hitting the beat is the price.
	_cast_recipe = changed
	_cast_changed = true
	return [true, label]


## What the HUD needs to draw the cast bar, or {} when nothing is being cast.
func cast_view() -> Dictionary:
	if not _casting or _fired:
		return {}
	return {"progress": clampf(_cast_time / _cast_length, 0.0, 1.0), "length": _cast_length, "window": beat_window * spellbook.beat_ease,
		"beats": _beats, "name": Seal.short_name(_cast_recipe), "changed": _cast_changed,
		"color": Elements.INFO[Seal.element_of(_cast_recipe)]["color"] if Seal.element_of(_cast_recipe) != "" else Color(0.85, 0.87, 0.95),
		"surging": _surging}


func _update_cast(delta: float) -> void:
	if not _casting:
		return
	_update_cast_legs()
	_cast_time += delta
	for beat in _beats:   # a beat nobody pressed for simply goes by
		if beat["state"] == "open" and _cast_time > beat["at"] + beat_window * spellbook.beat_ease:
			beat["state"] = "missed"
	if not _gestured and _cast_time >= _cast_length - cast_release_time:
		_play_gesture()
	if not _fired and _cast_time >= _cast_length:
		_fired = true
		if _cast_changed:
			_spell_in_hand = Seal.to_tree(_cast_recipe, spellbook.recipes(), null, [_slot_in_hand])
		_show_seal()
		spell_caster.cast(_spell_in_hand)
		if _flawless:   # every beat was hit: once more, a moment later
			var again = _spell_in_hand
			get_tree().create_timer(0.4, false).timeout.connect(func(): spell_caster.cast(again))
		if _surging:
			_shake = maxf(_shake, 0.25)
			Sound.at(get_parent(), "lightning", global_position + Vector3.UP, 0.0, 0.7)
		for element in spellbook.discover(_spell_in_hand):
			var parts := Elements.parts_of(element)
			say("New blend: %s (%s + %s). %d of %d found." % [Elements.INFO[element]["name"], parts[0], parts[1],
				spellbook.notes["found"].size(), Elements.BLENDS.size()])
			Sound.ui(self, "chime_blend", -4.0)
	if _cast_time >= _cast_length + cast_recovery:
		_casting = false


## Opens the inscription board on the chosen slot. The world pauses until it is sealed.
func open_inscription() -> void:
	var board := get_tree().get_first_node_in_group("inscription")
	if board != null and not _casting and not dead:
		board.open(spellbook, spellbook.active)


## Called when the board is sealed: the new drawing replaces the chosen slot.
func _on_inscription_sealed(marks: Array) -> void:
	spellbook.set_marks(spellbook.active, marks)
	var slot := spellbook.chosen()
	var tutorial := _tutorial()
	var board := get_tree().get_first_node_in_group("inscription")
	# A lesson is passed by making the seal, not by sealing one that was already there.
	var made_now: bool = board == null or board.changed()
	var lesson_news: String = tutorial.seal_drawn(slot["reading"]["recipe"]) if tutorial != null and made_now else ""
	if lesson_news != "":
		say(lesson_news, 7.0)
		Sound.ui(self, "chime_lesson", -4.0)
	else:
		say("Sealed into slot %d: %s." % [spellbook.active + 1, slot["name"]] if slot["tree"] != null
			else "That seal does nothing yet, so slot %d is empty." % (spellbook.active + 1))


func _tutorial() -> Tutorial:
	return get_tree().get_first_node_in_group("tutorial") as Tutorial


## Flashes the chosen slot's seal in the air in front of the mage as the spell goes off.
func _show_seal() -> void:
	var flash := SEAL_FLASH.instantiate()
	var slot: Dictionary = spellbook.slots[_slot_in_hand]   # the slot the cast began with, even if another is chosen by now
	flash.marks = slot["marks"]
	flash.reading = slot["reading"]
	if _cast_changed:   # show the seal as it ended up, not as it was written
		flash.marks = InkReader.ink_for(_cast_recipe)
		flash.reading = InkReader.read(flash.marks)
	flash.slots = spellbook.slots
	Elements.place(get_parent(), flash, global_position + _aim_direction * 1.1 + Vector3.UP * 1.5)
	flash.look_at(flash.global_position + _aim_direction)


## Hurts the mage. Only in a wave run: in the sandbox nothing can.
func hurt(amount: int, _from: Node = null) -> void:
	if not spellbook.in_run() or dead or _grace > 0.0 or amount <= 0:
		return
	health = maxi(health - amount, 0)
	_grace = HURT_GRACE
	if not _casting and health > 0:
		_play_once("Hit_A", 0.3, 1.4)   # a flinch
	hurt_flash = 0.45
	_shake = maxf(_shake, 0.16)
	Sound.at(get_parent(), "hit", global_position + Vector3.UP, 2.0, 0.6, 0.05)
	if health > 0:
		return
	dead = true
	_casting = false
	anim.speed_scale = 1.0
	anim.play("Death_A", 0.1)
	Sound.at(get_parent(), "bones", global_position, 0.0, 0.7)
	died.emit()


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


## Shoves the mage. Called by spells that land near the mage.
func apply_push(impulse: Vector3) -> void:
	velocity += impulse


## Shows a line of text on the HUD for a few seconds.
## Footsteps (one every stride, quicker when running) and the thump of landing.
func _step_sounds(delta: float, falling_speed: float) -> void:
	if is_on_floor() and not _was_on_floor and falling_speed > 2.0:
		Sound.at(get_parent(), "land", global_position, clampf(falling_speed - 10.0, -8.0, 0.0))
	_was_on_floor = is_on_floor()
	var pace := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or pace < 0.5:
		_stride = 0.0
		return
	_stride += pace * delta
	var stride_length := 0.85 if pace < 2.5 else 1.5
	if _stride >= stride_length:
		_stride = 0.0
		Sound.at(get_parent(), "step", global_position, -9.0 if pace < 2.5 else -5.0, 1.0, 0.18)


## A light in the mage's hands for the length of the cast, in the spell's colour.
func _glow_hand() -> void:
	var element := Seal.element_of(_cast_recipe)
	var glow := OmniLight3D.new()
	glow.light_color = Elements.INFO[element]["color"] if element != "" else Color(0.8, 0.8, 0.9)
	glow.omni_range = 4.5
	glow.light_energy = 0.0
	glow.position = Vector3(0, 1.25, 0) + _aim_direction * 0.55
	add_child(glow)
	var tween := glow.create_tween()
	tween.tween_property(glow, "light_energy", 3.5, _cast_length)
	tween.tween_property(glow, "light_energy", 0.0, cast_recovery + 0.15)
	tween.tween_callback(glow.queue_free)


## Shakes the camera for a burst of this size at this place. Close and big shakes hard; far away, not at all.
func shake(burst_radius: float, where: Vector3) -> void:
	var distance := global_position.distance_to(where)
	_shake = maxf(_shake, clampf(burst_radius * 0.09 * (1.0 - distance / 22.0), 0.0, 0.3))


func _process(delta: float) -> void:
	# The camera sits a little to the right of the mage; a shake jitters it about that spot and dies away.
	_shake = move_toward(_shake, 0.0, delta * 0.7)
	camera.h_offset = _camera_side + randf_range(-1.0, 1.0) * _shake
	camera.v_offset = randf_range(-1.0, 1.0) * _shake


func say(text: String, seconds := 4.0) -> void:
	message = text
	message_time = seconds


# --- Animation --------------------------------------------------------------

## Plays a short one-off animation (a landing, a flinch, a dodge). Walking and idling
## wait `seconds` before taking over again. `from` skips the start of the animation.
func _play_once(animation: String, seconds: float, speed := 1.0, from := 0.0) -> void:
	_busy = seconds
	anim.speed_scale = 1.0
	anim.play(animation, 0.08, speed)
	if from > 0.0:
		anim.seek(from, true)


## The dodge: tap Shift (holding it is running). A quick hop the way the mage is moving,
## or backwards when standing still. Nothing can hurt the mage until it ends.
func _update_dodge(delta: float, direction: Vector3) -> void:
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	_dodge_rest = maxf(_dodge_rest - delta, 0.0)
	if Input.is_action_pressed("run"):
		_shift_held = maxf(_shift_held, 0.0) + delta
		return
	var tapped := _shift_held >= 0.0 and _shift_held <= DODGE_TAP
	_shift_held = -1.0
	if tapped:
		dodge(direction)


## Starts a dodge along `direction` (backwards if it is zero). False if the mage cannot dodge right now.
func dodge(direction: Vector3) -> bool:
	if _casting or dead or not is_on_floor() or _dodge_rest > 0.0:
		return false
	var backwards := direction.length() < 0.1
	_dodge_way = visual.global_basis.z if backwards else direction.normalized()
	_dodge_way.y = 0.0
	_dodge_left = DODGE_SECONDS
	_dodge_rest = DODGE_REST
	_grace = maxf(_grace, DODGE_SECONDS)
	if backwards:
		_dodge_way = _dodge_way.normalized()
		_play_once("Dodge_Backward", DODGE_SECONDS, 1.25)
		_dodge_way_is_back = true
	else:
		_play_once("Dodge_Forward", DODGE_SECONDS, 1.25)
		_dodge_way_is_back = false
	Sound.at(get_parent(), "jump", global_position, -8.0, 1.4)
	return true


## Picks the animation that matches what the mage is doing right now.
func _update_animation() -> void:
	if _casting:
		return  # the cast animation is playing
	_busy = maxf(_busy - get_physics_process_delta_time(), 0.0)
	if _busy > 0.0:
		return  # a landing, flinch or dodge is playing

	var ground_speed := Vector2(velocity.x, velocity.z).length()
	var target := "Idle"
	var playback_speed := 1.0

	if not is_on_floor():
		if anim.current_animation == "Jump_Start" and anim.is_playing():
			return   # still pushing off
		target = "Jump_Idle"
	elif ground_speed > (walk_speed + run_speed) * 0.5:
		target = "Running_A"
		playback_speed = clampf(ground_speed / RUN_ANIM_SPEED, 0.7, 1.7)
	elif ground_speed > 0.15:
		target = "Walking_A"
		playback_speed = clampf(ground_speed / WALK_ANIM_SPEED, 0.7, 1.7)

	anim.speed_scale = playback_speed
	if anim.current_animation != target:
		anim.play(target, 0.2)  # 0.2 s cross-fade between animations


## One-time setup of the imported Mage model.
func _setup_model() -> void:
	# These animations should repeat for as long as they are playing.
	for anim_name in ["Idle", "Walking_A", "Running_A", "Jump_Idle"]:
		anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_make_cast_walks()
	# The model comes with every prop attached at once. Keep the staff only.
	for prop in ["handslot_r/1H_Wand", "handslot_l/Spellbook", "handslot_l/Spellbook_open"]:
		$Visual/Mage/Rig/Skeleton3D.get_node(prop).hide()
	anim.play("Idle")


## Makes the "casting while walking" animations: for every cast animation and every way
## the legs can go, a copy of the cast with its leg movement swapped for the walk's.
## The copies are named cast + legs, such as "Spellcast_ShootWalk".
func _make_cast_walks() -> void:
	var library := anim.get_animation_library("")
	for base: String in CAST_ANIMS:
		# How fast the cast is played, so the legs can be slowed to match and step at their own pace.
		var cast_speed := 2.6 if base == "Spellcast_Long" else 2.4 if base == "Spellcast_Raise" else 1.0
		for legs: String in LEGS:
			if library.has_animation(base + legs):   # made already, by an earlier visit to this level
				continue
			var walk := anim.get_animation(LEGS[legs][0])
			var pace: float = LEGS[legs][1] / cast_speed   # leg seconds per second of this animation
			var made: Animation = anim.get_animation(base).duplicate(true)
			if base == "Spellcasting":
				# The gathering pose is held for as long as the cast takes: keep its last pose
				# and loop the legs under it.
				made.length = walk.length / pace
				made.loop_mode = Animation.LOOP_LINEAR
			for track in made.get_track_count():
				var bone := str(made.track_get_path(track)).get_slice(":", 1)
				var from := walk.find_track(made.track_get_path(track), made.track_get_type(track))
				if _is_leg(bone) and from >= 0:
					_tile_keys(made, track, walk, from, pace)
				elif base == "Spellcasting":
					_hold_last_key(made, track)
			library.add_animation(base + legs, made)


func _is_leg(bone: String) -> bool:
	for part in ["leg", "foot", "toes", "knee", "heel", "roll"]:
		if bone.contains(part):
			return true
	return false


## Replaces a track's keys with another animation's, repeated end to end to fill the length.
func _tile_keys(made: Animation, track: int, walk: Animation, from: int, pace: float) -> void:
	while made.track_get_key_count(track) > 0:
		made.track_remove_key(track, 0)
	var lap := 0
	while lap * walk.length / pace < made.length:
		for key in walk.track_get_key_count(from):
			var time := (lap * walk.length + walk.track_get_key_time(from, key)) / pace
			if time <= made.length:
				made.track_insert_key(track, time, walk.track_get_key_value(from, key))
		lap += 1


## Keeps only a track's last key, so that part of the body holds still in its final pose.
func _hold_last_key(made: Animation, track: int) -> void:
	var count := made.track_get_key_count(track)
	if count == 0:
		return
	var last = made.track_get_key_value(track, count - 1)
	while made.track_get_key_count(track) > 0:
		made.track_remove_key(track, 0)
	made.track_insert_key(track, 0.0, last)


# --- Input ------------------------------------------------------------------

## Creates the input actions in code so the project works straight away,
## without anything having to be set up in Project Settings > Input Map.
func _setup_input_actions() -> void:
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


func _add_action(action: StringName, keys: Array, mouse_buttons: Array = []) -> void:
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
