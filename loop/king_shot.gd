extends SceneTree
# Pictures the Bone King's rise, its slam's warning ring and its fall (creatures/king_events.gd,
# creatures/skeleton_attack.gd): a wave run is moved on to wave 5, the camera turned to where
# the King comes up, pictures taken as it rises; then it is set down beside the mage and made
# to slam (pictures through the wind-up); then it is struck down and pictured as it falls. Run under xvfb, like loop/shot.sh:
#   xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --audio-driver Dummy -s loop/king_shot.gd
# Pictures land in loop/shots/king_<n>.png.
const RISE_AT := [0.12, 0.45, 1.0]   # seconds after it rises
const FALL_AT := [0.12, 0.45, 1.0]   # seconds after it falls
const SLAM_AT := [0.15, 0.6, 1.0]    # seconds into the slam's wind-up (the King's is 1.1 s)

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
	# The slam: the King set down 6 m ahead of where the mage looks, just out of reach.
	var side: Vector3 = -mage.camera.global_basis.z
	side.y = 0.0
	king.global_position = mage.global_position + side.normalized() * 6.0 + mage.camera.global_basis.x * 1.5   # just out of its reach, as when it slams in play
	king.walk_speed = 0.0
	await create_timer(0.3).timeout
	king.attack.start()
	t0 = Time.get_ticks_msec()
	for at in SLAM_AT:
		while (Time.get_ticks_msec() - t0) / 1000.0 < at:
			await process_frame
		await _picture(n)
		n += 1
	await create_timer(0.8).timeout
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
