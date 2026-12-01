extends SceneTree
# Checks the end-of-run screen: a wave run counts skeletons felled, seals cast and blends
# cast; the screen shows them under the headline, says when it is a new best, and Enter
# starts again.
#   godot --headless --path . -s tests/test_tally.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Settings.seen = []
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var waves = get_first_node_in_group("waves")
	var overlay = scene.get_node("Overlay/Screen")
	check("the very first wave run shows the three-line intro, with a longer pause", waves.intro_left > 0.0 and waves.break_left > Waves.FIRST_BREAK and Waves.INTRO.size() == 3, "%.1f" % waves.break_left)
	var widest_intro := 0.0
	for line in Waves.INTRO:
		widest_intro = maxf(widest_intro, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x)
	check("...each line fits the 1280 wide screen", widest_intro < 1200.0, "%.0f" % widest_intro)
	check("...and it is remembered, so a second run does not show it", not Settings.first_time("waves_intro"))
	check("a wave run starts with nothing counted", waves.tally["felled"] == 0 and waves.tally["cast"] == 0 and waves.tally["blends"].is_empty())
	waves.count_cast(Seal.to_tree(Seal.recipe({"fire": 1, "arrows": [0.0]})))
	waves.count_cast(Seal.to_tree(Seal.recipe({"fire": 1, "water": 1, "arrows": [0.0]})))
	waves.count_cast(Seal.to_tree(Seal.recipe({"fire": 1, "water": 1})))
	check("casts are counted", waves.tally["cast"] == 3)
	check("...and each blend once", waves.tally["blends"] == ["steam"], str(waves.tally["blends"]))
	var sk := Node3D.new()   # stands in for a skeleton: a fall may drop a fragment where it was
	root.add_child(sk)
	waves.alive.append(sk)
	waves._on_skeleton_fell(sk)
	sk.free()
	check("a fallen skeleton is counted", waves.tally["felled"] == 1)
	# A fall may leave a fragment; force one so that path is always run here.
	var sk2 := Node3D.new()
	root.add_child(sk2)
	waves.alive.append(sk2)
	var world: Node = waves.get_parent()
	var count_fragments := func() -> int: return world.get_children().filter(func(c): return c is Fragment).size()
	var before_f: int = count_fragments.call()
	for t in 40:   # at the drop chance, some of 40 falls leave one
		waves.alive.append(sk2)
		waves._on_skeleton_fell(sk2)
	sk2.free()
	waves.tally["felled"] = 1
	check("falls in a run sometimes leave fragments, without error", count_fragments.call() > before_f)
	check("no hit yet: no best-hit line", waves.tally_lines().size() == 2)
	# Run 187: the run's best moment, its biggest single hit and the seal last cast before it.
	waves.count_cast(Seal.to_tree(Seal.recipe({"fire": 1, "water": 1, "arrows": [0.0]})), "Steam bolt")
	waves.tally["cast"] -= 1
	waves.note_hit(2)
	waves.note_hit(5)
	waves.count_cast(Seal.to_tree(Seal.recipe({"fire": 1, "arrows": [0.0]})), "Fire bolt")
	waves.tally["cast"] -= 1
	waves.note_hit(3)
	check("the biggest hit is kept, with the seal that dealt it", waves.tally["best_hit"] == 5 and waves.tally["best_seal"] == "Steam bolt", str(waves.tally))
	var target: Node = waves._spawn("minion", Vector2(30.0, 30.0))
	await frames(2)
	target.hurt(8)
	check("...a skeleton really hurt counts", waves.tally["best_hit"] == 8 and waves.tally["best_seal"] == "Fire bolt", str(waves.tally))
	waves.tally["felled"] = 1   # it fell, too
	var lines: Array = waves.tally_lines()
	check("the tally says all three, and the best hit", lines.size() == 3 and lines[0].contains("1") and lines[0].contains("3") and lines[1].contains("steam")
		and lines[2] == "Biggest hit: 8, from Fire bolt", str(lines))
	Game.best_wave = 2
	waves.wave = 4
	waves._on_mage_died()
	check("the mage falling shows the end screen with the tally", overlay.screen == "fallen" and overlay._lines == lines)
	check("...and says it is a new best", overlay._headline.contains("new best"))
	var font := ThemeDB.fallback_font
	var widest := 0.0
	for line in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, OverlayCards.LINE_SIZE).x)
	check("the tally fits across the screen", widest < 1200.0)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	overlay._input(key)
	check("Enter starts again", Game.mode == "waves" and overlay.screen == "")
	await frames(5)
	print("tally: %d failures" % failures)
	quit(1 if failures > 0 else 0)
