class_name SpellAim
extends RefCounted
## Where a spell goes, split out of sigil/spell_caster.gd (loop run 190): the point under the
## crosshair, a point swung round the mage (Echo's turn), and the creature nearest a point
## (Seek, Curse, Bounce). Static: each takes the mage (`caster`) and the numbers it needs.


## The point in the world the mage is looking at: whatever is under the crosshair, up to
## `reach` metres. The point floats a little off the surface, so a bolt reaches it instead of
## grazing the ground just short of it.
static func gaze(caster: Node3D, reach: float) -> Vector3:
	var camera := caster.get_viewport().get_camera_3d()
	var screen_center := caster.get_viewport().get_visible_rect().size / 2.0
	var origin := camera.project_ray_origin(screen_center)
	var direction := camera.project_ray_normal(screen_center)
	# Start the ray near the mage, not at the camera, so things between the
	# camera and the mage's back don't count.
	var start := origin + direction * origin.distance_to(caster.global_position) * 0.8
	var end := origin + direction * reach
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [caster.get_rid()]
	var hit := caster.get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] + hit["normal"] * 0.3 if not hit.is_empty() else end


## Swings `point` round the mage by `degrees` (+ = to the mage's right), keeping its height.
static func turned(caster: Node3D, point: Vector3, degrees: float) -> Vector3:
	if degrees == 0.0:
		return point
	var offset := point - caster.global_position
	var flat := Vector3(offset.x, 0.0, offset.z).rotated(Vector3.UP, -deg_to_rad(degrees))
	return caster.global_position + flat + Vector3(0.0, offset.y, 0.0)


## The creature nearest to `point` within `reach` (not the mage, and not one in `skip`), or null.
static func creature_near(caster: Node3D, point: Vector3, reach: float, skip: Array = []) -> Node3D:
	var best: Node3D = null
	var best_distance := reach
	for creature in caster.get_tree().get_nodes_in_group("creature"):
		var distance: float = creature.global_position.distance_to(point)
		if creature != caster and not creature in skip and distance < best_distance:
			best_distance = distance
			best = creature
	return best


## Where the creature nearest to `point` within `reach` is (a little up its body), or `point`
## itself if none is in range.
static func nearest_point(caster: Node3D, point: Vector3, reach: float) -> Vector3:
	var creature := creature_near(caster, point, reach)
	return creature.global_position + Vector3.UP * 0.3 if creature != null else point
