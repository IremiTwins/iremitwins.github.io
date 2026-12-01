class_name SkeletonHover
extends RefCounted
## Skeletons that float (a kind with "hover" in its KINDS row, creatures/skeleton.gd): they
## hold HEIGHT above the ground, bobbing a little, until they fall, then drop like any other.
## A glow of theirs on the ground (KindFx's "pool") is kept on the ground below them.
## The one rule (world/elements.gd asks out_of_reach()): a spell that goes off below one, on
## the ground, cannot reach it; a bolt flying into it, or a burst up beside it, can.

const HEIGHT := 2.4       ## metres it floats above the ground
const BOB := 0.18         ## how far it bobs up and down, in metres
const BOB_SPEED := 2.2    ## how fast (radians a second)
const EASE := 3.0         ## how quickly it moves to its height (higher = stiffer)
const BELOW := 0.6        ## a spell going off this far below its feet, or lower, misses it
const GROUND := 16        ## the layer of the ground (and rocks and trunks) it floats over


## Each physics frame while it is up: rise or sink towards HEIGHT over the ground, bobbing.
static func lift(body: CharacterBody3D, delta: float) -> void:
	var from := body.global_position + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, GROUND)
	var hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var pool = body.get("visual").get_node_or_null("KindPool") if body.get("visual") != null else null
	if pool != null:   # its glow stays on the ground below it (run 222: a wraith's, creatures/kind_fx.gd)
		pool.global_position.y = hit["position"].y + KindFx.POOL_LIFT
	var bob := sin(Time.get_ticks_msec() / 1000.0 * BOB_SPEED + body.get_instance_id() % 7) * BOB
	var wanted: float = hit["position"].y + HEIGHT + bob
	body.velocity.y = (wanted - body.global_position.y) * EASE


## Whether a spell going off at `center` misses `body` because it floats above it.
static func out_of_reach(body: Node, center: Vector3) -> bool:
	var traits = body.get("_traits")
	if not traits is Dictionary or not traits.has("hover") or body.get("_down"):
		return false
	return center.y < body.global_position.y - BELOW
