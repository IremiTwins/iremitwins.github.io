extends SceneTree
# Pictures a line-up of skeleton kinds at fighting distance (9 to 14 m) in front of the mage, all
# facing it, in a wave run: how the kinds read from where you fight them (eyes, tints, effects).
#   xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --audio-driver Dummy -s loop/crowd_shot.gd -- [<kind>,<kind>...] [<name>]
# Default kinds: minion, ember, frost, hexer, stalker, burster, caller, shield, brute.
# Pictures land in loop/shots/<name>_<n>.png (name: crowd): 0 is from the mage's camera, 1 the
# same with the HUD hidden and the crowd twice as far (18 to 28 m).
func _initialize():
	Spellbook.use_saves = false
	Game.mode = "waves"
	var args := OS.get_cmdline_user_args()
	var kinds: Array = (args[0] if args.size() > 0 else "minion,ember,frost,hexer,stalker,burster,caller,shield,brute").split(",")
	var name: String = args[1] if args.size() > 1 else "crowd"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await create_timer(2.5).timeout
	var waves = scene.get_node("Waves")
	var mage: Node3D = scene.get_node("Player")
	waves.intro_left = 0.0
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	var crowd := []
	for far in [1.0, 2.0]:
		for s in crowd:
			s.queue_free()
		crowd.clear()
		await create_timer(0.1).timeout
		var ahead: Vector3 = -mage.camera.global_basis.z
		ahead.y = 0.0
		ahead = ahead.normalized()
		var right: Vector3 = mage.camera.global_basis.x
		for i in kinds.size():
			var across: float = (i - (kinds.size() - 1) / 2.0) * 1.9 * far
			var at: Vector3 = mage.global_position + ahead * (9.0 + 5.0 * absf(across) / maxf(kinds.size() * 0.95 * far, 1.0)) * far + right * across
			var s: Node3D = waves._spawn(kinds[i], Vector2(at.x, at.z))
			s.walk_speed = 0.0
			crowd.append(s)
		await create_timer(1.6).timeout   # they climb out of the ground
		for s in crowd:
			var to_mage: Vector3 = mage.global_position - s.global_position
			s.visual.rotation.y = atan2(-to_mage.x, -to_mage.z)
		var hud := scene.get_node_or_null("HUD")
		if hud != null:
			hud.visible = far == 1.0
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		var n := 0 if far == 1.0 else 1
		root.get_texture().get_image().save_png("res://loop/shots/%s_%d.png" % [name, n])
		print("SHOT %s_%d" % [name, n])
	quit(0)
