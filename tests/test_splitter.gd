extends SceneTree
# Checks the splitter (run 229, creatures/skeleton_kinds.gd and world/waves.gd): it comes in
# wave runs from wave 6, not before; when it falls, two splitlings climb out of its bones
# close by, so the wave is not cleared until they fall too; splitlings do not split again.
#   godot --headless --path . -s tests/test_splitter.gd
const Waves = preload("res://world/waves.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var early := 0
	var late := 0
	for i in 40:
		early += Waves.lineup(5, rng).count("splitter")
		late += Waves.lineup(9, rng).count("splitter")
	check("no splitters before wave 6", early == 0, str(early))
	check("...some from then on", late > 0, str(late))
	check("a splitter is a kind with a word, splitting in two", SkeletonKinds.KINDS["splitter"].get("splits", 0) == 2 and SkeletonKinds.KINDS["splitter"].has("word") and not SkeletonKinds.KINDS["splitling"].has("splits"))

	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var waves = scene.get_node("Waves")
	var mage: Node3D = scene.get_node("Player")
	waves.intro_left = 0.0
	waves.drop_chance = 0.0
	await frames(5)
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	waves.state = "fighting"
	var at: Vector3 = mage.global_position + Vector3(0, 0, -8)
	var splitter: Node = waves._spawn("splitter", Vector2(at.x, at.z))
	await frames(5)
	splitter.hurt(99)
	await frames(5)
	var lings: Array = waves.alive.filter(func(s): return is_instance_valid(s) and s.kind == "splitling")
	check("when it falls, two splitlings climb out", lings.size() == 2, str(lings.size()))
	check("...close to where it fell", lings.all(func(s): return Vector2(s.global_position.x - at.x, s.global_position.z - at.z).length() < Waves.SPLIT_SPREAD + 0.6))
	check("...so the wave is not cleared yet", waves.state == "fighting")
	for s in lings:
		s.hurt(99)
	await frames(5)
	check("splitlings do not split again", waves.alive.filter(func(s): return is_instance_valid(s) and s.kind == "splitling").is_empty(), str(waves.alive.size()))
	scene.queue_free()
	await frames(5)
	print("splitter: %d failures" % failures)
	quit(1 if failures > 0 else 0)
