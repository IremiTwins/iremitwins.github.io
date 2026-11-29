class_name ForestMeshes
extends RefCounted
## The forest's small hand-made shapes, split out of world/forest.gd: a mushroom and a flower,
## built from simple low-poly shapes merged into one mesh, and the helpers they are made with.
## (Trees, rocks, bushes and grass are model files; see world/forest.gd.)

const FOLIAGE := preload("res://world/foliage.gdshader")


## A mushroom with a cap that glows a little, so the forest floor is not all green.
static func mushroom() -> ArrayMesh:
	var cap := _matte(Color(0.85, 0.3, 0.3))
	cap.emission_enabled = true
	cap.emission = Color(0.7, 0.2, 0.2)
	cap.emission_energy_multiplier = 0.6
	return _merge([[_cone(0.05, 0.07, 0.3, 5), Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)), _matte(Color(0.9, 0.88, 0.8))],
		[_cone(0.02, 0.22, 0.16, 7), Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0)), cap]])


## A flower: a stem and a bright head that nods in the wind.
static func flower(petal: Color) -> ArrayMesh:
	return _merge([[_cone(0.012, 0.018, 0.34, 3), Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0)), _leafy(Color(0.3, 0.5, 0.25), 0.25, 0.0, 0.4)],
		[_ball(0.07, 5, 3), Transform3D(Basis.IDENTITY, Vector3(0, 0.37, 0)), _leafy(petal, 0.25, 0.0, 0.4)]])


static func _matte(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.vertex_color_use_as_albedo = true   # lets each copy be a slightly different shade
	return material


## A material for things that grow: it sways in the wind (see foliage.gdshader).
static func _leafy(color: Color, sway: float, stiff_below: float, tall: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FOLIAGE
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("sway", sway)
	material.set_shader_parameter("stiff_below", stiff_below)
	material.set_shader_parameter("tall", tall)
	return material


static func _cone(top: float, bottom: float, tall: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


static func _ball(radius: float, sides: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = rings
	return mesh


## Joins simple shapes into one mesh, one surface per material. Each part is [shape, where, material].
## The shapes are faceted (flat-shaded) to match the low-poly characters.
static func _merge(parts: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var by_material := {}
	for part in parts:
		if not by_material.has(part[2]):
			by_material[part[2]] = []
		by_material[part[2]].append(part)
	for material in by_material:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in by_material[material]:
			var arrays: Array = part[0].get_mesh_arrays()
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0, indices.size(), 3):
				var a: Vector3 = part[1] * points[indices[i]]
				var b: Vector3 = part[1] * points[indices[i + 1]]
				var c: Vector3 = part[1] * points[indices[i + 2]]
				var normal := (c - a).cross(b - a).normalized()
				for corner in [a, b, c]:
					tool.set_normal(normal)
					tool.set_color(Color.WHITE)
					tool.add_vertex(corner)
		tool.set_material(material)
		tool.commit(mesh)
	return mesh
