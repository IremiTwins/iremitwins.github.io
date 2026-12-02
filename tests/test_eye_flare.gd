extends SceneTree
# Checks that a skeleton's eyes flare as an attack winds up (creatures/eye_glow.gd, run 273):
# brighter by the end of the wind-up (FLARE_ADD at the peak), then back to the kind's own glow.
#   godot --headless --path . -s tests/test_eye_flare.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var sk: Node3D = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	var eyes := EyeGlow.eyes_of(sk.visual)
	check("(the skeleton has eyes)", eyes != null)
	if eyes == null:
		quit(1)
		return
	var material: StandardMaterial3D = eyes.get_surface_override_material(0)
	var base: float = EyeGlow.of(sk.kind)[1]
	check("at rest they glow as the kind does", is_equal_approx(material.emission_energy_multiplier, base))
	var tween := EyeGlow.flare(sk.visual, sk.kind, 0.6)
	check("an attack's wind-up flares them", tween != null)
	await create_timer(0.3).timeout
	var mid := material.emission_energy_multiplier
	await create_timer(0.29).timeout
	var late := material.emission_energy_multiplier
	check("...brighter as it goes on", mid > base and late > mid, "%.2f, %.2f, %.2f" % [base, mid, late])
	check("...up to FLARE_ADD more", late <= base + EyeGlow.FLARE_ADD + 0.01)
	await create_timer(EyeGlow.FLARE_BACK + 0.3).timeout
	check("...and settle again after", is_equal_approx(material.emission_energy_multiplier, base), str(material.emission_energy_multiplier))
	sk.attack.start()
	await create_timer(sk.attack_windup * 0.9).timeout
	check("a skeleton starting its attack flares its eyes", material.emission_energy_multiplier > base + EyeGlow.FLARE_ADD * 0.4, str(material.emission_energy_multiplier))
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
