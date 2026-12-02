extends SceneTree
# Checks that a big felling hit throws the bones further (creatures/bone_burst.gd, run 269):
# no push for a hit of 1, FLING_PER_HIT more per point past it up to FLING_MOST, away from the
# hero; the bones carry it; a skeleton remembers the hit that felled it.
#   godot --headless --path . -s tests/test_bone_fling.gd
const BoneBurst = preload("res://creatures/bone_burst.gd")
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
	var hero := Vector3.ZERO
	var at := Vector3(0, 0, -5)
	check("a hit of 1 carries no push", BoneBurst.fling_for(1, hero, at) == Vector3.ZERO)
	var three := BoneBurst.fling_for(3, hero, at)
	check("a hit of 3 throws them FLING_PER_HIT x 2 faster, away from the hero", is_equal_approx(three.length(), 2.0 * BoneBurst.FLING_PER_HIT) and three.z < 0.0 and is_zero_approx(three.y), str(three))
	check("a huge hit no more than FLING_MOST", is_equal_approx(BoneBurst.fling_for(99, hero, at).length(), BoneBurst.FLING_MOST))
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var world: Node = get_first_node_in_group("player").get_parent()
	var plain = BoneBurst.new()
	var flung = BoneBurst.new()
	flung.fling = Vector3(0, 0, -BoneBurst.FLING_MOST)
	world.add_child(plain)
	world.add_child(flung)
	var along := func(b) -> float:
		var sum := 0.0
		for piece in b._pieces:
			sum += -piece["vel"].z
		return sum / b._pieces.size()
	check("flung bones fly the way of the push, on average", along.call(flung) > along.call(plain) + BoneBurst.FLING_MOST * 0.5, "%.2f vs %.2f" % [along.call(flung), along.call(plain)])
	var sk: Node3D = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	sk.hurt(50)
	check("a skeleton remembers how hard the felling hit was", sk.felling_blow == 50 and sk._down)
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
