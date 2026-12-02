class_name Sound
extends RefCounted
## Plays the game's sounds. Everything that makes a noise calls one of two
## functions here:
##   Sound.at(node, "fire", where)   a sound at a place in the world (quieter further away)
##   Sound.ui(node, "ui_click")      a sound with no place (the board, chimes)
##
## The sound files are made by audio/make_sounds.py from noise and sine
## waves, so there is nothing to license. To change a sound, change its
## recipe there and run the script again.

const FILES := {
	"cast_bolt": preload("res://audio/cast_bolt.wav"), "cast_burst": preload("res://audio/cast_burst.wav"),
	"fizzle": preload("res://audio/fizzle.wav"),
	"fire": preload("res://audio/fire.wav"), "frost": preload("res://audio/frost.wav"),
	"water": preload("res://audio/water.wav"), "wind": preload("res://audio/wind.wav"),
	"lightning": preload("res://audio/lightning.wav"), "earth": preload("res://audio/earth.wav"),
	"shatter": preload("res://audio/shatter.wav"),
	"hit": preload("res://audio/hit.wav"), "bones": preload("res://audio/bones.wav"),
	"step": preload("res://audio/step.wav"), "jump": preload("res://audio/jump.wav"), "land": preload("res://audio/land.wav"),
	"ui_open": preload("res://audio/ui_open.wav"), "ui_click": preload("res://audio/ui_click.wav"),
	"ui_error": preload("res://audio/ui_error.wav"), "ui_seal": preload("res://audio/ui_seal.wav"),
	"chime_lesson": preload("res://audio/chime_lesson.wav"), "chime_blend": preload("res://audio/chime_blend.wav"),
	"chime_full": preload("res://audio/chime_full.wav"),
	"ambient_forest": preload("res://audio/ambient_forest.wav"), "ambient_yard": preload("res://audio/ambient_yard.wav"),
	"ambient_ruins": preload("res://audio/ambient_ruins.wav"),
	"horn": preload("res://audio/horn.wav"), "bash": preload("res://audio/bash.wav"),
}
const MAX_AT_ONCE := 24   ## more than this many world sounds at the same moment and new ones are skipped

static var _playing := 0


## A sound at a place in the world. `vary` shifts the pitch a little at random each
## time (0.08 = up to 8% either way), so repeats do not sound like a machine.
static func at(world: Node, sound: String, where: Vector3, volume_db := 0.0, pitch := 1.0, vary := 0.08) -> void:
	if world == null or not world.is_inside_tree() or _playing >= MAX_AT_ONCE:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = FILES[sound]
	player.volume_db = volume_db
	player.pitch_scale = maxf(pitch * randf_range(1.0 - vary, 1.0 + vary), 0.1)
	player.unit_size = 9.0        # how far it carries before it starts to fade
	player.max_distance = 70.0
	player.position = world.to_local(where) if world is Node3D else where
	_playing += 1
	player.finished.connect(func():
		_playing -= 1
		player.queue_free())
	player.tree_exiting.connect(func():
		if player.playing:
			_playing -= 1)
	world.add_child(player)
	player.play()


## A sound with no place. It plays even while the world is paused (the board).
static func ui(node: Node, sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if node == null or not node.is_inside_tree():
		return
	var player := AudioStreamPlayer.new()
	player.stream = FILES[sound]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(player.queue_free)
	node.get_tree().root.add_child(player)
	player.play()


## A background sound that repeats for as long as `owner` exists.
static func loop(owner: Node, sound: String, volume_db := -12.0) -> void:
	var stream: AudioStreamWAV = FILES[sound].duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	owner.add_child(player)
	player.play()


## The sound of an element bursting. A blend is its two essences heard together.
static func burst(world: Node, element: String, where: Vector3, radius: float) -> void:
	var parts := Elements.parts_of(element)
	var louder := clampf((radius - 1.5) * 2.0, 0.0, 5.0)        # bigger bursts are louder
	var pitch := clampf(1.18 - radius * 0.07, 0.8, 1.15)        # and deeper
	if parts.is_empty():
		at(world, element, where, louder, pitch)
	else:
		for essence in parts:
			at(world, essence, where, louder - 3.5, pitch)
