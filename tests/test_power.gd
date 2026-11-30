extends SceneTree
# Checks that bigger seals hit harder (Nika, 2026-11-29): a burst's direct hits are multiplied
# by its size's row in Elements.POWER_BY_SIZE, rounded up; afterwards (burns, patches) a
# creature is hurt as usual.
#   godot --headless --path . -s tests/test_power.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	var reaches: Array = Seal.SIZE_RUNES.map(func(r): return Runes.R[r]["reach"])
	var growing := true
	for i in range(1, Elements.POWER_BY_SIZE.size()):
		growing = growing and Elements.POWER_BY_SIZE[i] >= Elements.POWER_BY_SIZE[i - 1]
	check("each size has a power, from 1 and growing", Elements.POWER_BY_SIZE.size() == reaches.size() and Elements.POWER_BY_SIZE[0] == 1.0 and growing)
	for i in reaches.size():
		check("a %s burst hits %.1fx" % [Seal.SIZE_WORDS[i], Elements.POWER_BY_SIZE[i]], is_equal_approx(Elements.power_of(reaches[i]), Elements.POWER_BY_SIZE[i]))
	check("a grown burst counts as the size it reaches", is_equal_approx(Elements.power_of(reaches[0] * 2.0), Elements.POWER_BY_SIZE[1]))

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var player = get_first_node_in_group("player")
	var s = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	s.walk_speed = 0.0
	var at: Vector3 = s.global_position + Vector3.UP * 0.4
	var dealt := []
	for i in reaches.size():
		s._health_left = 100
		Elements.infuse(player, "lightning", at, reaches[i])
		await frames(2)
		dealt.append(100 - s._health_left)
		await create_timer(Status.STUN_TIME + 0.2, false).timeout
	check("lightning: small, wide, huge, vast hit 1, 2, 2, 3", dealt == [1, 2, 2, 3], str(dealt))
	check("...and the creature is back to normal after", is_equal_approx(s.status.power, 1.0))
	s._health_left = 100
	s.status.hurt(1)
	check("a hit from nothing in particular is as it was", s._health_left == 99, str(s._health_left))
	scene.queue_free()
	await frames(5)
	print("power: %d failures" % failures)
	quit(1 if failures > 0 else 0)
