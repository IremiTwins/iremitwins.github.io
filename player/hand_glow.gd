class_name HandGlow
extends Node3D
## A glow in the mage's casting hand while a spell is being cast (the one light of a cast): the colour of what is
## being cast, growing as the cast fills, beating gently, and a bright flare as it goes.
## Sits on the staff hand (player/player.gd adds it); reads the mage's cast_view() and
## changes nothing.

const SIZE := 0.28            ## the glowing ball at the start of a cast, metres
const GROWTH := 1.6           ## how much bigger it is by the end of the cast
const LIGHT := 3.0            ## the light at the end of a cast (lights the mage and the ground)
const LIGHT_RANGE := 4.5
const FLARE := 3.0            ## the light the moment the spell goes
const FLARE_TIME := 0.22      ## seconds the flare takes to die
const BEAT := 9.0             ## how fast it throbs while casting (radians a second)
const LIFT := 0.12            ## metres above the hand, where the staff's gem is

var _mage: Node
var _ball: MeshInstance3D
var _core: MeshInstance3D   ## a white-hot middle, so it reads against bright ground
var _material: StandardMaterial3D
var _light: OmniLight3D
var _was_casting := false
var _flare := 0.0
var _age := 0.0


func _init(mage: Node) -> void:
	_mage = mage


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.no_depth_test = true   # seen through the mage's own body and hat: the camera is behind them
	_material.render_priority = 2
	sphere.material = _material
	_ball = MeshInstance3D.new()
	_ball.mesh = sphere
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.no_depth_test = true
	hot.render_priority = 3
	hot.albedo_color = Color(1.0, 0.97, 0.9)
	_core = MeshInstance3D.new()
	_core.mesh = sphere.duplicate()
	_core.mesh.material = hot
	_core.scale = Vector3.ONE * 0.45
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ball.add_child(_core)
	_light = OmniLight3D.new()
	_light.omni_range = LIGHT_RANGE
	_light.shadow_enabled = false
	add_child(_light)
	visible = false
	top_level = true   # follows the hand by position only, upright, at its own size


func _process(delta: float) -> void:
	_age += delta
	global_position = get_parent().global_position + Vector3.UP * LIFT
	var cast: Dictionary = _mage.cast_view()
	if not cast.is_empty():
		var t: float = cast["progress"]
		var color: Color = cast["color"]
		var throb := 0.85 + 0.15 * sin(_age * BEAT)
		_ball.scale = Vector3.ONE * SIZE * lerpf(1.0, GROWTH, t) * throb
		_material.albedo_color = Color(color.lerp(Color.WHITE, 0.1), 0.8 + 0.15 * t)
		_light.light_color = color
		_light.light_energy = LIGHT * (0.3 + 0.7 * t) * throb
		visible = true
		_was_casting = true
		_flare = 0.0
		return
	if _was_casting:   # it has just gone: a flare
		_was_casting = false
		_flare = FLARE_TIME
	if _flare > 0.0:
		_flare -= delta
		var left := maxf(_flare / FLARE_TIME, 0.0)
		_light.light_energy = Settings.flash(FLARE) * left
		_ball.scale = Vector3.ONE * SIZE * GROWTH * (1.0 + (1.0 - left))
		_material.albedo_color.a = left
		visible = true
	else:
		visible = false
