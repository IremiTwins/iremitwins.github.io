extends SceneTree
# Checks the lightning crackle (run 214, spells/bolt_sparks.gd): a bolt carrying lightning
# throws sparks as it flies, one of fire or frost does not; the spell caster tells the bolt its
# element; and the sparks are left behind along the path, unlit, casting no shadow.
#   godot --headless --path . -s tests/test_bolt_sparks.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var p = get_first_node_in_group("player")
	for c in get_nodes_in_group("creature"):
		if c != p:
			c.queue_free()
	await frames(2)
	for essence in ["lightning", "fire", "frost"]:
		p.spell_caster.cast(Seal.to_tree(Seal.recipe({essence: 1, "arrows": [0.0]})))
		await frames(2)
		var flying: Array = scene.find_children("*", "Area3D", true, false).filter(func(b): return b.get("shooter") != null and b.get("element") == essence)
		check("a %s bolt knows its element" % essence, flying.size() == 1, str(flying.size()))
		if flying.is_empty():
			continue
		var sparks: CPUParticles3D = flying[0].get_node_or_null("Sparks")
		if essence == "lightning":
			check("...and crackles as it flies", sparks != null and sparks.emitting and sparks.amount == BoltSparks.AMOUNT)
			check("...sparks left behind, no shadow", sparks != null and not sparks.local_coords and sparks.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		else:
			check("...and does not crackle", sparks == null)
		await create_timer(1.5).timeout
	scene.queue_free()
	await frames(5)
	print("bolt_sparks: %d failures" % failures)
	quit(1 if failures > 0 else 0)
