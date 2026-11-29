class_name KindFx
extends RefCounted
## What makes the ember, frost and burster skeletons look like their own kinds rather than
## a plain skeleton tinted: one particle effect each, carried on the body (one draw call a
## skeleton). A row per kind; a kind with no row has none.
##   ember     sparks and embers rising off it, its bones glowing like coals
##   frost     flakes of frost drifting down off it, its bones glowing cold
##   wraith    pale wisps trailing down from it as it floats, its bones glowing faintly blue
##   burster   a glowing green core in its chest that swells and throbs: it is about to go

const FX := {
	"ember": {"amount": 40, "life": 1.3, "color": Color(1.0, 0.95, 0.5), "end": Color(1.0, 0.25, 0.0, 0.0), "size": 0.1,
		"rise": 1.8, "spread": 25.0, "box": Vector3(0.3, 0.7, 0.25), "glow": Color(1.0, 0.35, 0.05)},
	"frost": {"amount": 40, "life": 1.6, "color": Color(1.0, 1.0, 1.0), "end": Color(0.55, 0.8, 1.0, 0.0), "size": 0.09,
		"rise": -0.6, "spread": 60.0, "box": Vector3(0.35, 0.7, 0.3), "glow": Color(0.35, 0.6, 1.0)},
	"wraith": {"amount": 36, "life": 1.4, "color": Color(0.8, 0.9, 1.0, 0.7), "end": Color(0.45, 0.6, 1.0, 0.0), "size": 0.14,
		"rise": -1.4, "spread": 25.0, "box": Vector3(0.25, 0.35, 0.25), "glow": Color(0.35, 0.5, 1.0)},
}
const GLOW := 0.45                          ## how strongly an ember's or frost's bones glow
const CORE_COLOR := Color(0.55, 1.0, 0.3)   ## the burster's core
const CORE_SIZE := 0.3                      ## metres across (it shows through the ribs)
const CORE_THROB := 5.0                     ## times a second... roughly: how fast it throbs


## Gives the body (`visual`, the skeleton's model holder) its kind's look.
static func attach(visual: Node3D, kind: String) -> void:
	if FX.has(kind):
		visual.add_child(_particles(FX[kind]))
		_glow(visual, FX[kind]["glow"])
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
