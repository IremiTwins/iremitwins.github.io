extends SceneTree
# Checks the title screen's head turn (ui/head_turn.gd, run 256): on the menu the hero's
# skeleton has one, it aims toward the mouse (left of the hero turns left, right turns right,
# up tips up), never past TURN and TILT, eases there, and the head really turns toward that
# point; a level started from the menu has none.
#   godot --headless --path . -s tests/test_head_turn.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

## The head as drawn: a modifier's turn is not kept in the skeleton's poses, but a bone
## attachment follows it (the hat hangs from one on the head, player/hat_sway.gd).
func head_basis(skeleton: Skeleton3D) -> Basis:
	return (skeleton.get_node("HatOnHead") as Node3D).global_basis.orthonormalized()

func _initialize() -> void:
	Spellbook.use_saves = false
	Settings.hero = "mage"
	Game.mode = ""
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var player: Node3D = scene.get_node("Player")
	var skeleton: Skeleton3D = player.get_node("Visual").find_child("Skeleton3D", true, false)
	var turn: HeadTurn = skeleton.get_node_or_null("HeadTurn")
	check("on the menu the hero's head can turn", turn != null)
	if turn == null:
		quit(1)
		return
	turn.follow_mouse = false
	var cam := root.get_camera_3d()
	var view := root.get_visible_rect().size
	var head: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(HeadTurn.BONE)).origin
	var on_screen := cam.unproject_position(head)
	turn.aim_at(cam, Vector2(4.0, on_screen.y))
	var left := turn.target
	turn.aim_at(cam, Vector2(view.x - 4.0, on_screen.y))
	var right := turn.target
	turn.aim_at(cam, Vector2(on_screen.x, 4.0))
	var up := turn.target
	check("the mouse left of the hero and right of it turn the head opposite ways", left.x * right.x < 0.0, "%s / %s" % [left, right])
	check("...never past TURN", absf(left.x) <= HeadTurn.TURN and absf(right.x) <= HeadTurn.TURN)
	check("the mouse above tips it up, no further than TILT", up.y > 0.0 and up.y <= HeadTurn.TILT, str(up))
	# Ease to straight ahead, then to the far left, and see the head turn toward that point.
	turn.target = Vector2.ZERO
	turn.yaw = 0.0
	turn.pitch = 0.0
	await frames(3)
	var before := head_basis(skeleton)
	var mouse := Vector2(view.x * 0.15, on_screen.y)
	turn.aim_at(cam, mouse)
	var goal := turn.target
	await frames(4)
	check("it eases, not jumps", absf(turn.yaw) > 0.0 and absf(turn.yaw) < absf(goal.x), "%.2f of %.2f" % [turn.yaw, goal.x])
	await frames(120)
	check("...and gets there", absf(turn.yaw - goal.x) < 1.0, "%.2f of %.2f" % [turn.yaw, goal.x])
	var after := head_basis(skeleton)
	var point := cam.project_position(mouse, cam.global_position.distance_to(head))
	var to := Vector3(point.x - head.x, 0.0, point.z - head.z).normalized()
	var was := Vector3(turn.facing.x, 0.0, turn.facing.z).normalized()
	var now := after * before.inverse() * was
	now = Vector3(now.x, 0.0, now.z).normalized()
	check("the head turns toward the mouse's point", now.angle_to(to) < was.angle_to(to) - deg_to_rad(5.0), "%.1f vs %.1f deg" % [rad_to_deg(now.angle_to(to)), rad_to_deg(was.angle_to(to))])
	# A level, started from the menu, has none.
	scene.queue_free()
	await frames(2)
	Game.mode = "sandbox"
	var level: Node = load("res://forest.tscn").instantiate()
	root.add_child(level)
	await frames(10)
	var sk2: Skeleton3D = level.get_node("Player/Visual").find_child("Skeleton3D", true, false)
	check("in play the head does not follow the mouse", sk2.get_node_or_null("HeadTurn") == null)
	Game.mode = ""
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
