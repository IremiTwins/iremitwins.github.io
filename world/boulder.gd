extends RigidBody3D
## A boulder thrown by wind and earth together. It rolls where it was sent
## and flattens creatures in its way, each one once. It crumbles after a while.

const HIT_SPEED := 3.0   ## it only hurts while rolling at least this fast (m/s)
const HIT_DAMAGE := 2

var radius := 0.7         ## set before adding to the scene
var life := 9.0

var _flattened: Array = []


func _ready() -> void:
	mass = 12.0
	contact_monitor = true
	max_contacts_reported = 6
	var shape := SphereShape3D.new()
	shape.radius = radius
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)

	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.5, 0.45, 0.4)
	stone.roughness = 0.95
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 9   # chunky, like the pillars
	ball.rings = 5
	ball.material = stone
	var mesh := MeshInstance3D.new()
	mesh.mesh = ball
	add_child(mesh)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0 or global_position.y < -20.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("creature") or body in _flattened or linear_velocity.length() < HIT_SPEED:
		return
	_flattened.append(body)
	var status := body.get_node_or_null("Status") as Status
	if status != null and not status.jolt(linear_velocity.length()):
		status.hurt(HIT_DAMAGE)
	body.apply_push(linear_velocity * 0.6 + Vector3.UP * 3.0)
