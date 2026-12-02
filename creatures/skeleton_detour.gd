class_name SkeletonDetour
extends RefCounted
## Walking into something (a trunk, a rock) for a moment, a skeleton angles off to one side for a
## while to get round it, then heads straight again (run 118; out of creatures/skeleton.gd in run
## 265). Skeletons walk straight at the mage, so without this one could stand against a tree for
## good and a wave could not end. Each skeleton has its own.

const BLOCKED_TIME := 0.4    ## seconds walking into something before it goes round
const DETOUR_TIME := 1.1     ## seconds it angles off for
const DETOUR_ANGLE := deg_to_rad(80.0)   ## how far off straight it angles, to get round

var blocked := 0.0           ## seconds it has been walking into something
var left := 0.0              ## seconds left of going round it
var side := 1.0 if randf() < 0.5 else -1.0   ## which way it goes round next


## The way `body` (a skeleton) should walk this frame, given the way it wants to (`wanted`).
func steer(body: CharacterBody3D, wanted: Vector3, delta: float) -> Vector3:
	if wanted.length() < 0.1:
		blocked = 0.0
		return wanted
	if left > 0.0:
		left -= delta
		return wanted.rotated(Vector3.UP, DETOUR_ANGLE * side)
	var going := Vector2(body.velocity.x, body.velocity.z).length()
	blocked = blocked + delta if body.is_on_wall() and going < wanted.length() * 0.35 else 0.0
	if blocked > BLOCKED_TIME:
		blocked = 0.0
		left = DETOUR_TIME
		side = -side   # the other way each time, so it does not keep trying the same side
	return wanted
