extends SceneTree
# Casting-ring pictures: starts a cast in slow motion, hits each beat dead on with the cast
# button ("perfect") and captures the ring just after each hit, so a run can look at what a
# hit beat and a flawless cast look like (loop/shot.sh cannot time a press to a beat).
#   xvfb-run -a -s "-screen 0 1280x720x24" ~/godot/godot --path . --resolution 1280x720 \
#     --rendering-driver opengl3 --audio-driver Dummy -s loop/ring_shot.gd -- <name> [slot]
# Pictures land in loop/shots/<name>_<beat>_<n>.png (n = 0, 1, 2: just after, a little
# later, later still), and <name>_<beat>_a.png just before the hit, while the bright point
# comes up to the gem. The slot (1 to 5, default 2) should have two or more beats.
# A third argument is a spoken line the mage says as the cast starts (to picture both at once).
const AFTER := [0.03, 0.09, 0.17]   ## seconds of game time after a hit at which to capture
const BEFORE := 0.12                ## seconds of game time before a beat for the "approaching" picture

func _initialize():
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	for i in 30: await process_frame
	var arg := OS.get_cmdline_user_args()
	var tag: String = arg[0] if arg.size() > 0 else "ring"
	var p = get_first_node_in_group("player")
	p.spellbook.unlimited = true
	p.spellbook.active = (int(arg[1]) if arg.size() > 1 else 2) - 1
	Engine.time_scale = 0.2
	if arg.size() > 2:
		p.say(arg[2], 30.0)
	if not p.try_cast():
		print("SHOT could not cast")
		quit(1)
		return
	print("SHOT beats: %d, cast %.2f s" % [p.beats.list.size(), p._cast_length])
	for b in p.beats.list.size():
		while p._cast_time < p.beats.list[b]["at"] - BEFORE:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://loop/shots/%s_%d_a.png" % [tag, b])
		print("SHOT %s_%d_a.png  approaching" % [tag, b])
		while p._cast_time < p.beats.list[b]["at"]:
			await process_frame
		p._beat_press("perfect")
		var hit_at: float = p._cast_time
		for n in AFTER.size():
			while p._cast_time < hit_at + AFTER[n] and p.cast_view().size() > 0:
				await process_frame
			await RenderingServer.frame_post_draw
			var path := "res://loop/shots/%s_%d_%d.png" % [tag, b, n]
			root.get_texture().get_image().save_png(path)
			print("SHOT %s  beat %s" % [path, p.beats.list[b]["state"]])
	Engine.time_scale = 1.0
	quit()
