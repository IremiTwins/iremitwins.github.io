extends SceneTree
# Checks that a skeleton gets round something in its way (creatures/skeleton.gd,
# _around_obstacles, run 118): with a wall between it and the mage, it does not stand
# against the wall for good, but comes round and reaches the mage. Before, one could stand
# against a trunk far out and the wave could never end.
#   godot --headless --path . -s tests/test_detour.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var mage: Node3D = scene.get_node("Player")
	mage.max_health = 999
	mage.health = 999
	var waves = scene.get_node("Waves")
	waves.intro_left = 0.0
	waves.break_left = 999.0
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	# A wall 4 m wide, 3 m tall, 5 m in front of the mage, square across the line to a skeleton 10 m out.
	var land = scene.get_node("Land")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.0, 0.6)
	shape.shape = box
	wall.add_child(shape)
	scene.add_child(wall)
	var mid: Vector3 = mage.global_position + Vector3(0, 0, -5)
	wall.global_position = Vector3(mid.x, land.height(mid.x, mid.z) + 1.5, mid.z)
	var out: Vector3 = mage.global_position + Vector3(0, 0, -10)
	var s: Node = waves._spawn("minion", Vector2(out.x, out.z))
	s._stagger = 0.0
	var closest := INF
	for i in 60 * 8:
		await physics_frame
		closest = minf(closest, s.global_position.distance_to(mage.global_position))
	check("a skeleton with a wall in its way gets round it and reaches the mage", closest < 2.5, "closest %.1f m" % closest)
	print("FAILURES: ", failures)
	quit(failures)
