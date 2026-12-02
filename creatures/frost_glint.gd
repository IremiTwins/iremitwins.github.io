class_name FrostGlint
extends CPUParticles3D
## A frozen creature glints (run 241): a few slow white sparkles winking on the ice over its body
## while it is frozen. Unlit, no light; one emitter that only emits while frozen. Added to a
## skeleton when it is set up (creatures/skeleton.gd); it watches the Status.

const AMOUNT := 9             ## sparkles at once
const LIFE := 0.9             ## seconds each lasts (it swells and fades)
const SIZE := 0.16            ## metres across, at its biggest
const BOX := Vector3(0.3, 0.6, 0.25)   ## where on the body they appear (half sizes, a skeleton of size 1)
const HEIGHT := 0.8           ## the middle of that box, above its feet
const COLOR := Color(0.85, 0.95, 1.0)
const GLOW := 4.0             ## how bright each glint is (above 1 it catches the screen's glow, so it shows on pale ice)

var status: Status
static var _mesh: PrismMesh


func _ready() -> void:
	if _mesh == null:
		_mesh = PrismMesh.new()   # a small upright diamond (two prisms would be finer; one reads as a glint)
		_mesh.size = Vector3(SIZE * 0.5, SIZE, SIZE * 0.5)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.BLACK   # all its light is its own: bright enough to catch the screen's glow
		material.emission_enabled = true
		material.emission = COLOR
		material.emission_energy_multiplier = GLOW
		material.no_depth_test = true   # over its own ice, as a glint catches the eye
		material.render_priority = 1
		_mesh.material = material
	mesh = _mesh
	amount = AMOUNT
	lifetime = LIFE
	emitting = false
	position.y = HEIGHT
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = BOX
	gravity = Vector3.ZERO
	initial_velocity_min = 0.0
	initial_velocity_max = 0.05
	var swell := Curve.new()   # each sparkle swells in and shrinks away
	swell.add_point(Vector2(0.0, 0.0))
	swell.add_point(Vector2(0.35, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	scale_amount_curve = swell
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var _was_frozen := false


func _process(_delta: float) -> void:
	var frozen := status != null and status.frozen > 0.0
	var down: bool = get_parent().get("_down") == true
	emitting = frozen and not down
	if _was_frozen and not frozen and not down and get_parent().is_inside_tree():
		# Run 276: the ice goes, and a few crystals are left on the ground (creatures/thaw_crystals.gd).
		ThawCrystals.leave(get_parent().get_parent(), (get_parent() as Node3D).global_position)
	_was_frozen = frozen
