class_name DustTrail
extends RefCounted
## A trail of dust or small stones thrown up behind something moving along the ground: a
## rolling boulder (world/boulder.gd, run 228), the Knight's dash (player/knight.gd, run 236).
## In the place's colours (the biome's "rise" row), chosen by the caller.

## One trail emitter on `parent`: `amount` bits of `shape` (sized `size`, in `color`) thrown up from
## within `spread_radius` and left where they fall (top level, so they do not turn with `parent`;
## its owner keeps it at its foot). Not emitting until its owner says so.
static func emitter(parent: Node, spread_radius: float, amount: int, lifetime: float, shape: PrimitiveMesh, size: float, color: Color, gravity: Vector3, speed_min: float, speed_max: float, spread: float) -> CPUParticles3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	if shape is SphereMesh:
		(shape as SphereMesh).radius = size / 2.0
		(shape as SphereMesh).height = size
		(shape as SphereMesh).radial_segments = 6
		(shape as SphereMesh).rings = 3
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # dust: a soft puff, no shading
	elif shape is BoxMesh:
		(shape as BoxMesh).size = Vector3.ONE * size
	shape.material = material
	var bits := CPUParticles3D.new()
	bits.mesh = shape
	bits.amount = amount
	bits.lifetime = lifetime
	bits.top_level = true
	bits.local_coords = false
	bits.emitting = false
	bits.direction = Vector3.UP
	bits.spread = spread
	bits.gravity = gravity
	bits.initial_velocity_min = speed_min
	bits.initial_velocity_max = speed_max
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = spread_radius
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.9 if shape is SphereMesh else 1.0))
	fade.set_color(1, Color(color, 0.0))
	bits.color_ramp = fade
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(bits)
	return bits
