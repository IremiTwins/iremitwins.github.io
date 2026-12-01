extends SceneTree
# Checks the wave-cleared sweep (ui/hud_cleared.gd, run 201): clearing a wave tells the HUD,
# which starts the sweep; it lasts TIME and is soft enough to keep the screen readable.
#   godot --headless --path . -s tests/test_hud_cleared.gd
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
	var hud: Node = get_first_node_in_group("hud")
	check("at first no sweep is showing", hud._cleared_age >= HudCleared.TIME)
	call_group("hud", "wave_cleared")
	check("a wave cleared starts the sweep", hud._cleared_age < 0.1)
	await create_timer(HudCleared.TIME + 0.2).timeout
	check("...and it is over after TIME", hud._cleared_age >= HudCleared.TIME, str(hud._cleared_age))
	check("the waves tell the HUD when one is cleared", FileAccess.get_file_as_string("res://world/waves.gd").contains("\"wave_cleared\""))
	check("soft enough to keep the screen readable", HudCleared.BAND_ALPHA <= 0.4 and HudCleared.SWEEP_ALPHA <= 0.7 and HudCleared.TIME <= 1.5)
	print("hud_cleared: %d failures" % failures)
	quit(1 if failures > 0 else 0)
