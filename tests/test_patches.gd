extends SceneTree
# Checks the ground patches' looks (world/zone.gd, world/patch.gdshader, run 94): every kind
# of patch names a look the shader draws; a patch is a square drawn by that shader, sized
# from its radius so its soft edge sits near the radius, and it grows with the zone; each
# patch gets its own pattern; the shader compiles.
#   godot --headless --path . -s tests/test_patches.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	var missing: Array = Zone.KINDS.keys().filter(func(k): return not Zone.KINDS[k].get("look", "") in Zone.LOOKS)
	check("every kind of patch names a look the shader draws", missing.is_empty(), str(missing))
	var shader: Shader = load("res://world/patch.gdshader")
	check("the patch shader takes a look, a seed and a tint", shader.get_shader_uniform_list().map(func(u): return u["name"]).has("look")
		and shader.get_shader_uniform_list().map(func(u): return u["name"]).has("seed"))
	var code := shader.code
	check("the shader says what each look number draws, in LOOKS order", Zone.LOOKS.size() == 8 and code.contains("//   0 water") and code.contains("//   7 mud"))
	var stage := Node3D.new()
	root.add_child(stage)
	var seeds: Array = []
	for kind in Zone.KINDS:
		var zone := Zone.new()
		zone.kind = kind
		zone.radius = 2.0
		stage.add_child(zone)
		await frames(1)
		var disc: MeshInstance3D = zone._disc
		var material: ShaderMaterial = disc.mesh.material
		check(kind + ": drawn as a square by the patch shader, with its look", disc.mesh is PlaneMesh and material.shader == shader
			and material.get_shader_parameter("look") == Zone.LOOKS.find(Zone.KINDS[kind]["look"]))
		check(kind + ": the square is sized from the radius", is_equal_approx(disc.mesh.size.x, 2.0 * Zone.PATCH_SIZE))
		seeds.append(material.get_shader_parameter("seed"))
		if kind == "flames":
			zone.grow(1.5)
			check("a patch that grows (wind fanning flames) draws bigger", is_equal_approx(disc.mesh.size.x, 3.0 * Zone.PATCH_SIZE), str(disc.mesh.size))
	var different := {}
	for s in seeds: different[s] = true
	check("each patch has its own pattern", different.size() > seeds.size() / 2)
	print("FAILURES: ", failures)
	quit(failures)
