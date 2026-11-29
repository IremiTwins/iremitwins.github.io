extends Node3D
## A jagged streak of lightning between two points. Shown for an instant.

const LIFE := 0.22

var from := Vector3.ZERO   ## set both before adding to the scene
var to := Vector3.ZERO
var width := 0.07          ## how thick the streak is, in metres
var color := Color(1.0, 0.97, 0.7)   ## the streak's colour (lightning's pale yellow; plasma's pink)
var jitter := 0.18         ## how far it strays from a straight line, as a share of its length


func _ready() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color
	var segments := clampi(int(from.distance_to(to) / 1.2), 6, 14)   # a long bolt gets more kinks
	var points: Array = [from]
	for i in range(1, segments):
		var stray := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * from.distance_to(to) * jitter
		points.append(from.lerp(to, float(i) / segments) + stray)
	points.append(to)
	for i in segments:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		if a.distance_to(b) < 0.01:
			continue
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(width, width, a.distance_to(b))
		box.material = glow
		piece.mesh = box
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		piece.global_position = (a + b) / 2.0
		# Point the box's long side from a to b.
		var up := Vector3.UP if absf((b - a).normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		piece.look_at(b, up)
	await get_tree().create_timer(LIFE, false).timeout
	queue_free()
