extends Area3D
## A bolt: flies in a straight line to a target point and reports where it
## landed. It lands early if it touches something on the way.
##
## The bolt does nothing by itself. Whatever the spell says should happen
## "on landing" is run by the spell caster when it hears the `landed` signal.

signal landed(position: Vector3)
signal passed(position: Vector3)   ## sent along the way, if trail_gap is set

@export var speed := 16.0      ## metres per second
@export var lifetime := 4.0    ## seconds before it gives up and lands where it is

var target := Vector3.ZERO     ## where it is flying to
var shooter: Node              ## the caster, so the bolt can't hit them
var tint := Color(1.0, 0.55, 0.2)   ## the bolt's colour: that of the essence it carries

## How it reads in daylight: the head, glow, tail and trail are drawn as colour, not added
## light (added light washes out to white over the bright ground). DAYLIGHT_GLOW is how solid
## the glow round the head is, TAIL_ALPHA the streak behind it, LIGHT_ENERGY the light it casts.
const DAYLIGHT_GLOW := 0.45
const TAIL_ALPHA := 0.55
const LIGHT_ENERGY := 2.0

var grace := 0.0               ## for this long after it starts, whatever it is touching is passed through
                               ## for good (so a bolt that starts inside a creature can leave it)

var trail_gap := 0.0           ## if above 0, `passed` is sent every this many metres of flight
var trail_start := 0.0         ## ...but not before it has flown this far (so the first drop is clear of the mage)
var _flown := 0.0
var _drops := 0

var _since_trail := 0.0
var _hit := false
var _passed: Array = []        ## what it was touching when it started


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_recolor(tint)
	_add_tail()


## A tapering streak of light behind the bolt, pointing back the way it came,
## and a glow that throbs. Together with the trail they make it read as fast.
func _add_tail() -> void:
	var streak := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.2
	cone.height = 1.6
	cone.radial_segments = 8
	cone.rings = 1
	cone.cap_bottom = false
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(tint, TAIL_ALPHA)
	cone.material = material
	streak.mesh = cone
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)
	var heading := target - position
	if heading.length() > 0.05:
		# The cone's point (its +Y end) goes backward.
		var back := -heading.normalized()
		var side := back.cross(Vector3.UP if absf(back.y) < 0.95 else Vector3.RIGHT).normalized()
		streak.basis = Basis(side, back, side.cross(back))
		streak.position = back * 0.8
	var throb := create_tween().set_loops()
	throb.tween_property($Glow, "scale", Vector3.ONE * 1.45, 0.08)
	throb.tween_property($Glow, "scale", Vector3.ONE, 0.08)


func _on_body_entered(body: Node) -> void:
	if grace > 0.0:
		_passed.append(body)
	elif body != shooter and not body in _passed:
		_hit = true


func _physics_process(delta: float) -> void:
	lifetime -= delta
	grace -= delta
	var to_target := target - global_position
	var step := speed * delta
	if _hit or lifetime <= 0.0:
		_land()
	elif to_target.length() <= step:
		global_position = target
		_land()
	else:
		global_position += to_target.normalized() * step
		_flown += step
		if trail_gap > 0.0:
			_since_trail += step
			# The first drop once it is a gap out and clear of the mage, then one every gap.
			var due := _flown >= maxf(trail_start, trail_gap) if _drops == 0 else _since_trail >= trail_gap
			if due and to_target.length() > trail_gap * 0.6:   # not right on top of the landing
				_since_trail = 0.0
				_drops += 1
				passed.emit(global_position)


func _land() -> void:
	landed.emit(global_position)
	queue_free()


func _recolor(color: Color) -> void:
	for mesh_node in [$Core, $Glow]:
		var material: StandardMaterial3D = mesh_node.mesh.surface_get_material(0).duplicate()
		material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		material.albedo_color = color.lightened(0.35) if mesh_node == $Core else Color(color, DAYLIGHT_GLOW)
		mesh_node.material_override = material
	$Light.light_color = color
	$Light.light_energy = LIGHT_ENERGY
	# The trail: puffs in the bolt's colour, fading out, drawn as colour too.
	var trail_material: StandardMaterial3D = $Trail.mesh.surface_get_material(0).duplicate()
	trail_material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var puff: SphereMesh = $Trail.mesh.duplicate()
	puff.material = trail_material
	$Trail.mesh = puff
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	fade.colors = PackedColorArray([Color(color.lightened(0.4), 0.85), Color(color, 0.55), Color(color.darkened(0.3), 0.0)])
	$Trail.color_ramp = fade
	$Trail.color = Color.WHITE
