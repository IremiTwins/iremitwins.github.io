class_name MageAnim
extends RefCounted
## The mage's animations: which one plays, casting while walking, and the one-time
## setup of the imported KayKit Mage model. The player script says what the mage is
## doing; this picks the animation that shows it.

# The speed each animation was drawn for. The animation is played faster or
# slower to match how fast the mage is really moving, so the feet slide less.
const WALK_ANIM_SPEED := 1.0
const RUN_ANIM_SPEED := 2.4
const STAFF := preload("res://characters/mage2/staff.gltf")
const BLEND := 0.2   ## seconds of cross-fade between walking, running and idling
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
## How fast each cast animation is played (the last two are slow, so they are sped up to fit).
const CAST_SPEED := {"Spellcasting": 1.0, "Spellcast_Shoot": 1.0, "Spellcast_Raise": 2.4, "Spellcast_Long": 2.6, "Blocking": 1.0}
## Poses held for as long as they last, the legs walking under them: the gathering cast, and
## the Knight's raised shield (only the Knight has "Blocking"; player/knight.gd).
const HELD := ["Spellcasting", "Blocking"]

var body: CharacterBody3D   ## the player
var anim: AnimationPlayer
var visual: Node3D
var _cast_anim := ""        ## the cast animation playing, without its legs ("Spellcast_Shoot")
var _busy := 0.0            ## seconds a one-off animation (landing, flinch, dodge) still has before walking/idle may replace it


func _init(player: CharacterBody3D, player_anim: AnimationPlayer, player_visual: Node3D) -> void:
	body = player
	anim = player_anim
	visual = player_visual


## One-time setup of the imported Mage model.
func setup(skeleton: Node) -> void:
	# These animations should repeat for as long as they are playing.
	for anim_name in ["Idle", "Walking_A", "Running_A", "Jump_Idle", "Blocking"]:
		if anim.has_animation(anim_name):
			anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_make_cast_walks()
	# The older model came with every prop attached at once: keep the staff only.
	for prop in ["handslot_r/1H_Wand", "handslot_l/Spellbook", "handslot_l/Spellbook_open"]:
		if skeleton.has_node(prop):
			skeleton.get_node(prop).hide()
	anim.play("Idle")


## The newer model holds nothing: puts the staff (characters/mage2/staff.gltf) in its right
## hand, on a bone attachment named as the older model's was. Returns the hand.
static func hold_staff(skeleton: Skeleton3D) -> Node3D:
	var hand := BoneAttachment3D.new()
	hand.name = "handslot_r"
	hand.bone_name = "handslot.r"
	skeleton.add_child(hand)
	hand.add_child(STAFF.instantiate())
	return hand


## Plays a short one-off animation (a landing, a flinch, a dodge). Walking and idling
## wait `seconds` before taking over again. `from` skips the start of the animation.
func play_once(animation: String, seconds: float, speed := 1.0, from := 0.0) -> void:
	_busy = seconds
	anim.speed_scale = 1.0
	anim.play(animation, 0.08, speed)
	if from > 0.0:
		anim.seek(from, true)


## Starts a cast animation (one of CAST_ANIMS), with legs to match how the mage is moving.
func play_cast(base: String) -> void:
	_cast_anim = base
	_busy = 0.0
	anim.speed_scale = 1.0
	anim.play(base + _legs(), 0.1, CAST_SPEED[base])


## The gesture that sends the spell off. It fits the spell: a throw for a bolt, both
## arms raised for a burst, a long weave for a ward.
func play_gesture(recipe: Dictionary) -> void:
	if recipe["ward"]:
		play_cast("Spellcast_Long")
	elif recipe["arrows"].is_empty():
		play_cast("Spellcast_Raise")
	else:
		play_cast("Spellcast_Shoot")


## The mage falls.
func play_death() -> void:
	anim.speed_scale = 1.0
	anim.play("Death_A", 0.1)


## Each physics step. While a cast plays, keeps its legs in step with the walking;
## otherwise picks the animation that matches what the mage is doing right now.
func update(delta: float, casting: bool) -> void:
	if casting:
		_update_cast_legs()
		return
	_busy = maxf(_busy - delta, 0.0)
	if _busy > 0.0:
		return  # a landing, flinch or dodge is playing
	if body.knight != null and body.knight.blocking:   # the shield held up, the legs walking under it
		var held: String = "Blocking" + _legs()
		anim.speed_scale = 1.0
		if anim.current_animation != held:
			anim.play(held, 0.12)
		return

	var ground_speed := Vector2(body.velocity.x, body.velocity.z).length()
	var target := "Idle"
	var playback_speed := 1.0

	if not body.is_on_floor():
		if anim.current_animation == "Jump_Start" and anim.is_playing():
			return   # still pushing off
		target = "Jump_Idle"
	elif ground_speed > (body.walk_speed + body.run_speed) * 0.5:
		target = "Running_A"
		playback_speed = clampf(ground_speed / RUN_ANIM_SPEED, 0.7, 1.7)
	elif ground_speed > 0.15:
		target = "Walking_A"
		playback_speed = clampf(ground_speed / WALK_ANIM_SPEED, 0.7, 1.7)

	anim.speed_scale = playback_speed
	if anim.current_animation != target:
		anim.play(target, BLEND)


## Which legs go under a cast right now: "" standing, or one of LEGS, by which way the mage
## is moving compared with the way the body faces.
func _legs() -> String:
	var moving := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if moving.length() < 0.4 or not body.is_on_floor():
		return ""
	if moving.length() > (body.walk_speed + body.run_speed) * 0.5:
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
	anim.play(wanted, 0.18, CAST_SPEED[_cast_anim])
	if _cast_anim != "Spellcasting":   # the gathering pose is held, so it has no place to keep
		anim.seek(minf(so_far, anim.current_animation_length), true)


## Makes the "casting while walking" animations: for every cast animation and every way
## the legs can go, a copy of the cast with its leg movement swapped for the walk's.
## The copies are named cast + legs, such as "Spellcast_ShootWalk".
func _make_cast_walks() -> void:
	var library := anim.get_animation_library("")
	for base: String in CAST_ANIMS + (["Blocking"] if library.has_animation("Blocking") else []):
		# How fast the cast is played, so the legs can be slowed to match and step at their own pace.
		var cast_speed: float = CAST_SPEED[base]
		for legs: String in LEGS:
			if library.has_animation(base + legs):   # made already, by an earlier visit to this level
				continue
			var walk := anim.get_animation(LEGS[legs][0])
			var pace: float = LEGS[legs][1] / cast_speed   # leg seconds per second of this animation
			var made: Animation = anim.get_animation(base).duplicate(true)
			if base in HELD:
				# The gathering pose (or the shield) is held for as long as the cast takes: keep its last pose
				# and loop the legs under it.
				made.length = walk.length / pace
				made.loop_mode = Animation.LOOP_LINEAR
			for track in made.get_track_count():
				var bone := str(made.track_get_path(track)).get_slice(":", 1)
				var from := walk.find_track(made.track_get_path(track), made.track_get_type(track))
				if _is_leg(bone) and from >= 0:
					_tile_keys(made, track, walk, from, pace)
				elif base in HELD:
					_hold_last_key(made, track)
			library.add_animation(base + legs, made)


static func _is_leg(bone: String) -> bool:
	for part in ["leg", "foot", "toes", "knee", "heel", "roll"]:
		if bone.contains(part):
			return true
	return false


## Replaces a track's keys with another animation's, repeated end to end to fill the length.
static func _tile_keys(made: Animation, track: int, walk: Animation, from: int, pace: float) -> void:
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
static func _hold_last_key(made: Animation, track: int) -> void:
	var count := made.track_get_key_count(track)
	if count == 0:
		return
	var last = made.track_get_key_value(track, count - 1)
	while made.track_get_key_count(track) > 0:
		made.track_remove_key(track, 0)
	made.track_insert_key(track, 0.0, last)
