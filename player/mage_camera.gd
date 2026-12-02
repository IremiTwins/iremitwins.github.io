class_name MageCamera
extends RefCounted
## The camera behind the mage (split out of player/player.gd, loop run 145): it sits a little
## to the right of the mage, a shake jitters it about that spot (player/camera_shake.gd), the
## view widens a little while running, and its height eases after the mage's so jumps and
## landings do not jolt the view. Sideways it stays put, so the aim is exact.

const BASE_FOV := 70.0     ## the camera's field of view, in degrees
const RUN_FOV := 6.0       ## how much wider it opens while running (0 = not at all)
const FOV_EASE := 4.0      ## how quickly it opens and closes (higher = quicker)
const FOLLOW_EASE := 9.0   ## how quickly the camera's height follows the mage (jumps, landings, slopes); 0 = fixed to them
const FOLLOW_MOST := 0.8   ## the most it lags behind, in metres, so a long fall never leaves the mage off screen
const SIDE := 0.7          ## the camera's offset to the right of the mage, in metres
# Run 264: when a boss rises the camera turns part way toward it, once, so it is noticed. A
# look, not a lock: the mouse still turns the camera all the while. Scaled by the Screen shake
# setting (off: no nudge).
const NUDGE_TIME := 0.6    ## seconds the turn takes
const NUDGE_SHARE := 0.6   ## how much of the way toward it the camera turns
const NUDGE_MOST := 35.0   ## degrees it turns at most

var mage: CharacterBody3D
var _pivot_height := 1.3   ## the camera pivot's place above the mage's feet (from the scene)
var _camera_y := NAN       ## the height the camera pivot is easing towards the mage at, in the world
var nudge_turn := 0.0      ## degrees the current nudge turns in all (tests read it)
var nudge_age := 99.0      ## seconds since it started


func _init(player: CharacterBody3D) -> void:
	mage = player


## Takes the pivot's height from the scene, once the mage is ready.
func setup() -> void:
	_pivot_height = mage.camera_pivot.position.y


## Each frame: offset and shake, widening while running, and the height following.
func update(delta: float) -> void:
	var jitter: Vector2 = mage.shaker.step(delta)
	mage.camera.h_offset = SIDE + jitter.x
	mage.camera.v_offset = jitter.y
	# Running, the view widens a little, as if the camera were pulled back by the speed.
	var running: bool = Input.is_action_pressed("run") and Vector2(mage.velocity.x, mage.velocity.z).length() > mage.walk_speed * 1.1
	mage.camera.fov = lerpf(mage.camera.fov, BASE_FOV + (RUN_FOV if running else 0.0), 1.0 - exp(-FOV_EASE * delta))
	_follow(delta)
	_nudge(delta)


## Something worth seeing (a boss rising) at `point`: the camera turns part way toward it over
## NUDGE_TIME. Nothing if the Screen shake setting is off.
func nudge_toward(point: Vector3) -> void:
	var to := point - mage.global_position
	to.y = 0.0
	if to.length() < 0.5 or Settings.shake <= 0.0:
		return
	var facing: float = mage.camera_pivot.global_rotation.y
	var wanted := wrapf(atan2(-to.x, -to.z) - facing, -PI, PI)
	nudge_turn = clampf(rad_to_deg(wanted) * NUDGE_SHARE, -NUDGE_MOST, NUDGE_MOST) * minf(Settings.shake, 1.0)
	nudge_age = 0.0


## The nudge's share of this frame, eased in and out, added to wherever the mouse has the camera.
func _nudge(delta: float) -> void:
	if nudge_age >= NUDGE_TIME:
		return
	var before := smoothstep(0.0, 1.0, nudge_age / NUDGE_TIME)
	nudge_age = minf(nudge_age + delta, NUDGE_TIME)
	var after := smoothstep(0.0, 1.0, nudge_age / NUDGE_TIME)
	mage.camera_pivot.rotation.y += deg_to_rad(nudge_turn * (after - before))


## The camera's height eases after the mage's instead of being fixed to it.
func _follow(delta: float) -> void:
	var wanted: float = mage.global_position.y + _pivot_height
	if FOLLOW_EASE <= 0.0 or is_nan(_camera_y):
		_camera_y = wanted
	else:
		_camera_y = lerpf(_camera_y, wanted, 1.0 - exp(-FOLLOW_EASE * delta))
		_camera_y = clampf(_camera_y, wanted - FOLLOW_MOST, wanted + FOLLOW_MOST)
	mage.camera_pivot.position.y = _camera_y - mage.global_position.y
