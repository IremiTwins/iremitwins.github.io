extends SceneTree
# Checks the camera (run 108): tree trunks stop it (they are on the layer its spring arm looks
# for, so it no longer passes into a tree); the view widens a little while running and settles
# back after; a big seal leaving kicks it, a small one does not.
#   godot --headless --path . -s tests/test_camera.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var p = scene.get_node("Player")
	var trunks: StaticBody3D = scene.find_child("Trunks", true, false)
	check("tree trunks are on the layer the camera stops at", trunks != null and trunks.collision_layer & p.spring_arm.collision_mask != 0)
	var trunk: CollisionShape3D = trunks.get_child(0)
	var middle: Vector3 = trunks.global_transform * trunk.position
	var ray := PhysicsRayQueryParameters3D.create(middle + Vector3(-3, 0, 0), middle + Vector3(3, 0, 0), p.spring_arm.collision_mask)
	check("...so a line from the mage to the camera through a trunk is stopped by it", not p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty())
	# Running widens the view; stopping lets it settle back.
	Input.action_press("run")
	p.velocity = Vector3(p.run_speed, 0, 0)
	for i in 60:
		p._process(1.0 / 60.0)
	var wide: float = p.camera.fov
	Input.action_release("run")
	p.velocity = Vector3.ZERO
	for i in 120:
		p._process(1.0 / 60.0)
	check("running widens the view a little", wide > p.BASE_FOV + p.RUN_FOV * 0.6 and wide <= p.BASE_FOV + p.RUN_FOV + 0.01, str(wide))
	check("...and it settles back after", absf(p.camera.fov - p.BASE_FOV) < 0.3, str(p.camera.fov))
	# Run 112: the camera's height eases after the mage's (a jump lifts it a little late), never
	# more than FOLLOW_MOST behind, and settles back on them; sideways it is fixed.
	var rest: float = p.camera_pivot.position.y
	p.global_position.y += 1.0
	p._process(1.0 / 60.0)
	var lagging: float = p.camera_pivot.global_position.y - p.global_position.y
	check("after the mage rises, the camera follows a moment late", lagging < rest - 0.05 and lagging >= rest - p.FOLLOW_MOST - 0.01, "%.2f (rest %.2f)" % [lagging, rest])
	for i in 90:
		p._process(1.0 / 60.0)
	check("...and settles back on them", absf(p.camera_pivot.position.y - rest) < 0.02, str(p.camera_pivot.position.y))
	check("...the camera's sideways place never moves", is_zero_approx(p.camera_pivot.position.x) and is_zero_approx(p.camera_pivot.position.z))
	p.global_position.y -= 1.0
	for i in 90:
		p._process(1.0 / 60.0)
	# A big seal leaving kicks the camera; a small one does not.
	var book: Spellbook = p.spellbook
	book.unlimited = true
	for slot in [0, 4]:
		book.active = slot
		p.shaker.amount = 0.0
		p._cooldown = 0.0
		p._casting = false
		var big: bool = book.chosen()["cost"] >= CameraShake.BIG_CAST
		p.try_cast()
		var kicked := 0.0
		for i in 240:
			await physics_frame
			kicked = maxf(kicked, p.shaker.amount)
			if p._fired:
				break
		await physics_frame
		kicked = maxf(kicked, p.shaker.amount)
		check("slot %d (%d mana): %s" % [slot + 1, book.chosen()["cost"], "a big seal kicks the camera" if big else "a small one does not"], (kicked > 0.0) == big, str(kicked))
	print("FAILURES: ", failures)
	quit(failures)
