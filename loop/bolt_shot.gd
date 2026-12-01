extends SceneTree
# Bolt pictures: fires a bolt of fire, frost and lightning from the mage in slow motion and
# captures each just after it leaves the staff (loop/shot.sh grabs frames too late for that).
#   xvfb-run -a -s "-screen 0 1280x720x24" ~/godot/godot --path . --resolution 1280x720 \
#     --rendering-driver opengl3 --audio-driver Dummy -s loop/bolt_shot.gd -- <name> [side] [clear]
# Pictures land in loop/shots/<name>_<essence>.png. With `side`, each bolt is let fly about
# SIDE_FLOWN metres, the world paused, and pictured from a camera beside its path (head size,
# tail and trail length read best from there). With `clear`, the skeletons are taken away first.
const SIDE_FLOWN := 0.28    # seconds of flight before the side picture (about 4.5 m at 16 m/s)
const SIDE_OFF := 4.0       # metres to the side of the path the camera stands

func _initialize():
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	for i in 20: await process_frame
	var p = get_first_node_in_group("player")
	var arg := OS.get_cmdline_user_args()
	var essences := ["fire", "frost", "lightning"]
	var tag: String = arg[0] if arg.size() > 0 else "bolt"
	var side := arg.has("side")
	if arg.has("clear"):   # run 214: no skeletons in the way, so every bolt flies its full path
		for c in get_nodes_in_group("creature"):
			if c != p:
				c.queue_free()
		await process_frame
	for k in essences.size():
		var tree = Seal.to_tree(Seal.recipe({essences[k]: 1, "arrows": [0.0]}))
		if side:
			p.spell_caster.cast(tree)
			await create_timer(SIDE_FLOWN).timeout
			var flying: Array = scene.find_children("*", "Area3D", true, false).filter(func(b): return b.get("target") != null and b.get("shooter") != null)
			if flying.is_empty():   # it landed already (or never flies): nothing to picture
				print("SHOT none for ", essences[k])
				continue
			var bolt: Node3D = flying.back()
			paused = true
			var way: Vector3 = (bolt.target - bolt.global_position).normalized()
			var across := way.cross(Vector3.UP).normalized()
			var cam := Camera3D.new()
			scene.add_child(cam)
			cam.global_position = bolt.global_position + across * SIDE_OFF + Vector3.UP * 0.6 - way * 1.0
			cam.look_at(bolt.global_position - way * 1.0)
			cam.make_current()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://loop/shots/%s_%s.png" % [tag, essences[k]])
			print("SHOT ", tag, "_", essences[k])
			cam.queue_free()
			paused = false
			for f in 40: await process_frame
			continue
		Engine.time_scale = 0.03
		p.spell_caster.cast(tree)
		for f in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://loop/shots/%s_%s.png" % [tag, essences[k]])
		Engine.time_scale = 1.0
		for f in 30: await process_frame
	quit()
