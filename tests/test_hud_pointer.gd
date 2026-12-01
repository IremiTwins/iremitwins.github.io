extends SceneTree
# Checks the arrow to an off-screen seal fragment (run 244, ui/hud_pointer.gd): a point in view
# gets no arrow; one to the side gets an arrow at that side, MARGIN in from the edge; one behind
# the camera gets an arrow too; one past RANGE gets none.
#   godot --headless --path . -s tests/test_hud_pointer.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(0, 2, 0)
	cam.look_at(Vector3(0, 2, -10))
	var hud := Control.new()
	root.add_child(hud)
	hud.size = root.get_visible_rect().size
	await process_frame
	check("a fragment in view gets no arrow", HudPointer.aim(hud, cam, Vector3(0, 1, -8)).is_empty(), "%s %s" % [hud.size, cam.unproject_position(Vector3(0, 1, -8))])
	var right := HudPointer.aim(hud, cam, Vector3(30, 1, -4))
	check("one far to the right gets an arrow at the right edge, pointing right", not right.is_empty() and absf(right[0].x - (hud.size.x - HudPointer.MARGIN)) < 1.0 and right[1].x > 0.5, str(right))
	var behind := HudPointer.aim(hud, cam, Vector3(0, 1, 8))
	check("one behind gets an arrow too", not behind.is_empty() and Rect2(Vector2.ZERO, hud.size).has_point(behind[0]), str(behind))
	check("one past RANGE gets none", HudPointer.aim(hud, cam, Vector3(HudPointer.RANGE + 10, 1, 0)).is_empty())
	print("hud_pointer: %d failures" % failures)
	quit(1 if failures > 0 else 0)
