extends SceneTree
# Checks the Knight's sword glint (player/sword_glint.gd, run 268): it hangs at the blade's tip,
# glints within EVERY_MAX while the Knight stands still (swelling and gone within TIME), never
# while blocking, and the Mage has none.
#   godot --headless --path . -s tests/test_sword_glint.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

## The biggest the glint gets over `seconds`.
func watch(g: SwordGlint, seconds: float) -> float:
	var most := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < seconds * 1000.0:
		await process_frame
		most = maxf(most, g.scale.x)
	return most

func _initialize() -> void:
	Spellbook.use_saves = false
	Settings.hero = "knight"
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	var g: SwordGlint = p.knight.glint
	check("the Knight's sword has a glint", g != null)
	if g == null:
		quit(1)
		return
	var blade := g.get_parent() as MeshInstance3D
	check("...at the blade's tip", blade != null and g.position.is_equal_approx(SwordTrail.blade_ends(blade)[1]))
	check("...nothing showing at first", g.scale == Vector3.ZERO)
	check("standing, the Knight is still", g.still())
	var most: float = await watch(g, SwordGlint.EVERY_MAX + SwordGlint.TIME + 0.3)
	check("within EVERY_MAX it glints", most > 0.8, str(most))
	g.age = SwordGlint.TIME
	await frames(2)
	check("...and the glint is gone after TIME", g.scale == Vector3.ZERO)
	p.knight.shield_held = true
	await frames(3)
	check("(the shield is up)", p.knight.blocking)
	check("blocking is not standing still", not g.still())
	most = await watch(g, SwordGlint.EVERY_MAX + 0.5)
	check("...so no glint behind the shield", most == 0.0, str(most))
	p.knight.shield_held = false
	scene.queue_free()
	await frames(3)
	Settings.hero = "mage"
	var again: Node = load("res://forest.tscn").instantiate()
	root.add_child(again)
	await frames(20)
	check("the Mage has no sword to glint", get_first_node_in_group("player").knight == null and again.find_children("SwordGlint", "", true, false).is_empty())
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
