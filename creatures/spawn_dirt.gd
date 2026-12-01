class_name SpawnDirt
extends RefCounted
## Earth thrown up where a skeleton climbs out of the ground (creatures/skeleton.gd calls it
## as it starts to rise): clods of earth flung up, a low ring of dust rolling out, and a patch
## of churned earth left behind that fades (the burst marks' own shader, earth's look). No light,
## no sound and no shake: a wave raises many at once. Its colours are the place's (the "rise"
## row in world/biomes.gd): earth in the forest, snow in the frozen ruins.

const MARK := preload("res://spells/fx/ground_mark.gdshader")
const SIZE := 1.7          ## how wide the churned patch is, in metres (times the skeleton's size)
const CLODS := 14          ## clods flung up
const DUST := 10           ## puffs in the ring of dust
const LINGER := 6.0        ## seconds the churned patch stays before it fades
const FADE := 1.5          ## seconds it takes to fade
## Run 243: what a splitling climbing out of a fallen splitter's bones throws up instead of the
## place's earth: bone chips and pale bone dust, a pale patch (the same keys as a biome's "rise").
const BONES := {"clod": Color(0.93, 0.89, 0.78), "dust": Color(0.95, 0.92, 0.84, 0.75),
	"patch": Color(0.75, 0.71, 0.62, 0.55), "cracks": Color(0.45, 0.42, 0.36)}


## Earth thrown up at `at` (on the ground) for a skeleton of this `size`, in the place's colours,
## or in `look`'s (a dictionary like a biome's "rise" row, e.g. BONES).
static func show(world: Node, at: Vector3, size := 1.0, look := {}) -> void:
	var rise: Dictionary = look if not look.is_empty() else Biomes.now()["rise"]
	var spot := Node3D.new()
	world.add_child(spot)
	spot.global_position = at
	_clods(spot, size, rise)
	_dust(spot, size, rise)
	_mark(world, at, size, rise)
	spot.get_tree().create_timer(2.0, false).timeout.connect(spot.queue_free)


static func _clods(spot: Node3D, size: float, rise: Dictionary) -> void:
	var clods := CPUParticles3D.new()
	clods.amount = CLODS
	clods.lifetime = 0.9
	clods.one_shot = true
	clods.explosiveness = 0.85
	var lump := BoxMesh.new()
	lump.size = Vector3.ONE * 0.13 * size
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = rise["clod"]
	dirt.roughness = 1.0
	lump.material = dirt
	clods.mesh = lump
	clods.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	clods.emission_sphere_radius = 0.35 * size
	clods.direction = Vector3.UP
	clods.spread = 40.0
	clods.gravity = Vector3(0, -14.0, 0)
	clods.initial_velocity_min = 2.5
	clods.initial_velocity_max = 4.5
	clods.angular_velocity_min = -400.0
	clods.angular_velocity_max = 400.0
	clods.scale_amount_min = 0.5
	clods.scale_amount_max = 1.4
	clods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clods.position.y = 0.15
	spot.add_child(clods)
	clods.emitting = true


static func _dust(spot: Node3D, size: float, rise: Dictionary) -> void:
	var dust := CPUParticles3D.new()
	dust.amount = DUST
	dust.lifetime = 1.3
	dust.one_shot = true
	dust.explosiveness = 0.9
	var puff := SphereMesh.new()
	puff.radius = 0.3 * size
	puff.height = 0.6 * size
	puff.radial_segments = 6
	puff.rings = 3
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.vertex_color_use_as_albedo = true
	puff.material = haze
	dust.mesh = puff
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 0.4 * size
	dust.emission_ring_inner_radius = 0.2 * size
	dust.emission_ring_height = 0.05
	dust.direction = Vector3.UP
	dust.spread = 88.0
	dust.flatness = 0.9
	dust.gravity = Vector3(0, 0.3, 0)
	dust.initial_velocity_min = 1.0 * size
	dust.initial_velocity_max = 2.0 * size
	dust.damping_min = 2.0
	dust.damping_max = 3.0
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.4))
	swell.add_point(Vector2(1.0, 1.3))
	dust.scale_amount_curve = swell
	var fade := Gradient.new()
	var dust_color: Color = rise["dust"]
	fade.set_color(0, dust_color)
	fade.set_color(1, Color(dust_color, 0.0))
	dust.color_ramp = fade
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.position.y = 0.1
	spot.add_child(dust)
	dust.emitting = true


## The churned patch: the burst marks' cracked-earth look, one of the marks the level keeps a
## few of at once ("burst_mark", the oldest goes past spells/burst_layers.gd MAX_MARKS).
static func _mark(world: Node, at: Vector3, size: float, rise: Dictionary) -> void:
	var marks := world.get_tree().get_nodes_in_group("burst_mark")
	if marks.size() >= preload("res://spells/burst_layers.gd").MAX_MARKS:
		var oldest: Node = marks[0]
		oldest.remove_from_group("burst_mark")
		oldest.queue_free()
	var mark := MeshInstance3D.new()
	mark.add_to_group("burst_mark")
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * SIZE * 2.0 * size
	mark.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = MARK
	material.set_shader_parameter("tint", rise["patch"])
	material.set_shader_parameter("glow", rise["cracks"])
	material.set_shader_parameter("pattern", 5)
	material.set_shader_parameter("seed", randf() * 10.0)
	material.set_shader_parameter("grow", 0.0)
	material.set_shader_parameter("heat", 0.0)
	material.render_priority = -1
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mark)
	mark.global_position = at + Vector3.UP * 0.05
	var tween := mark.create_tween().set_parallel()
	tween.tween_method(func(v: float): material.set_shader_parameter("grow", v), 0.0, 1.0, 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float): material.set_shader_parameter("fade", v), 0.0, 1.0, FADE).set_delay(LINGER)
	tween.chain().tween_callback(mark.queue_free)
