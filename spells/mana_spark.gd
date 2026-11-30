extends Node3D
## A small blue spark that flies from a fallen creature to the mage: the mana a Siphon
## seal gave back (sigil/spell_caster.gd). It curves up a little on the way, follows the
## mage if they move, and is gone when it arrives.

const TIME := 0.55        ## seconds from the creature to the mage
const RISE := 1.2         ## how far it curves up on the way, in metres
const SIZE := 0.3         ## metres across
const COLOR := Color(0.42, 0.65, 0.95)   ## the mana bar's blue (ui/hud.gd MANA)

var to: Node3D            ## the mage
var _from := Vector3.ZERO
var _age := 0.0


func _ready() -> void:
	_from = global_position
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = SIZE * 0.5
	sphere.height = SIZE
	sphere.radial_segments = 8
	sphere.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR.lightened(0.45)
	sphere.material = material
	ball.mesh = sphere
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)


func _process(delta: float) -> void:
	_age += delta
	if to == null or not is_instance_valid(to) or _age >= TIME:
		queue_free()
		return
	var t := _age / TIME
	var end := to.global_position + Vector3.UP * 1.0
	global_position = _from.lerp(end, t * t) + Vector3.UP * RISE * 4.0 * t * (1.0 - t)
	scale = Vector3.ONE * (1.0 - 0.4 * t)
