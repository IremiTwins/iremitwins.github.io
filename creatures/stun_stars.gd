class_name StunStars
extends Node3D
## A stunned creature shows a few small yellow sparks circling over its head while the stun
## lasts (run 233), so a stun reads at a glance. Unlit, no light; hidden when not stunned.
## Added to a skeleton when it is set up (creatures/skeleton.gd); it watches the Status.

const COUNT := 4              ## sparks in the ring
const RADIUS := 0.36          ## metres from the middle of the ring (a skeleton of size 1)
const HEIGHT := 1.45          ## metres above its feet (a skeleton of size 1)
const SPIN := 4.5             ## radians a second the ring turns
const SIZE := 0.11            ## metres across a spark
const COLOR := Color(1.0, 0.92, 0.35)
const BOB := 0.04             ## metres each spark rises and falls as it goes round

var status: Status
var _sparks: Array = []
static var _mesh: SphereMesh


func _ready() -> void:
	position.y = HEIGHT
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = SIZE / 2.0
		_mesh.height = SIZE
		_mesh.radial_segments = 6
		_mesh.rings = 3
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = COLOR
		_mesh.material = material
	for i in COUNT:
		var spark := MeshInstance3D.new()
		spark.mesh = _mesh
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spark)
		_sparks.append(spark)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = status != null and status.stunned > 0.0 and not get_parent().get("_down")
	visible = on
	if not on:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in _sparks.size():
		var a := t * SPIN + TAU * i / COUNT
		_sparks[i].position = Vector3(cos(a) * RADIUS, sin(a * 2.0) * BOB, sin(a) * RADIUS)
