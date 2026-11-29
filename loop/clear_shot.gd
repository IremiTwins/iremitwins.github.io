extends SceneTree
# Pictures the end of a wave (world/waves.gd): a wave run's first wave started at once, every
# skeleton in it struck down, then pictures as the "wave cleared" words show and as the cards
# come up. Run under xvfb, like loop/shot.sh:
#   xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --audio-driver Dummy -s loop/clear_shot.gd
# Pictures land in loop/shots/cleared_<n>.png.
const AT := [0.15, 0.6, 5.0]   # seconds after the last one falls (software frames run slow: the cards need about 4)

func _initialize():
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await create_timer(2.5).timeout
	var waves = scene.get_node("Waves")
	waves.intro_left = 0.0
	waves.drop_chance = 0.0
	if waves.state != "fighting":
		waves.start_wave()
	await create_timer(0.5).timeout
	for s in waves.alive.duplicate():
		s.get_node("Status").hurt(99)
	var t0 := Time.get_ticks_msec()
	for n in AT.size():
		while (Time.get_ticks_msec() - t0) / 1000.0 < AT[n]:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://loop/shots/cleared_%d.png" % n)
		print("SHOT cleared_%d" % n)
	quit(0)
