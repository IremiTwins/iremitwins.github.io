class_name HeadTurn
extends SkeletonModifier3D
## On the title screen the hero turns its head a little toward the mouse (run 256), easing, so
## the menu feels alive. A modifier on the hero's skeleton, so it turns the head after the idle
## animation has posed it. Title.stage adds it; picking a mode builds the level again without it.

const TURN := 20.0          ## degrees the head turns left or right at most
const TILT := 8.0           ## degrees it tips up or down at most
const EASE := 4.0           ## how quickly it follows the mouse (higher: quicker)
const BONE := "head"

var yaw := 0.0              ## degrees, now (tests read them)
var pitch := 0.0
var target := Vector2.ZERO  ## the degrees it is turning toward (yaw, pitch)
var facing := Vector3.FORWARD   ## the way the hero faces, in the world
var follow_mouse := true    ## false: keeps `target` as set (tests aim it with aim_at)


## Puts a head turn on `hero`'s skeleton. Returns it, or null if the model has no head bone.
static func attach(hero: Node3D, faces: Vector3) -> HeadTurn:
	var skeleton := hero.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null or skeleton.find_bone(BONE) < 0:
		return null
	var turn := HeadTurn.new()
	turn.name = "HeadTurn"
	turn.facing = faces.normalized()
	turn.process_mode = Node.PROCESS_MODE_ALWAYS   # the world is paused behind the menu
	skeleton.process_mode = Node.PROCESS_MODE_ALWAYS
	skeleton.add_child(turn)
	return turn


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var skeleton := get_skeleton()
	if camera == null or skeleton == null:
		return
	if follow_mouse:
		aim_at(camera, get_viewport().get_mouse_position())
	var follow := 1.0 - exp(-EASE * delta)
	yaw = lerpf(yaw, target.x, follow)
	pitch = lerpf(pitch, target.y, follow)


## Where the mouse at `mouse` (in the window) points, as the head's turn: the point under it
## as far from the camera as the head is, seen from the head.
func aim_at(camera: Camera3D, mouse: Vector2) -> void:
	var skeleton := get_skeleton()
	var head: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(BONE)).origin
	var point := camera.project_position(mouse, camera.global_position.distance_to(head))
	var to := (point - head).normalized()
	var flat := Vector3(to.x, 0.0, to.z).normalized()
	var ahead := Vector3(facing.x, 0.0, facing.z).normalized()
	var side := rad_to_deg(ahead.signed_angle_to(flat, Vector3.UP))
	var up := rad_to_deg(asin(clampf(to.y, -1.0, 1.0)))
	target = Vector2(clampf(side, -TURN, TURN), clampf(up, -TILT, TILT))


func _process_modification() -> void:
	var skeleton := get_skeleton()
	var bone := skeleton.find_bone(BONE)
	# The turn about the world's up, and the tip about the hero's own side, both taken into
	# the head's parent's space so the pose turns the head the way it looks on screen.
	var parent := skeleton.get_bone_parent(bone)
	var to_parent: Basis = (skeleton.global_basis * (skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis())).orthonormalized().inverse()
	var up: Vector3 = (to_parent * Vector3.UP).normalized()
	var across: Vector3 = (to_parent * facing.cross(Vector3.UP)).normalized()
	var turn := Quaternion(up, deg_to_rad(yaw)) * Quaternion(across, deg_to_rad(-pitch))
	skeleton.set_bone_pose_rotation(bone, turn * skeleton.get_bone_pose_rotation(bone))
