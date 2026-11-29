extends SceneTree
# Checks the grimoire (ui/grimoire.gd, run 93): a tile for each of the fifteen blends, each
# showing the two essences that make it; a blend ever cast in a wave run is named, the rest
# say what to cast; the tiles sit inside the panel, clear of each other; G or the button on
# the title opens it, and G, Esc or Back go back to the title.
#   godot --headless --path . -s tests/test_grimoire.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e

func _initialize() -> void:
	Spellbook.use_saves = false
	check("a tile for each of the fifteen blends", Grimoire.blends().size() == 15 and Grimoire.blends().size() == Elements.BLENDS.size())
	check("each tile's recipe is two different essences", Grimoire.blends().all(func(b): var r := Grimoire.recipe(b); return r.size() == 2 and r[0] != r[1] and r.all(func(e): return e in Seal.ESSENCES)))
	var inside := true
	var crossing: Array = []
	for i in Grimoire.blends().size():
		inside = inside and Settings.PANEL.encloses(Grimoire.tile_rect(i))
		for j in range(i + 1, Grimoire.blends().size()):
			if Grimoire.tile_rect(i).intersects(Grimoire.tile_rect(j)):
				crossing.append([i, j])
	check("the tiles sit inside the panel", inside)
	check("...and clear of each other", crossing.is_empty(), str(crossing))
	check("the hover line sits under the grid and above Back", Grimoire.tile_rect(14).end.y < Settings.PANEL.position.y + Grimoire.NOTE_Y - Grimoire.NOTE_SIZE
		and Settings.PANEL.position.y + Grimoire.NOTE_Y + 4.0 < Grimoire.back_rect().position.y)
	Records.blends = ["mud"]
	var mud := Grimoire.blends().find("mud")
	var steam := Grimoire.blends().find("steam")
	check("a found blend's line names it and says what it does", Grimoire.note(mud).begins_with("Mud:") and Grimoire.note(mud).contains(Elements.INFO["mud"]["note"]), Grimoire.note(mud))
	check("an unfound blend's line says what to cast", Grimoire.note(steam).contains("fire") and Grimoire.note(steam).contains("water") and not Grimoire.note(steam).contains("Steam"), Grimoire.note(steam))
	check("no line when the mouse is on no tile", Grimoire.note(-1) == "" and Grimoire.tile_at(Vector2(5, 5)) == -1)
	check("the mouse on a tile finds it", Grimoire.tile_at(Grimoire.tile_rect(7).get_center()) == 7)
	check("the button sits beside Settings, not on it", not Grimoire.button_rect().intersects(Settings.button_rect()) and is_equal_approx(Grimoire.button_rect().position.y, Settings.button_rect().position.y))
	# On the title: G opens it, G, Esc and Back go back.
	Game.mode = ""
	var level: Node = load("res://forest.tscn").instantiate()
	root.add_child(level)
	await frames(10)
	var overlay = level.get_node("Overlay/Screen")
	check("the title is up", overlay.screen == "menu", overlay.screen)
	overlay._input(key(Grimoire.KEY))
	check("G opens the grimoire", overlay.screen == "grimoire", overlay.screen)
	overlay._input(key(Grimoire.KEY))
	check("...and G goes back to the title", overlay.screen == "menu", overlay.screen)
	overlay._input(key(Grimoire.KEY))
	overlay._input(key(KEY_ESCAPE))
	check("Esc goes back too", overlay.screen == "menu", overlay.screen)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Grimoire.button_rect().get_center()
	overlay._input(click)
	check("the button on the title opens it", overlay.screen == "grimoire", overlay.screen)
	click.position = Grimoire.back_rect().get_center()
	overlay._input(click)
	check("...and Back goes back", overlay.screen == "menu", overlay.screen)
	Records.blends = []
	print("FAILURES: ", failures)
	quit(failures)
