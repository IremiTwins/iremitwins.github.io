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
## is up to the SpellCaster child. Beside it: player_keys.gd (the keys),
## cast_change.gd (what a beat does to the spell), mage_anim.gd (animations).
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
## the spell that is about to leave (see player/mage_beats.gd).
@export var cast_seconds_min := 0.7        ## the quickest any seal casts
@export var cast_seconds_per_mana := 0.02  ## extra seconds for each point of mana the seal costs
@export var cast_seconds_max := 2.6        ## the slowest
@export var cast_recovery := 0.35          ## seconds after the spell leaves before the mage can move or cast again
@export var cast_release_time := 0.25      ## how far into the casting gesture the spell leaves the hand
@export var beat_window := 0.11            ## a press this close to a beat (seconds either side) counts
@export var perfect_refund := 0.25         ## share of the seal's cost given back for a perfect beat

@export var max_health := 10               ## in a wave run; outside one the mage cannot be hurt

const HURT_GRACE := 0.7   ## seconds after being hit during which nothing else can hit
const BASE_FOV := 70.0     ## the camera's field of view, in degrees
const RUN_FOV := 6.0       ## how much wider it opens while running (0 = not at all)
const FOV_EASE := 4.0      ## how quickly it opens and closes (higher = quicker)
const FOLLOW_EASE := 9.0   ## how quickly the camera's height follows the mage (jumps, landings, slopes); 0 = fixed to them
const FOLLOW_MOST := 0.8   ## the most it lags behind, in metres, so a long fall never leaves the mage off screen
@export var beat_surge := 0.07             ## how much of the surge one beat fills

@export_group("Camera")
@export var mouse_sensitivity := 0.003
@export var min_pitch_degrees := -70.0  ## how far the camera can look down
@export var max_pitch_degrees := 25.0   ## how far the camera can look up

const SEAL_FLASH := preload("res://spells/seal_flash.tscn")
## The dodge's numbers are at the top of player/mage_dodge.gd.

# --- Node references --------------------------------------------------------
@onready var visual: Node3D = $Visual
@onready var anim: AnimationPlayer = get_node_or_null("Visual/Mage/AnimationPlayer")   ## made in _ready (the newer model has none)
@onready var staff_hand: Node3D = get_node_or_null("Visual/Mage/Rig_Medium/Skeleton3D/handslot_r")   ## made in _ready too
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
var dodging := MageDodge.new(self)   ## the dodge (player/mage_dodge.gd)
var aura := MageAura.new()           ## boons the mage is wrapped in (player/mage_aura.gd)
var _air_time := 0.0
var hurt_flash := 0.0      ## seconds of red at the edge of the screen left (the HUD draws it)
var _grace := 0.0          ## seconds left during which the mage cannot be hit again
var _cast_length := 0.7    ## seconds from starting this cast to the spell leaving
var _gestured := false     ## has the casting gesture started yet?
var beats := MageBeats.new(self)   ## the beats of a cast and what a press on one does (player/mage_beats.gd)
var casting := MageCast.new(self)  ## starting a cast, the ring's view of it, it running on (player/mage_cast.gd)
var _cast_recipe = null    ## what is being cast, including anything added on a beat
var _cast_cost := 0        ## what it costs as it stands
var _cast_changed := false
var _surging := false      ## this cast is paid for by the surge
var beat_pop := {"text": "", "color": Color.WHITE, "time": 0.0}   ## big words for a moment (the HUD draws them)
var _spell_in_hand = null  ## the spell being cast right now
var _slot_in_hand := 0     ## the slot it came from
var _was_on_floor := true
var _stride := 0.0         ## metres walked since the last footstep sound
var shaker := CameraShake.new()   ## how hard the camera shakes (player/camera_shake.gd)
var _camera_side := 0.7    ## the camera's normal offset to the right
var _pivot_height := 1.3   ## the camera pivot's place above the mage's feet (from the scene)
var _camera_y := NAN       ## the height the camera pivot is easing towards the mage at, in the world
var _anim: MageAnim        ## picks and plays the mage's animations (player/mage_anim.gd)


func _ready() -> void:
	PlayerKeys.setup()
	var skeleton: Skeleton3D = $Visual/Mage.find_child("Skeleton3D")
	if anim == null:   # the newer KayKit mage: shared animations, and the staff put in its hand
		anim = RigAnims.give($Visual/Mage, RigAnims.MAGE)
		staff_hand = MageAnim.hold_staff(skeleton)
	_anim = MageAnim.new(self, anim, visual)
	_anim.setup(skeleton)
	RimLight.apply(visual)   # an edge of light so the mage stands out (characters/rim_light.gd)
	ContactShadow.attach(self, visual)   # a soft dark blob under the mage's feet (characters/contact_shadow.gd)
	_pivot_height = camera_pivot.position.y
	spell_caster.caster = self
	spell_caster.hand = staff_hand
	staff_hand.add_child(HandGlow.new(self))
	add_child(aura)
	var board := get_tree().get_first_node_in_group("inscription")
	if board != null:
		board.sealed.connect(_on_inscription_sealed)
	_spawn_position = global_position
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
	elif PlayerKeys.essence_pressed(event) != "":
		_beat_press("essence", PlayerKeys.essence_pressed(event))
	elif event.is_action_pressed("inscribe"):
		open_inscription()
		get_viewport().set_input_as_handled()
	elif PlayerKeys.game_key(self, event):   # mana, menu, lessons, level, sound, full screen
		pass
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
		_anim.play_once("Jump_Start", 0.3, 1.6, 0.22)   # skip the crouch: the mage is already leaving the ground

	# Which way is the player pushing, relative to where the camera is looking?
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_pivot.rotation.y)

	# Speed up / slow down smoothly towards the wanted velocity.
	# While casting the mage can walk but not run (unless a boon says otherwise).
	var may_run: bool = not _casting or spellbook.run_while_casting
	var speed: float = (run_speed if Input.is_action_pressed("run") and may_run else walk_speed) * aura.speed()
	var accel := acceleration if is_on_floor() else air_acceleration
	var wanted := direction * speed
	dodging.update(delta, direction)
	if dodging.left > 0.0:   # mid-dodge: carried along, slowing to a run by the end
		wanted = dodging.way * dodging.speed(run_speed)
		accel = 200.0
	velocity.x = move_toward(velocity.x, wanted.x, accel * delta)
	velocity.z = move_toward(velocity.z, wanted.z, accel * delta)

	var falling_speed := -velocity.y
	move_and_slide()
	_step_sounds(delta, falling_speed)

	# Landing: a short crouch after a real fall (hardly any after a hop while running).
	if is_on_floor() and _air_time > 0.3 and not _casting and dodging.left <= 0.0:
		_anim.play_once("Jump_Land", 0.3 if direction == Vector3.ZERO else 0.12, 1.7)
	_air_time = 0.0 if is_on_floor() else _air_time + delta

	# Turn the body: towards the target while casting, otherwise towards travel.
	var face := _aim_direction if _casting else dodging.facing() if dodging.left > 0.0 else direction
	if face.length() > 0.01:
		var target_yaw := atan2(-face.x, -face.z)
		var turn := turn_speed * (2.0 if _casting else 1.0)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, minf(turn * delta, 1.0))

	casting.update(delta)
	_anim.update(delta, _casting)

	# Fell off the world? Go back to the start.
	if global_position.y < -20.0:
		global_position = _spawn_position
		velocity = Vector3.ZERO


# --- Spells ------------------------------------------------------------------

## Starts casting the chosen slot's seal (player/mage_cast.gd). True if the cast started.
## `with_surge`: spend a full surge instead of mana (right click).
func try_cast(with_surge := false) -> bool:
	return casting.start(with_surge)


# --- Beats: changing the spell while it is being cast (player/mage_beats.gd) ------------

## A key pressed during a cast: on a beat, it changes the spell (MageBeats.press).
func _beat_press(kind: String, value = null) -> void:
	beats.press(kind, value)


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


## What the HUD needs to draw the casting ring, or {} when nothing is being cast.
func cast_view() -> Dictionary:
	return casting.view()


## Opens the inscription board on the chosen slot. The world pauses until it is sealed.
func open_inscription() -> void:
	var board := get_tree().get_first_node_in_group("inscription")
	if board != null and not _casting and not dead:
		board.open(spellbook, spellbook.active)


## Called when the board is sealed: the new drawing replaces the chosen slot.
func _on_inscription_sealed(marks: Array) -> void:
	spellbook.set_marks(spellbook.active, marks)
	get_tree().call_group("hud", "seal_flare", spellbook.active)   # the slot glows gold (ui/hud.gd)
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


## Hurts the mage. Only in a wave run: in the sandbox nothing can.
func hurt(amount: int, _from: Node = null) -> void:
	if not spellbook.in_run() or dead or _grace > 0.0 or amount <= 0:
		return
	amount = aura.guarded(amount)
	health = maxi(health - amount, 0)
	_grace = HURT_GRACE
	if not _casting and health > 0:
		_anim.play_once("Hit_A", 0.3, 1.4)   # a flinch
	hurt_flash = 0.45
	shaker.kick("hurt")
	Sound.at(get_parent(), "hit", global_position + Vector3.UP, 2.0, 0.6, 0.05)
	if health > 0:
		return
	dead = true
	_casting = false
	_anim.play_death()
	Sound.at(get_parent(), "bones", global_position, 0.0, 0.7)
	died.emit()


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


## Shoves the mage. Called by spells that land near the mage.
func apply_push(impulse: Vector3) -> void:
	velocity += impulse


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


## Shakes the camera for a burst of this size at this place. Close and big shakes hard; far away, not at all.
func shake(burst_radius: float, where: Vector3) -> void:
	shaker.burst(burst_radius, global_position.distance_to(where))


## A creature took `amount` in one hit: a big one gives a small kick.
func landed_hit(amount: int) -> void:
	if amount >= CameraShake.BIG_HIT:
		shaker.kick("big_hit")


func _process(delta: float) -> void:
	# The camera sits a little to the right of the mage; a shake jitters it about that spot and dies away.
	var jitter := shaker.step(delta)
	camera.h_offset = _camera_side + jitter.x
	camera.v_offset = jitter.y
	# Running, the view widens a little, as if the camera were pulled back by the speed.
	var running: bool = Input.is_action_pressed("run") and Vector2(velocity.x, velocity.z).length() > walk_speed * 1.1
	camera.fov = lerpf(camera.fov, BASE_FOV + (RUN_FOV if running else 0.0), 1.0 - exp(-FOV_EASE * delta))
	_follow(delta)


## The camera's height eases after the mage's instead of being fixed to it, so jumps and
## landings do not jolt the view. Only the height: sideways it stays put, so the aim is exact.
func _follow(delta: float) -> void:
	var wanted := global_position.y + _pivot_height
	if FOLLOW_EASE <= 0.0 or is_nan(_camera_y):
		_camera_y = wanted
	else:
		_camera_y = lerpf(_camera_y, wanted, 1.0 - exp(-FOLLOW_EASE * delta))
		_camera_y = clampf(_camera_y, wanted - FOLLOW_MOST, wanted + FOLLOW_MOST)
	camera_pivot.position.y = _camera_y - global_position.y


## Shows a line of text on the HUD for a few seconds.
func say(text: String, seconds := 4.0) -> void:
	message = text
	message_time = seconds


# --- Dodge -------------------------------------------------------------------

## A seal with the Aura stamp wraps the mage in `element` for a while (player/mage_aura.gd).
func wrap_in(element: String, marks: int) -> void:
	aura.add(element, marks)
	var parts := Elements.parts_of(element)
	say("Aura: %s." % (" and ".join(parts) if not parts.is_empty() else element))


## The dodge (player/mage_dodge.gd) asks whether the mage may dodge now...
func may_dodge() -> bool:
	return not _casting and not dead and is_on_floor()


## ...and tells the mage when one starts: no harm until it ends, and the hop itself.
func dodged(backwards: bool) -> void:
	_grace = maxf(_grace, MageDodge.SECONDS)
	_anim.play_once("Dodge_Backward" if backwards else "Dodge_Forward", MageDodge.SECONDS, 1.25)
	Sound.at(get_parent(), "jump", global_position, -8.0, 1.4)


## Starts a dodge along `direction` (backwards if it is zero). False if the mage cannot dodge right now.
func dodge(direction: Vector3) -> bool:
	return dodging.start(direction)
