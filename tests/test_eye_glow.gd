extends SceneTree
# Checks the skeletons' glowing eyes (creatures/eye_glow.gd, run 184): every kind's model has
# eyes and they glow in the kind's colour; plain kinds glow faintly, awkward kinds brightly;
# no part but the eyes is changed by it.
#   godot --headless --path . -s tests/test_eye_glow.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	var scene: PackedScene = load("res://creatures/skeleton.tscn")
	var all_lit := true
	var bad := []
	for kind in Skeleton_kinds():
		var s: Node3D = scene.instantiate()
		s.kind = kind
		root.add_child(s)
		await process_frame
		var eyes := EyeGlow.eyes_of(s.visual)
		if eyes == null:
			bad.append(kind + " has no eyes")
			all_lit = false
		else:
			var m := eyes.get_active_material(0) as StandardMaterial3D
			var look := EyeGlow.of(kind)
			if m == null or not m.emission_enabled or not m.emission.is_equal_approx(look[0]) or not is_equal_approx(m.emission_energy_multiplier, look[1]):
				bad.append(kind)
				all_lit = false
		s.free()
	check("every kind's eyes glow in its own colour and strength", all_lit, str(bad))
	check("plain kinds glow faintly, awkward kinds brightly", EyeGlow.of("minion")[1] < EyeGlow.of("hexer")[1] and EyeGlow.of("training")[1] == EyeGlow.FAINT and EyeGlow.of("king")[1] == EyeGlow.BRIGHT)
	check("every awkward kind has its own eye colour", Skeleton_kinds().all(func(k): return k in EyeGlow.PLAIN or EyeGlow.EYES.has(k)))
	# Only the eyes: a minion's skull keeps the model's own material.
	var plain: Node3D = scene.instantiate()
	plain.kind = "minion"
	root.add_child(plain)
	await process_frame
	var skull: MeshInstance3D = plain.visual.find_children("*_Head", "MeshInstance3D", true, false)[0]
	var sm := skull.get_active_material(0) as StandardMaterial3D
	check("the rest of the body does not glow", sm != null and not sm.emission_enabled)
	plain.free()
	print("eye_glow: %d failures" % failures)
	quit(1 if failures > 0 else 0)

func Skeleton_kinds() -> Array:
	return load("res://creatures/skeleton.gd").KINDS.keys()
