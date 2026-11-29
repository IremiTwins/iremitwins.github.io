extends SceneTree
# Bolt pictures: fires a bolt of fire, frost and lightning from the mage in slow motion and
# captures each just after it leaves the staff (loop/shot.sh grabs frames too late for that).
#   xvfb-run -a -s "-screen 0 1280x720x24" ~/godot/godot --path . --resolution 1280x720 \
#     --rendering-driver opengl3 --audio-driver Dummy -s loop/bolt_shot.gd -- <name>
# Pictures land in loop/shots/<name>_<essence>.png.
func _initialize():
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	for i in 20: await process_frame
	var p = get_first_node_in_group("player")
	var arg := OS.get_cmdline_user_args()
	var essences := ["fire", "frost", "lightning"]
	var tag: String = arg[0] if arg.size() > 0 else "bolt"
	for k in essences.size():
		var tree = Seal.to_tree(Seal.recipe({essences[k]: 1, "arrows": [0.0]}))
		Engine.time_scale = 0.03
		p.spell_caster.cast(tree)
		for f in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://loop/shots/%s_%s.png" % [tag, essences[k]])
		Engine.time_scale = 1.0
		for f in 30: await process_frame
	quit()
