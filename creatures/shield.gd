class_name SkeletonShield
extends RefCounted
## The shield skeleton's shield (a kind with "guard" in its KINDS row, creatures/skeleton.gd):
## the prop held in front of it, and the one rule: a spell that lands in front of it, within
## GUARD_ARC of the way it faces, is blocked (no harm and no burning, chilling or soaking;
## world/elements.gd asks blocks()). A shove still moves it, and knocks its guard down while
## it staggers. A spell landing on it (from above), beside or behind it gets through, and
## lightning, striking from the sky, is never blocked.

const MODEL := preload("res://characters/skeleton/Skeleton_Shield_Large_A.gltf")
const GUARD_ARC := 70.0     ## degrees either side of straight ahead that the shield covers
const ON_TOP := 0.9         ## a spell landing this close (metres, along the ground) comes from above: not blocked
const SIZE := 0.85          ## the shield's size, times the model's own
const HELD_AT := Vector3(-0.28, 0.72, -0.42)   ## where it is held: left of the body, in front, at the chest
const HELD_TURN := Vector3(-8.0, -15.0, 0.0)    ## tilted back a little and turned a little across the body


## Puts the shield in front of the body, out on its left side, facing the way it faces
## (`visual` is the skeleton's Visual node, which turns to face the mage; -Z is its front).
static func attach(visual: Node3D) -> void:
	var shield: Node3D = MODEL.instantiate()
	shield.name = "Shield"
	shield.scale = Vector3.ONE * SIZE
	shield.position = HELD_AT
	shield.rotation_degrees = HELD_TURN
	visual.add_child(shield)


## Whether `body`'s shield stops a spell landing at `center`.
static func blocks(body: Node, center: Vector3) -> bool:
	var traits = body.get("_traits")
	if not traits is Dictionary or not traits.has("guard"):
		return false
	if body._stagger > 0.0:   # shoved or knocked about: its guard is down
		return false
	var status := body.get_node_or_null("Status") as Status
	if status != null and (status.frozen > 0.0 or status.stunned > 0.0):
		return false
	var offset: Vector3 = center - body.global_position
	offset.y = 0.0
	if offset.length() < ON_TOP:
		return false
	var facing: Vector3 = -body.visual.global_basis.z
	facing.y = 0.0
	if facing.length() < 0.01:
		return false
	return rad_to_deg(facing.normalized().angle_to(offset.normalized())) <= GUARD_ARC


## The spell rings off the shield: a spark where it struck and "blocked" over the skeleton.
static func show_block(body: Node, center: Vector3) -> void:
	var toward: Vector3 = center - body.global_position
	toward.y = 0.0
	var at: Vector3 = body.global_position + toward.normalized() * 0.6 + Vector3.UP * 1.0
	var spark := Elements.BURST.instantiate()   # a plain puff: a flash and sparks, no element
	spark.radius = 0.7
	spark.tint = Color(1.0, 0.95, 0.8)
	Elements.place(body.get_parent(), spark, at)
	Sound.at(body.get_parent(), "hit", at, -4.0, 1.6)   # a clang, pitched up
	if body.has_method("_show_damage"):
		body._show_damage(0)
