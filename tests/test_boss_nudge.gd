extends SceneTree
# Checks the camera's nudge toward a rising boss (player/mage_camera.gd, run 264): it turns part
# way toward the point (NUDGE_SHARE, never past NUDGE_MOST), the right way, eased over
# NUDGE_TIME, and adds to the mouse rather than holding the camera; with the Screen shake
# setting off there is none; a boss rising starts it.
#   godot --headless --path . -s tests/test_boss_nudge.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func facing_angle_to(p: Node3D, point: Vector3) -> float:
	var look: Vector3 = -p.camera_pivot.global_basis.z
	var to := point - p.global_position
	return rad_to_deg(Vector2(look.x, look.z).angle_to(Vector2(to.x, to.z)))

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var p = get_first_node_in_group("player")
	var view: MageCamera = p.view
	var right: Vector3 = p.global_position + p.camera_pivot.global_basis.x * 10.0   # 90 degrees to the right
	var before := absf(facing_angle_to(p, right))
	var yaw: float = p.camera_pivot.rotation.y
	view.nudge_toward(right)
	check("a point 90 degrees off turns the camera no more than NUDGE_MOST", absf(view.nudge_turn) <= MageCamera.NUDGE_MOST + 0.01 and absf(view.nudge_turn) > 10.0, str(view.nudge_turn))
	await frames(2)
	var early: float = absf(rad_to_deg(p.camera_pivot.rotation.y - yaw))
	check("it eases in, not a jump", early < absf(view.nudge_turn) * 0.6, "%.1f of %.1f" % [early, view.nudge_turn])
	await create_timer(MageCamera.NUDGE_TIME + 0.2).timeout
	var turned := rad_to_deg(p.camera_pivot.rotation.y - yaw)
	check("...and turns all of it", absf(absf(turned) - absf(view.nudge_turn)) < 0.5, "%.1f vs %.1f" % [turned, view.nudge_turn])
	check("...toward the point", absf(facing_angle_to(p, right)) < before - 10.0, "%.1f then %.1f" % [before, absf(facing_angle_to(p, right))])
	# It adds to the mouse: a turn of the pivot during the nudge stays.
	yaw = p.camera_pivot.rotation.y
	view.nudge_toward(p.global_position - p.camera_pivot.global_basis.x * 10.0)   # now to the left
	await frames(1)
	p.camera_pivot.rotation.y += deg_to_rad(5.0)   # the mouse turns it 5 degrees meanwhile
	await create_timer(MageCamera.NUDGE_TIME + 0.2).timeout
	check("the mouse still turns it during a nudge (the two add up)", absf(rad_to_deg(p.camera_pivot.rotation.y - yaw) - (view.nudge_turn + 5.0)) < 0.6, "%.1f vs %.1f" % [rad_to_deg(p.camera_pivot.rotation.y - yaw), view.nudge_turn + 5.0])
	check("left and right turn opposite ways", view.nudge_turn * turned < 0.0)
	# Screen shake off: none.
	var shake := Settings.shake
	Settings.shake = 0.0
	view.nudge_age = 99.0
	view.nudge_toward(right)
	check("with Screen shake off there is no nudge", view.nudge_age >= MageCamera.NUDGE_TIME)
	Settings.shake = shake
	# A boss rising starts one.
	view.nudge_age = 99.0
	KingEvents.rise(p.get_parent(), p.global_position + p.camera_pivot.global_basis.x * 8.0, p)
	check("a boss rising nudges the camera toward it", view.nudge_age < MageCamera.NUDGE_TIME)
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
