extends SceneTree
# Checks the glow in the mage's hand: hidden until a cast starts, then shown in the colour
# of what is cast, bigger as the cast fills, a flare as it goes, and gone soon after.
#   godot --headless --path . -s tests/test_hand_glow.gd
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
	await frames(20)
	var p = get_first_node_in_group("player")
	var glows: Array = p.staff_hand.get_children().filter(func(c): return c is HandGlow)
	check("the mage's staff hand has a glow", glows.size() == 1)
	if glows.size() == 1:
		var glow: HandGlow = glows[0]
		check("...hidden while nothing is cast", not glow.visible)
		var ev := InputEventAction.new()
		ev.action = "cast"
		ev.pressed = true
		p._unhandled_input(ev)
		await frames(2)
		var cast: Dictionary = p.cast_view()
		check("a cast shows it", not cast.is_empty() and glow.visible)
		if not cast.is_empty():
			check("...in the colour of what is cast", glow._light.light_color.is_equal_approx(cast["color"]), "%s vs %s" % [glow._light.light_color, cast["color"]])
			check("...above the hand, where the staff's gem is", glow.global_position.y > p.staff_hand.global_position.y)
			var small: float = glow._ball.scale.x
			await create_timer(cast["length"] * 0.6, false).timeout
			if not p.cast_view().is_empty():
				check("...growing as the cast fills", glow._ball.scale.x > small * 1.05, "%.3f -> %.3f" % [small, glow._ball.scale.x])
		await create_timer(3.0, false).timeout
		check("gone again once the spell has gone", not glow.visible)
	scene.queue_free()
	await frames(5)
	print("hand_glow: %d failures" % failures)
	quit(1 if failures > 0 else 0)
