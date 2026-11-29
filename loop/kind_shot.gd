extends SceneTree
# Pictures one kind of skeleton up close: a wave run, the kind set down a few metres in front
# of the mage, facing it, and pictured from the mage's camera and from beside it.
#   xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --audio-driver Dummy -s loop/kind_shot.gd -- <kind> [<cast element>]
# With an element, a burst of it is set off just in front of the skeleton (to see a block).
# Pictures land in loop/shots/kind_<kind>_<n>.png.
func _initialize():
	Spellbook.use_saves = false
	Game.mode = "waves"
	var args := OS.get_cmdline_user_args()
	var kind: String = args[0] if args.size() > 0 else "minion"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await create_timer(2.5).timeout
	var waves = scene.get_node("Waves")
	var mage: Node3D = scene.get_node("Player")
	waves.intro_left = 0.0
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	var ahead: Vector3 = -mage.camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var at: Vector3 = mage.global_position + ahead * 4.5 + mage.camera.global_basis.x * 1.2
	var s: Node3D = waves._spawn(kind, Vector2(at.x, at.z))
	s.walk_speed = 0.0
	await create_timer(1.6).timeout   # it climbs out of the ground
	s.visual.rotation.y = atan2(-(mage.global_position - s.global_position).x, -(mage.global_position - s.global_position).z)
	await create_timer(0.2).timeout
	await _picture(kind, 0)
	if args.size() > 1:
		var front: Vector3 = s.global_position + (mage.global_position - s.global_position).normalized() * 1.6
		Elements.infuse(mage, args[1], front + Vector3.UP * 0.3, 1.5)
		await create_timer(0.15).timeout
		await _picture(kind, 1)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.global_position = s.global_position + mage.camera.global_basis.x * 3.2 + Vector3.UP * 1.6
	cam.look_at(s.global_position + Vector3.UP * 1.0)
	cam.make_current()
	await create_timer(0.1).timeout
	await _picture(kind, 2)
	quit(0)

func _picture(kind: String, n: int) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://loop/shots/kind_%s_%d.png" % [kind, n])
	print("SHOT kind_%s_%d" % [kind, n])
