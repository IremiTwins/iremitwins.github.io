class_name KindFx
extends RefCounted
## What makes the ember, frost and burster skeletons look like their own kinds rather than
## a plain skeleton tinted: one particle effect each, carried on the body (one draw call a
## skeleton). A row per kind; a kind with no row has none.
##   ember     sparks and embers rising off it, its bones glowing like coals
##   frost     flakes of frost drifting down off it, its bones glowing cold
##   wraith    pale wisps trailing down from it as it floats, its bones glowing faintly blue
##   burster   a glowing green core in its chest that swells and throbs: it is about to go
## A row with "pool" also lays a soft glow on the ground under the body (run 209: an ember's
## warm light; run 219: a frost skeleton's faint cold one, "pool_strength" in its row), an unlit additive disc rather than a light, so it costs one draw call and no
## lighting pass, and it flickers.

const FX := {
	"ember": {"amount": 40, "life": 1.3, "color": Color(1.0, 0.95, 0.5), "end": Color(1.0, 0.25, 0.0, 0.0), "size": 0.1,
		"rise": 1.8, "spread": 25.0, "box": Vector3(0.3, 0.7, 0.25), "glow": Color(1.0, 0.35, 0.05),
		"pool": Color(1.0, 0.42, 0.1)},
	"frost": {"amount": 40, "life": 1.6, "color": Color(1.0, 1.0, 1.0), "end": Color(0.55, 0.8, 1.0, 0.0), "size": 0.09,
		"rise": -0.6, "spread": 60.0, "box": Vector3(0.35, 0.7, 0.3), "glow": Color(0.35, 0.6, 1.0),
		"pool": Color(0.45, 0.72, 1.0), "pool_strength": 0.5},   # run 219: a faint cold rime glow under it
	"wraith": {"amount": 36, "life": 1.4, "color": Color(0.8, 0.9, 1.0, 0.7), "end": Color(0.45, 0.6, 1.0, 0.0), "size": 0.14,
		"rise": -1.4, "spread": 25.0, "box": Vector3(0.25, 0.35, 0.25), "glow": Color(0.35, 0.5, 1.0),
		"pool": Color(0.4, 0.55, 1.0), "pool_strength": 0.7},   # run 222: on the ground below it as it floats (creatures/hover.gd keeps it there)
}
const GLOW := 0.45                          ## how strongly an ember's or frost's bones glow
const POOL_RADIUS := 1.3                    ## metres: how far an ember's glow reaches on the ground
const POOL_STRENGTH := 0.8                  ## how bright the glow is at its middle (0 = none)
const POOL_FLICKER := 0.12                  ## how much it swells and shrinks, as a share of its size
const POOL_FLICKER_TIME := Vector2(0.09, 0.22)   ## seconds each flicker takes, picked at random in this range
const POOL_LIFT := 0.06                     ## metres above the feet, so it does not sink into the ground
const POOL_SHADER := preload("res://creatures/kind_pool.gdshader")
const CORE_COLOR := Color(0.55, 1.0, 0.3)   ## the burster's core
const CORE_SIZE := 0.3                      ## metres across (it shows through the ribs)
const CORE_THROB := 5.0                     ## times a second... roughly: how fast it throbs


## Gives the body (`visual`, the skeleton's model holder) its kind's look.
static func attach(visual: Node3D, kind: String) -> void:
	if FX.has(kind):
		visual.add_child(_particles(FX[kind]))
		_glow(visual, FX[kind]["glow"])
		if FX[kind].has("pool") and POOL_STRENGTH > 0.0:
			var pool := ground_glow(FX[kind]["pool"], FX[kind].get("pool_strength", POOL_STRENGTH))
			visual.add_child(pool)
			_flicker(pool)
	elif kind == "burster":
		var core := _core()
		visual.add_child(core)
		var throb := core.create_tween().set_loops()
		throb.tween_property(core, "scale", Vector3.ONE * 1.6, 1.0 / CORE_THROB).set_trans(Tween.TRANS_SINE)
		throb.tween_property(core, "scale", Vector3.ONE, 1.0 / CORE_THROB).set_trans(Tween.TRANS_SINE)


## Makes the body's own materials give off `color` (cheap: no light, no extra draw).
static func _glow(visual: Node3D, color: Color) -> void:
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material is StandardMaterial3D:
				var lit: StandardMaterial3D = material.duplicate()
				lit.emission_enabled = true
				lit.emission = color
				lit.emission_energy_multiplier = GLOW
				mesh.set_surface_override_material(surface, lit)


static func _particles(row: Dictionary) -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = row["size"]
	ball.height = row["size"] * 2.0
	ball.radial_segments = 6
	ball.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = material
	bits.mesh = ball
	bits.amount = row["amount"]
	bits.lifetime = row["life"]
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = row["box"]
	bits.position.y = 0.9
	bits.direction = Vector3.UP
	bits.spread = row["spread"]
	bits.gravity = Vector3(0, row["rise"], 0)
	bits.initial_velocity_min = 0.1
	bits.initial_velocity_max = 0.5
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, row["color"])
	fade.set_color(1, row["end"])
	bits.color_ramp = fade
	bits.local_coords = false   # left behind as it walks: a trail of sparks or frost
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.name = "KindFx"
	return bits


## The glow on the ground: a flat disc, bright in the middle and fading to nothing at its rim,
## added to what is under it. One material per colour, shared by every body that has it.
static var _pool_materials := {}
static func ground_glow(color: Color, strength := POOL_STRENGTH) -> MeshInstance3D:
	var key := [color, strength]
	if not _pool_materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = POOL_SHADER
		material.set_shader_parameter("glow_color", Vector3(color.r, color.g, color.b))
		material.set_shader_parameter("strength", strength)
		_pool_materials[key] = material
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * POOL_RADIUS * 2.0
	var pool := MeshInstance3D.new()
	pool.mesh = plane
	pool.material_override = _pool_materials[key]
	pool.position.y = POOL_LIFT
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.name = "KindPool"
	return pool


## Makes the glow swell and shrink a little, unevenly, like a fire's light.
static func _flicker(pool: MeshInstance3D) -> void:
	var flicker := pool.create_tween().set_loops()
	for step in 4:   # four steps of different sizes and lengths, so the loop does not look regular
		var size := 1.0 + POOL_FLICKER * (randf() * 2.0 - 1.0)
		flicker.tween_property(pool, "scale", Vector3(size, 1.0, size), randf_range(POOL_FLICKER_TIME.x, POOL_FLICKER_TIME.y)).set_trans(Tween.TRANS_SINE)


static func _core() -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = CORE_SIZE / 2.0
	ball.height = CORE_SIZE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = CORE_COLOR
	material.no_depth_test = true   # seen through its own bones: the core is the warning
	material.render_priority = 1
	ball.material = material
	var core := MeshInstance3D.new()
	core.mesh = ball
	core.position = Vector3(0, 1.0, 0.08)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.name = "KindFx"
	return core
