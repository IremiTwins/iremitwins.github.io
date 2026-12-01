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
var element := ""              ## the element it carries ("" if none): lightning's bolts crackle (spells/bolt_sparks.gd)
var arc_height := 0.0          ## above 0: it flies in an arc this high over the middle of its path (Comet), over whatever is in the way

## How it reads in daylight: the head, glow, tail and trail are drawn as colour, not added
## light (added light washes out to white over the bright ground). DAYLIGHT_GLOW is how solid
## the glow round the head is, TAIL_ALPHA the streak behind it, LIGHT_ENERGY the light it casts.
const DAYLIGHT_GLOW := 0.45
const TAIL_ALPHA := 0.55
const LIGHT_ENERGY := 2.0
## The head and tail's shape, judged from the side (loop/bolt_shot.gd ... side): CORE_HOT is how
## near white the core is (0 = the essence's colour, 1 = white), so the head has a hot centre
## inside its glow; TAIL_LENGTH and TAIL_WIDTH are the streak behind it, in metres.
const CORE_HOT := 0.7
const TAIL_LENGTH := 2.4
const TAIL_WIDTH := 0.26

var grace := 0.0               ## for this long after it starts, whatever it is touching is passed through
                               ## for good (so a bolt that starts inside a creature can leave it)

var trail_gap := 0.0           ## if above 0, `passed` is sent every this many metres of flight
var trail_start := 0.0         ## ...but not before it has flown this far (so the first drop is clear of the mage)
var _flown := 0.0
var _drops := 0

var _since_trail := 0.0
var _hit := false
var _passed: Array = []        ## what it was touching when it started
var _start := Vector3.ZERO     ## where an arcing bolt set off
var _along := 0.0              ## how far along its arc it is, from 0 to 1
var _streak: MeshInstance3D

## An arcing bolt goes this share of its usual speed (it has further to go, and should be
## seen coming down), and only touches things once it is this far along, coming down.
const ARC_SPEED := 0.7
const ARC_TOUCH_FROM := 0.75


func _ready() -> void:
	_start = global_position
	body_entered.connect(_on_body_entered)
	_recolor(tint)
	_add_tail()
	BoltSparks.attach(self, element, tint)


## A tapering streak of light behind the bolt, pointing back the way it came,
## and a glow that throbs. Together with the trail they make it read as fast.
func _add_tail() -> void:
	var streak := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = TAIL_WIDTH
	cone.height = TAIL_LENGTH
	cone.radial_segments = 8
	cone.rings = 1
	cone.cap_bottom = false
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(tint, TAIL_ALPHA)
	# Solid at the head, fading to nothing at its end, so it reads as a streak, not a wedge.
	# (The cone's UV runs from its point, 0, to its base at the head, 1.)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 1.0))
	var ramp := GradientTexture2D.new()
	ramp.gradient = fade
	ramp.fill_from = Vector2(0.0, 0.0)
	ramp.fill_to = Vector2(0.0, 1.0)
	ramp.width = 4
	ramp.height = 32
	material.albedo_texture = ramp
	cone.material = material
	streak.mesh = cone
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streak)
	_streak = streak
	_point_tail(target - position if arc_height <= 0.0 else (target - position) + Vector3.UP * arc_height * 4.0)
	var throb := create_tween().set_loops()
	throb.tween_property($Glow, "scale", Vector3.ONE * 1.45, 0.08)
	throb.tween_property($Glow, "scale", Vector3.ONE, 0.08)


## Points the tail back the way the bolt is heading.
func _point_tail(heading: Vector3) -> void:
	if heading.length() > 0.05:
		# The cone's point (its +Y end) goes backward.
		var back := -heading.normalized()
		var side := back.cross(Vector3.UP if absf(back.y) < 0.95 else Vector3.RIGHT).normalized()
		_streak.basis = Basis(side, back, side.cross(back))
		_streak.position = back * TAIL_LENGTH * 0.5


func _on_body_entered(body: Node) -> void:
	if arc_height > 0.0 and _along < ARC_TOUCH_FROM:
		_passed.append(body)   # high over it: it never touches what it flew over
	elif grace > 0.0:
		_passed.append(body)
	elif body != shooter and not body in _passed:
		_hit = true


func _physics_process(delta: float) -> void:
	lifetime -= delta
	grace -= delta
	if arc_height > 0.0:
		_arc(delta)
		return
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


## One step along an arc: up over the middle of the path and down onto the target.
func _arc(delta: float) -> void:
	if _hit or lifetime <= 0.0 or _along >= 1.0:
		_land()
		return
	var length := maxf(_start.distance_to(target), 0.5)
	_along = minf(_along + speed * ARC_SPEED * delta / length, 1.0)
	var was := global_position
	global_position = _start.lerp(target, _along) + Vector3.UP * arc_height * 4.0 * _along * (1.0 - _along)
	_point_tail(global_position - was)
	if _along >= 1.0:
		_land()


func _land() -> void:
	landed.emit(global_position)
	queue_free()


func _recolor(color: Color) -> void:
	for mesh_node in [$Core, $Glow]:
		var material: StandardMaterial3D = mesh_node.mesh.surface_get_material(0).duplicate()
		material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		material.albedo_color = color.lightened(CORE_HOT) if mesh_node == $Core else Color(color, DAYLIGHT_GLOW)
		if mesh_node == $Core:   # drawn after its glow, so the hot centre shows through it
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.render_priority = 1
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
