extends SceneTree
# Fall pictures: in a wave run, three skeletons (a brute, a hexer and a stalker, or the kinds
# named after <name>) stand in front of the mage
# and fall at once; pictures as they come apart and their bones (and headgear) settle.
#   xvfb-run -a -s "-screen 0 1280x720x24" ~/godot/godot --path . --resolution 1280x720 \
#     --rendering-driver opengl3 --audio-driver Dummy -s loop/fall_shot.gd -- <name> [kinds...]
# Pictures land in loop/shots/<name>_<n>.png.
func _initialize():
	Settings.seen = ["waves_intro"]   # no first-run intro over the picture
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	for i in 20: await process_frame
	var tag: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "fall"
	var waves = get_first_node_in_group("waves")
	waves.state = "off"   # no wave of its own
	var p = get_first_node_in_group("player")
	var cam := root.get_camera_3d()
	var ahead := -cam.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3.UP)
	var made: Array = []
	var kinds: Array = OS.get_cmdline_user_args().slice(1) if OS.get_cmdline_user_args().size() > 1 else ["brute", "hexer", "stalker"]
	for k in kinds.size():
		var kind: String = kinds[k]
		var at: Vector3 = p.global_position + ahead * 4.0 + side * ((k - 1) * 1.8 + 2.5)
		var sk = waves._spawn(kind, Vector2(at.x, at.z))
		made.append(sk)
	p.health = 999   # they must not end the run before the picture
	for sk in made:
		sk.walk_speed = 0.0   # stand still for the picture
		sk.hostile = false
	await create_timer(2.5).timeout   # out of the ground and standing
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://loop/shots/%s_standing.png" % tag)
	for sk in made:
		sk.hurt(99)
	var n := 0
	for wait in [0.95, 0.35, 0.6]:   # seconds: coming apart, flying, settled
		await create_timer(wait).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://loop/shots/%s_%d.png" % [tag, n])
		n += 1
	quit()
