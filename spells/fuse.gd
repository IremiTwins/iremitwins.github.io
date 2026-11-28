extends Node3D
## The Delay mark's fuse: while a delayed spell waits, a glowing ring lies where it will
## go off and closes in on the middle, so the player can see when it will go (and get out
## of the way, or lure something in). It is only the picture; the wait itself is in
## sigil/spell_caster.gd ("wait"). It removes itself when the time is up.

const RING_WIDTH := 0.09      ## how thick the ring is, in metres
const END_SIZE := 0.18        ## the ring's size at the end, as a share of where it started
const PULSES := 3.0           ## how many times it brightens while it waits
const LIGHT_ENERGY := 1.2     ## the little light in the middle, at its brightest

var radius := 2.0             ## where the ring starts: the reach of the burst to come, in metres
var time := 0.8               ## seconds until it goes off
var color := Color(0.43, 0.84, 0.77)

var _ring: MeshInstance3D
var _material: StandardMaterial3D
var _light: OmniLight3D
var _age := 0.0


func _ready() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0 - RING_WIDTH
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 6
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = color
	torus.material = _material
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.12
	add_child(_ring)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = maxf(radius * 1.5, 2.0)
	_light.position.y = 0.6
	add_child(_light)
	_show(0.0)


func _process(delta: float) -> void:
	_age += delta
	if _age >= time:
		queue_free()
		return
	_show(_age / time)


## How it looks `t` of the way through (0 to 1): closing in, brightening in pulses.
func _show(t: float) -> void:
	var size := radius * lerpf(1.0, END_SIZE, t * t)
	_ring.scale = Vector3(size, 1.0, size)
	var pulse := 0.5 + 0.5 * cos(t * TAU * PULSES)
	_material.albedo_color = Color(color.lerp(Color.WHITE, pulse * 0.4), 0.55 + 0.45 * pulse)
	_light.light_energy = LIGHT_ENERGY * (0.4 + 0.6 * t) * (0.6 + 0.4 * pulse)
