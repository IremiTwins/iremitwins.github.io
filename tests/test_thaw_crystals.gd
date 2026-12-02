extends SceneTree
# Checks the crystals a thaw leaves (creatures/thaw_crystals.gd, run 276): a frozen skeleton
# that thaws leaves COUNT ice shards round where it stood, gone after LIFE; one that falls while
# frozen leaves none.
#   godot --headless --path . -s tests/test_thaw_crystals.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func crystals() -> Array:
	return root.find_children("ThawCrystals", "", true, false)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var sks := get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)
	var sk: Node3D = sks[0]
	check("nothing while it is frozen", crystals().is_empty())
	sk.status.frozen = 0.2
	await frames(5)
	check("...still nothing while the ice holds", crystals().is_empty())
	await create_timer(0.4).timeout
	var left := crystals()
	check("thawed, it leaves crystals", left.size() == 1, str(left.size()))
	if left.size() == 1:
		var c: ThawCrystals = left[0]
		check("...COUNT of them, in one MultiMesh", c.multimesh.instance_count == ThawCrystals.COUNT)
		check("...where it stood", Vector2(c.global_position.x - sk.global_position.x, c.global_position.z - sk.global_position.z).length() < 1.0)
		await create_timer(ThawCrystals.LIFE + 0.3).timeout
		check("...and they melt away", not is_instance_valid(c))
	var other: Node3D = sks[1]
	other.status.frozen = 0.3
	await frames(3)
	other.hurt(999)
	await create_timer(0.6).timeout
	check("one felled while frozen leaves none", crystals().is_empty(), str(crystals().size()))
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
