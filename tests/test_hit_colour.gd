extends SceneTree
# Checks hits show what hit them: a spell's hit flashes the creature in its element's colour
# (made vivid) and flings a few bits of that colour; a hit with no element (a burster's
# blast) flashes the usual red.
#   godot --headless --path . -s tests/test_hit_colour.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var sparks: Array = []
func _on_child(node: Node) -> void:
	if node is CPUParticles3D:
		sparks.append(node)
func hue_gap(a: Color, b: Color) -> float:
	var d := absf(a.h - b.h)
	return minf(d, 1.0 - d)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	world.child_entered_tree.connect(_on_child)
	var s = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	var status: Status = s.status
	status.hit_tint = Elements.INFO["frost"]["color"]
	check("a pale element's hit colour is made vivid", status.hit_color().s >= Status.HIT_SATURATION - 0.01, str(status.hit_color()))
	status.hit_tint = Color(0, 0, 0, 0)
	# Lightning on it: a zap.
	sparks.clear()
	Elements.infuse(player, "lightning", s.global_position + Vector3.UP * 0.5, 1.5)
	await frames(1)
	var shown: Color = status._flash.albedo_color
	var lightning: Color = Elements.INFO["lightning"]["color"]
	check("a lightning hit flashes its colour, not red", hue_gap(shown, lightning) < 0.06 and hue_gap(shown, Status.FLASH_COLOR) > 0.06,
		"%s vs %s" % [shown, lightning])
	check("...and flings bits", not sparks.is_empty(), str(sparks.size()))
	# Run 199: the hit's number is in that colour too.
	var numbers: Array = world.get_children().filter(func(c): return c is Label3D and c.text.is_valid_int())
	check("...and its number is in that colour", not numbers.is_empty() and hue_gap(numbers[-1].modulate, lightning) < 0.08,
		str(numbers.map(func(n): return n.modulate)))
	check("...that free themselves", sparks.is_empty() or is_instance_valid(sparks[0]))
	await create_timer(SkeletonLook.SPARK_TIME + 0.5, false).timeout
	check("...soon after", sparks.all(func(b): return not is_instance_valid(b)))
	check("the colour is used up by the flash", status.hit_tint.a == 0.0)
	# A hit with nothing named: red.
	await create_timer(Status.FLASH_TIME + 0.1, false).timeout
	status.hurt(1)
	await frames(1)
	check("a hit with no element flashes red", hue_gap(status._flash.albedo_color, Status.FLASH_COLOR) < 0.02)
	var plain: Label3D = SkeletonLook.damage_number(world, Vector3.ZERO, 1)
	check("...and a number with no colour given stays yellow", plain.modulate.is_equal_approx(Color(1.0, 0.9, 0.35)))
	scene.queue_free()
	await frames(5)
	print("hit_colour: %d failures" % failures)
	quit(1 if failures > 0 else 0)
