extends AnimatableBody3D
## A stone pillar raised by earth. It pushes up out of the ground, lifting
## whatever stands on that spot, stays for a while as a wall or a platform,
## then sinks back.

const RISE_TIME := 0.3

var radius := 0.8     ## set before adding to the scene
var height := 2.4
var life := 14.0
var icy := false     ## a glacier: bigger, pale blue


func _ready() -> void:
	if icy:
		height = 3.2
	collision_layer = 1 | 16   # 16 = things the camera must not pass through
	sync_to_physics = false  # it is moved by tweens that run on physics frames, the way a lift is
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = -height / 2.0   # the node's own position is the pillar's top
	add_child(collider)

	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.66, 0.88, 1.0) if icy else Color(0.55, 0.5, 0.44)
	stone.roughness = 0.25 if icy else 0.95
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius * 0.92
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 7   # chunky, like hewn rock
	cylinder.material = stone
	var mesh := MeshInstance3D.new()
	mesh.mesh = cylinder
	mesh.position.y = -height / 2.0
	add_child(mesh)


## Call right after adding it to the scene: the pillar's top starts level with
## `ground` and rises to its full height.
func rise_from(ground: Vector3) -> void:
	global_position = ground
	var top := ground + Vector3.UP * height
	var rise := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	rise.tween_property(self, "global_position", top, RISE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		set_physics_process(false)
		var sink := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		sink.tween_property(self, "global_position", global_position + Vector3.DOWN * (height + 0.1), 1.2)
		sink.tween_callback(queue_free)
