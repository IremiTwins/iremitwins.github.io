extends SceneTree
# Checks the Bone King's rise and fall as events (creatures/king_events.gd, run 97): when a
# wave brings the King, a burst in gold and a column of gold light stand where it came up and
# big gold words say it rises; when it falls, the same where it fell and words that say so.
# Only the King: other skeletons come and go quietly. Nothing in it hurts anything.
#   godot --headless --path . -s tests/test_king.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func columns(world: Node) -> Array:
	return world.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is CylinderMesh and is_equal_approx(c.mesh.height, KingEvents.COLUMN_HEIGHT))
func gold_bursts(world: Node) -> Array:
	return world.get_children().filter(func(c): return c.get("element") != null and c.get("tint") == KingEvents.GOLD)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var waves = scene.get_node("Waves")
	var mage = scene.get_node("Player")
	waves.drop_chance = 0.0
	waves.intro_left = 0.0
	waves.start_wave()   # wave 1: no King
	await frames(2)
	check("an ordinary wave brings no column and no words", columns(scene).is_empty() and mage.beat_pop["text"] != KingEvents.RISE_WORDS)
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	waves.wave = Waves.BOSS_EVERY - 1
	var health_before: int = mage.health
	waves.start_wave()
	await frames(2)
	var king: Node3D = waves.boss
	check("the King's wave brings the King", is_instance_valid(king))
	var column: Array = columns(scene)
	check("a column of gold light stands where it came up", column.size() == 1 and Vector2(column[0].global_position.x, column[0].global_position.z).distance_to(Vector2(king.global_position.x, king.global_position.z)) < 1.0, str(column.size()))
	check("a burst in gold where it came up", gold_bursts(scene).size() == 1)
	check("big gold words say it rises", mage.beat_pop["text"] == KingEvents.RISE_WORDS and mage.beat_pop["color"] == KingEvents.GOLD)
	await get_tree_timer(KingEvents.COLUMN_TIME + 0.3)
	check("the column fades and goes", columns(scene).is_empty())
	check("the rise hurts no one", mage.health == health_before)
	var where := king.global_position
	king.get_node("Status").hurt(9999)
	await frames(3)
	column = columns(scene)
	check("when it falls, a column where it fell", column.size() == 1 and Vector2(column[0].global_position.x, column[0].global_position.z).distance_to(Vector2(where.x, where.z)) < 1.5, str(column.size()))
	check("...a gold burst", gold_bursts(scene).size() >= 1)
	check("...and words that say so", mage.beat_pop["text"] == KingEvents.FALL_WORDS)
	var minion = waves.alive.filter(func(s): return s != king)[0]
	minion.get_node("Status").hurt(9999)
	await frames(3)
	check("an ordinary skeleton falls quietly", mage.beat_pop["text"] == KingEvents.FALL_WORDS and columns(scene).size() <= 1)
	print("FAILURES: ", failures)
	quit(failures)

func get_tree_timer(seconds: float) -> void:
	await create_timer(seconds).timeout
