extends SceneTree
# Checks what the fight does while the seal board is open (sigil/board_pause.gd, run 191): by
# default it pauses; slowed (as SLOW_MOTION above 0 would), in a wave run the world goes on at
# that speed with the mage stilled, and shutting the board puts both back, also across a
# hit-stop; the mage falling with the board open shuts it before the end-of-run screen.
#   godot --headless --path . -s tests/test_board_pause.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var mage: Node = scene.get_node("Player")
	var board: Node = get_first_node_in_group("inscription")
	var waves: Node = scene.get_node("Waves")
	waves.intro_left = 0.0
	check("by default the board pauses the fight", BoardPause.SLOW_MOTION == 0.0 and not BoardPause.slows())
	board.open(mage.spellbook, 0)
	check("...open, the world is paused and keeps its speed", paused and Engine.time_scale == 1.0)
	board._close(false)
	check("...shut, it runs again", not paused and board.visible == false)

	board.open(mage.spellbook, 0, 0.2)
	check("slowed: the world runs on, at that speed", not paused and is_equal_approx(Engine.time_scale, 0.2), str(Engine.time_scale))
	check("...and the mage stands still (switched off)", mage.process_mode == Node.PROCESS_MODE_DISABLED)
	HitStop.hit(self, true)
	check("...a hit-stop meanwhile slows it further", is_equal_approx(Engine.time_scale, 0.2 * HitStop.SCALE))
	board._close(false)
	await create_timer(HitStop.SECONDS + 0.1, true, false, true).timeout
	check("...shut during the stop, both are undone: full speed again", Engine.time_scale == 1.0 and not HitStop.stopping, str(Engine.time_scale))
	check("...and the mage moves again", mage.process_mode == Node.PROCESS_MODE_INHERIT)

	Game.mode = "sandbox"
	check("in the sandbox the board always pauses", not BoardPause.slows(0.2))
	Game.mode = "waves"

	board.open(mage.spellbook, 0, 0.2)
	mage._grace = 0.0
	mage.hurt(mage.health)
	await frames(2)
	var overlay: Node = scene.get_node("Overlay/Screen")
	check("the mage falling with the board open shuts the board first", not board.visible and Engine.time_scale == 1.0 and mage.process_mode == Node.PROCESS_MODE_INHERIT)
	check("...and the end-of-run screen comes up", overlay.screen == "fallen", overlay.screen)
	Engine.time_scale = 1.0
	paused = false
	print("board_pause: %d failures" % failures)
	quit(1 if failures > 0 else 0)
