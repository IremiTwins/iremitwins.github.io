class_name MageDodge
extends RefCounted
## The dodge: tap Shift (holding it is running). A quick hop the way the mage is moving,
## or backwards when standing still. Nothing can hurt the mage until it ends. The mage
## (player/player.gd) asks it each frame which way and how fast the dodge carries them.

const TAP := 0.2         ## Shift let go within this many seconds is a dodge, not a run
const SPEED := 9.0       ## metres per second at the start of a dodge
const SECONDS := 0.32    ## how long a dodge carries the mage (nothing can hurt the mage meanwhile)
const REST := 0.9        ## seconds before the next dodge

var left := 0.0          ## seconds of the dodge in progress left
var way := Vector3.ZERO  ## which way it carries the mage
var backwards := false   ## a hop backwards (the mage keeps facing forwards)
var _rest := 0.0
var _shift_held := -1.0  ## seconds Shift has been down (-1 = it is up)
var _mage: Node


func _init(mage: Node) -> void:
	_mage = mage


## Each frame: counts down, and starts a dodge when Shift was tapped.
func update(delta: float, direction: Vector3) -> void:
	left = maxf(left - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	if Input.is_action_pressed("run"):
		_shift_held = maxf(_shift_held, 0.0) + delta
		return
	var tapped := _shift_held >= 0.0 and _shift_held <= TAP
	_shift_held = -1.0
	if tapped:
		start(direction)


## Starts a dodge along `direction` (backwards if it is zero). False if the mage cannot dodge now.
func start(direction: Vector3) -> bool:
	if not _mage.may_dodge() or _rest > 0.0:
		return false
	if direction.length() < 0.1 and _mage.knight != null:   # the Knight's dash goes forwards (player/knight.gd)
		direction = _mage.facing()
	backwards = direction.length() < 0.1
	way = _mage.visual.global_basis.z if backwards else direction.normalized()
	way.y = 0.0
	way = way.normalized()
	left = SECONDS
	_rest = REST
	_mage.dodged(backwards)
	return true


## The speed it carries the mage at now, slowing from SPEED to `run_speed` by the end.
func speed(run_speed: float) -> float:
	return lerpf(run_speed, SPEED * (Knight.DASH_BOOST if _mage.knight != null else 1.0), left / SECONDS)


## Which way the mage faces mid-dodge (forwards even when hopping back).
func facing() -> Vector3:
	return -way if backwards else way
