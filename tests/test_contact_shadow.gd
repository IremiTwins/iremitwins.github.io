extends SceneTree
# Checks the contact shadows (characters/contact_shadow.gd): the mage and every skeleton have
# one; on the ground it sits at their feet at full strength; in the air it stays on the ground
# below, fainter and smaller; it hides when the body is hidden (a fallen skeleton's bones).
#   godot --headless --path . -s tests/test_contact_shadow.gd
const Skeleton = preload("res://creatures/skeleton.gd")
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
	await frames(30)
	var player = get_first_node_in_group("player")
	var shadow: ContactShadow = player.get_node_or_null("ContactShadow")
	check("the mage has a contact shadow", shadow != null)
	var skeletons := get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)
	check("every skeleton has one", not skeletons.is_empty() and skeletons.all(func(s): return s.get_node_or_null("ContactShadow") != null), str(skeletons.size()))
	if shadow == null:
		quit(1)
		return
	check("the tunables are named", ContactShadow.RADIUS > 0.0 and ContactShadow.STRENGTH > 0.0 and ContactShadow.FADE_HEIGHT > 0.0)
	check("standing, it is at the mage's feet", player.is_on_floor() and absf(shadow.position.y) < 0.1, str(shadow.position.y))
	check("...at full strength", is_equal_approx(shadow._material.get_shader_parameter("strength"), ContactShadow.STRENGTH))
	# A big jump: the mage goes up, the shadow stays on the ground.
	var feet: Vector3 = player.global_position
	player.velocity.y = 9.0
	await frames(12)
	check("(the mage is in the air)", player.global_position.y - feet.y > 1.0, "%.2f" % (player.global_position.y - feet.y))
	check("in the air, it stays on the ground", absf(shadow.global_position.y - feet.y) < 0.2, "%.2f vs %.2f" % [shadow.global_position.y, feet.y])
	var faint: float = shadow._material.get_shader_parameter("strength")
	check("...fainter", faint < ContactShadow.STRENGTH * 0.8 and faint > 0.0, str(faint))
	check("...and smaller", shadow.scale.x < 1.0)
	await frames(60)
	# A skeleton's bones: the body is hidden, so is its shadow.
	var s = skeletons[0]
	s.visual.visible = false
	await frames(2)
	check("a hidden body's shadow hides too", not s.get_node("ContactShadow").visible)
	# Run 246: a boss's ("heavy") is wider and darker.
	var king: Node3D = load("res://creatures/skeleton.tscn").instantiate()
	king.kind = "king"
	scene.add_child(king)
	await frames(2)
	var big: ContactShadow = king.get_node("ContactShadow")
	var plain: ContactShadow = skeletons[1].get_node("ContactShadow")
	check("a boss's shadow is wider and darker than a plain skeleton's", big.mesh.size.x > plain.mesh.size.x * 1.5 and big.strength > plain.strength, "%s / %s" % [big.mesh.size, plain.mesh.size])
	scene.queue_free()
	await frames(5)
	print("contact_shadow: %d failures" % failures)
	quit(1 if failures > 0 else 0)
