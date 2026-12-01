class_name SkeletonBurrow
extends RefCounted
## The burrower (run 247; a kind with "burrows" in its KINDS row, creatures/skeleton_kinds.gd):
## when it is far from the mage it sinks into the ground in a spray of earth, a ring closes in on
## the ground beside the mage to warn where it will come up, then it climbs out there. While it
## is under the ground nothing can hurt it, and it does nothing else. Then it rests a while.

const FROM := 7.0          ## metres from the mage at which it burrows (further than this)
const SINK_TIME := 0.5     ## seconds it takes to sink
const UNDER_TIME := 1.3    ## seconds under the ground, the ring closing in (time to step away)
const BESIDE := 1.9        ## metres from the mage it comes up
const REST := 6.0          ## seconds after coming up before it burrows again
const RING_COLOR := Color(1.0, 0.55, 0.15)   ## the warning ring (bright, to read on the sand and grass)

const FUSE := preload("res://spells/fuse.gd")

var phase := ""            ## "" walking | "sinking" | "under"
var _left := 0.0           ## seconds left of the phase
var _rest := 2.0           ## seconds until it may burrow
var _spot := Vector3.ZERO  ## where it comes up


## Each physics frame. Returns true while it is burrowing (the skeleton does nothing else then).
func update(sk: CharacterBody3D, delta: float, able: bool) -> bool:
	_rest = maxf(_rest - delta, 0.0)
	var mage := sk.get_tree().get_first_node_in_group("player") as Node3D
	if phase == "":
		if not able or mage == null or _rest > 0.0 or mage.get("dead"):
			return false
		var flat := mage.global_position - sk.global_position
		flat.y = 0.0
		if flat.length() < FROM:
			return false
		_sink(sk)
		return true
	sk.velocity = Vector3.ZERO
	_left -= delta
	if _left > 0.0:
		return true
	if phase == "sinking":
		_under(sk, mage)
	else:
		_come_up(sk)
	return phase != ""


func _sink(sk: CharacterBody3D) -> void:
	phase = "sinking"
	_left = SINK_TIME
	sk.anim.play_backwards("Spawn_Ground")
	SpawnDirt.show(sk.get_parent(), sk.global_position, sk.scale.x)
	sk.remove_from_group("creature")   # nothing can hurt it from here until it comes up
	sk.collision_layer = 0


func _under(sk: CharacterBody3D, mage: Node3D) -> void:
	phase = "under"
	_left = UNDER_TIME
	sk.visual.visible = false
	var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var spot: Vector3 = (mage.global_position if mage != null else sk.global_position) + side * BESIDE
	var ground = Elements.ground_below(sk, spot + Vector3.UP * 3.0)
	_spot = ground if ground != null else spot
	var ring := FUSE.new()
	ring.radius = 1.0
	ring.time = UNDER_TIME
	ring.color = RING_COLOR
	Elements.place(sk.get_parent(), ring, _spot)


func _come_up(sk: CharacterBody3D) -> void:
	phase = ""
	_rest = REST
	sk.global_position = _spot + Vector3.UP * 0.1
	sk.visual.visible = true
	sk.collision_layer = 1
	sk.add_to_group("creature")
	sk.anim.play("Spawn_Ground")
	sk._stagger = 0.9   # it climbs out before it can swing
	SpawnDirt.show(sk.get_parent(), _spot, sk.scale.x)
