extends Node3D
## A hex: the slow bolt a hexer skeleton throws at the mage. It flies straight,
## so stepping aside dodges it, and anything solid (a pillar, a rock, the
## ground) stops it.

const COLOR := Color(0.75, 0.35, 1.0)

var velocity := Vector3.ZERO   ## set before adding to the scene
var damage := 1
var kind := ""                 ## the kind of skeleton that threw it (the end screen names it, run 248)
var life := 3.5                ## seconds before it fades by itself


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.4
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = ball
	add_child(mesh)
	# A short tail of fading motes, so its path is easy to read.
	var tail := CPUParticles3D.new()
	tail.amount = 14
	tail.lifetime = 0.4
	tail.local_coords = false
	tail.gravity = Vector3.ZERO
	tail.spread = 180.0
	tail.initial_velocity_max = 0.4
	var mote := SphereMesh.new()
	mote.radius = 0.08
	mote.height = 0.16
	mote.radial_segments = 4
	mote.rings = 2
	var faint: StandardMaterial3D = material.duplicate()
	faint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	faint.albedo_color = Color(COLOR.r, COLOR.g, COLOR.b, 0.6)
	mote.material = faint
	tail.mesh = mote
	add_child(tail)


func _physics_process(delta: float) -> void:
	life -= delta
	var next := global_position + velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, next, 16))
	if life <= 0.0 or not hit.is_empty():
		queue_free()
		return
	global_position = next
	var mage := get_tree().get_first_node_in_group("player") as Node3D
	if mage != null and (mage.global_position + Vector3.UP * 0.9).distance_to(global_position) < 0.75:
		mage.hurt(damage, self)
		queue_free()
