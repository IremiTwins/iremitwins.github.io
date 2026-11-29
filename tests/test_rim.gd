extends SceneTree
# Checks the rim light on characters (characters/rim_light.gd, run 103): the mage's and every
# skeleton's materials have the rim on, tinted kinds keep it in their copies, and it is the
# material's own rim (no second pass is added).
#   godot --headless --path . -s tests/test_rim.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func materials(root: Node) -> Array:
	var found: Array = []
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material is StandardMaterial3D and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:   # glows and auras have no light to rim
				found.append(material)
	return found

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var mage: Node = scene.get_node("Player")
	var mats := materials(mage.get_node("Visual"))
	check("the mage's materials have the rim on", not mats.is_empty() and mats.all(func(m): return m.rim_enabled and is_equal_approx(m.rim, RimLight.RIM)))
	check("...as the material's own rim, no extra pass", mats.all(func(m): return m.next_pass == null))
	var waves = scene.get_node("Waves")
	var plain: Array = []
	for kind in ["minion", "ember", "frost", "brute", "king"]:
		var s: Node = waves._spawn(kind)
		await frames(1)
		var sm := materials(s.get_node("Visual/Model"))
		if sm.is_empty() or not sm.all(func(m): return m.rim_enabled):
			plain.append(kind)
	check("every kind of skeleton has the rim, tinted ones too", plain.is_empty(), str(plain))
	print("FAILURES: ", failures)
	quit(failures)
