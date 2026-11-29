extends SceneTree
# Pictures the Bone King's rise and fall (creatures/king_events.gd): a wave run is moved on to
# wave 5, the camera turned to where the King comes up, pictures taken as it rises; then it is
# struck down and pictured as it falls. Run under xvfb, like loop/shot.sh:
#   xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --audio-driver Dummy -s loop/king_shot.gd
# Pictures land in loop/shots/king_<n>.png.
const RISE_AT := [0.12, 0.45, 1.0]   # seconds after it rises
const FALL_AT := [0.12, 0.45, 1.0]   # seconds after it falls

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await create_timer(3.0).timeout
	var waves = scene.get_node("Waves")
	var mage: Node3D = scene.get_node("Player")
	waves.intro_left = 0.0
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	waves.wave = 4
	waves.start_wave()
	var king: Node3D = waves.boss
	_face(mage, king.global_position)
	var n := 0
	var t0 := Time.get_ticks_msec()
	for at in RISE_AT:
		while (Time.get_ticks_msec() - t0) / 1000.0 < at:
			await process_frame
		await _picture(n)
		n += 1
	await create_timer(1.5).timeout
	_face(mage, king.global_position)
	var where := king.global_position
	king.get_node("Status").hurt(999)
	t0 = Time.get_ticks_msec()
	for at in FALL_AT:
		while (Time.get_ticks_msec() - t0) / 1000.0 < at:
			await process_frame
		await _picture(n)
		n += 1
	print("KING fell at ", where)
	quit(0)

func _face(mage: Node3D, point: Vector3) -> void:
	var to := point - mage.global_position
	mage.camera_pivot.rotation.y = atan2(-to.x, -to.z) + 0.3   # a little to the left of it, so the mage is not in the way

func _picture(n: int) -> void:
	await RenderingServer.frame_post_draw
	var path := "res://loop/shots/king_%d.png" % n
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
