extends RigidBody3D
## A loose crate. If it is thrown off the edge of the world it comes back to where it started.

var _start: Transform3D


func _ready() -> void:
	_start = global_transform


func _physics_process(_delta: float) -> void:
	if global_position.y < -20.0:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_transform = _start
