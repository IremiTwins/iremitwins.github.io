extends Node3D
## The Sentry mark's rune (run 224): while a Sentry seal's volley fires, a small glowing diamond
## in the seal's colour hangs over where the bolt landed, turning and bobbing, and fades after
## the last shot, so you see where the shots come from. Only the picture: the volley itself is
## a pulse of darts (sigil/seal.gd, sigil/spell_caster.gd). It removes itself when done.

const SIZE := 0.6             ## metres from tip to tip
const HEIGHT := 1.1           ## metres above the landing spot it hangs
const SPIN := 2.6             ## turns it makes a second (radians)
const BOB := 0.08             ## metres it bobs up and down
const FADE := 0.35            ## seconds it takes to fade out at the end
const HOT := 0.1              ## how near white its colour is (it reads over the burst)
const HALO := 0.25            ## how solid the soft glow round it is (0 = none)

var time := 1.8               ## seconds it stays (the volley's length)
var color := Color(0.43, 0.84, 0.77)

var _gem: MeshInstance3D
var _material: StandardMaterial3D
var _halo_material: StandardMaterial3D
var _age := 0.0


func _ready() -> void:
	var diamond := SphereMesh.new()   # four sides and one ring: a diamond (two pyramids, base to base)
	diamond.radial_segments = 4
	diamond.rings = 1
	diamond.radius = SIZE * 0.32
	diamond.height = SIZE
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = color.lerp(Color.WHITE, HOT)
	diamond.material = _material
	_gem = MeshInstance3D.new()
	_gem.name = "Gem"
	_gem.mesh = diamond
	_gem.position.y = HEIGHT
	_gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gem)
	var ball := SphereMesh.new()   # a soft glow round it, so it reads over the sand from across the clearing
	ball.radius = SIZE * 0.6
	ball.height = SIZE * 1.2
	ball.radial_segments = 12
	ball.rings = 6
	_halo_material = StandardMaterial3D.new()
	_halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_material.albedo_color = Color(color, HALO)
	ball.material = _halo_material
	var halo := MeshInstance3D.new()
	halo.mesh = ball
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gem.add_child(halo)


func _process(delta: float) -> void:
	_age += delta
	_gem.rotation.y += SPIN * delta
	_gem.position.y = HEIGHT + sin(_age * 4.0) * BOB
	var left := time - _age
	_material.albedo_color.a = clampf(left / FADE, 0.0, 1.0)
	_halo_material.albedo_color.a = HALO * clampf(left / FADE, 0.0, 1.0)
	if left <= 0.0:
		queue_free()
