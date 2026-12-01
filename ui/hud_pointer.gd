class_name HudPointer
extends RefCounted
## A seal fragment off screen (run 244): a small arrow at the edge of the screen, in the
## fragment's colour, points the way to it, so one that fell behind the hero is not missed.
## Wave runs only (only they drop fragments). The HUD calls draw() with the fight's HUD.

const MARGIN := 34.0          ## pixels in from the screen's edge the arrow sits
const SIZE := 19.0            ## the arrow's length, in pixels
const RANGE := 40.0           ## metres: fragments further than this are not pointed at
const PULSE := 2.5            ## how fast it pulses (times a second, roughly)


## Where on `hud` (and which way) to point at `target` seen through `camera`, or [] when it
## is on screen (or too far). Returns [position, direction].
static func aim(hud: Control, camera: Camera3D, target: Vector3) -> Array:
	if camera == null or camera.global_position.distance_to(target) > RANGE:
		return []
	var area: Vector2 = hud.size
	var behind := camera.is_position_behind(target)
	var seen: Vector2 = camera.unproject_position(target) / hud.scale.x
	if not behind and Rect2(Vector2.ZERO, area).grow(-MARGIN).has_point(seen):
		return []
	var middle := area / 2.0
	var way := (seen - middle) * (-1.0 if behind else 1.0)
	if way.length() < 0.01:
		way = Vector2.DOWN
	way = way.normalized()
	# Out from the middle along `way` to the box MARGIN in from the edges.
	var half := middle - Vector2.ONE * MARGIN
	var t := minf(half.x / maxf(absf(way.x), 0.0001), half.y / maxf(absf(way.y), 0.0001))
	return [middle + way * t, way]


## Draws an arrow for every fragment off screen.
static func draw(hud: Control) -> void:
	var camera := hud.get_viewport().get_camera_3d()
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * TAU * PULSE / 2.0)
	for piece in hud.get_tree().get_nodes_in_group("fragment"):
		if piece.is_queued_for_deletion():
			continue
		var at := aim(hud, camera, piece.global_position + Vector3.UP * 0.7)
		if at.is_empty():
			continue
		var tip: Vector2 = at[0] + at[1] * SIZE * 0.6
		var back: Vector2 = at[0] - at[1] * SIZE * 0.6
		var side: Vector2 = at[1].orthogonal() * SIZE * 0.55
		var color: Color = Seal.COLORS.get(piece.essence, Look.GOLD)
		hud.draw_circle(at[0], SIZE * 1.05, Color(0, 0, 0, 0.5))
		hud.draw_arc(at[0], SIZE * 1.05, 0.0, TAU, 24, Color(color, 0.8 * pulse), 2.0, true)
		hud.draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(color.lightened(0.2), pulse))
