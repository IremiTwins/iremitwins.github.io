extends SceneTree
# Checks the grimoire (ui/grimoire.gd, run 93): a tile for each of the fifteen blends, each
# showing the two essences that make it; a blend ever cast in a wave run is named, the rest
# say what to cast; the tiles sit inside the panel, clear of each other; G or the button on
# the title opens it, and G, Esc or Back go back to the title. Run 102: a second page of
# reactions (a spell turning one patch into another), switched with Tab or the tabs.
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
		inside = inside and SettingsPanel.PANEL.encloses(Grimoire.tile_rect(i))
		for j in range(i + 1, Grimoire.blends().size()):
			if Grimoire.tile_rect(i).intersects(Grimoire.tile_rect(j)):
				crossing.append([i, j])
	check("the tiles sit inside the panel", inside)
	check("...and clear of each other", crossing.is_empty(), str(crossing))
	check("the hover line sits under the grid and above Back", Grimoire.tile_rect(14).end.y < SettingsPanel.PANEL.position.y + Grimoire.NOTE_Y - Grimoire.NOTE_SIZE
		and SettingsPanel.PANEL.position.y + Grimoire.NOTE_Y + 4.0 < Grimoire.back_rect().position.y)
	Records.blends = ["mud"]
	var mud := Grimoire.blends().find("mud")
	var steam := Grimoire.blends().find("steam")
	check("a found blend's line names it and says what it does", Grimoire.note(mud).begins_with("Mud:") and Grimoire.note(mud).contains(Elements.INFO["mud"]["note"]), Grimoire.note(mud))
	check("an unfound blend's line says what to cast", Grimoire.note(steam).contains("fire") and Grimoire.note(steam).contains("water") and not Grimoire.note(steam).contains("Steam"), Grimoire.note(steam))
	check("no line when the mouse is on no tile", Grimoire.note(-1) == "" and Grimoire.tile_at(Vector2(5, 5)) == -1)
	# Run 259: how many times each found blend has been cast.
	Records.blend_casts = {}
	check("a blend found before counts were kept counts as cast once", Records.casts_of("mud") == 1 and Records.casts_of("steam") == 0)
	check("...and its line says so", Grimoire.note(mud).ends_with("Cast 1 time."), Grimoire.note(mud))
	Records.blend_casts = {"mud": 12}
	check("twelve casts read as twelve", Grimoire.note(mud).ends_with("Cast 12 times."), Grimoire.note(mud))
	var font := ThemeDB.fallback_font
	var widest := 0.0
	var longest := ""
	for blend in Grimoire.blends():
		Records.blends = [blend]
		Records.blend_casts = {blend: 999}
		var line := Grimoire.note(Grimoire.blends().find(blend))
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Grimoire.NOTE_SIZE).x
		if w > widest:
			widest = w
			longest = line
	check("every found blend's line, with its count, fits the panel", widest < SettingsPanel.PANEL.size.x - 40.0, "%.0f px: %s" % [widest, longest])
	var count_w := font.get_string_size(Grimoire.COUNT_FORMAT % 999, HORIZONTAL_ALIGNMENT_LEFT, -1, Grimoire.COUNT_SIZE).x
	var count_bottom := Grimoire.COUNT_SIZE + 1.0   # its baseline ("x" and figures have no tails below it)
	var marks_top := 26.0 - Grimoire.GLYPH_SIZE / 2.0
	check("a three-figure count fits the tile's corner, above the marks", count_w + 8.0 < Grimoire.tile_rect(0).size.x / 2.0 and count_bottom <= marks_top, "%.0f px wide; %.1f vs %.1f" % [count_w, count_bottom, marks_top])
	Records.blends = ["mud"]
	Records.blend_casts = {}
	check("the mouse on a tile finds it", Grimoire.tile_at(Grimoire.tile_rect(7).get_center()) == 7)
	check("the button sits beside Settings, not on it", not Grimoire.button_rect().intersects(SettingsPanel.button_rect()) and is_equal_approx(Grimoire.button_rect().position.y, SettingsPanel.button_rect().position.y))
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
	# The reactions page.
	var list := Grimoire.reactions()
	check("the reactions page has a tile for each reaction", Grimoire.total(1) == list.size() and list.size() > 5)
	var inside2 := true
	for i in list.size():
		inside2 = inside2 and SettingsPanel.PANEL.encloses(Grimoire.tile_rect(i, 1)) and Grimoire.tile_rect(i, 1).end.y < SettingsPanel.PANEL.position.y + Grimoire.NOTE_Y - Grimoire.NOTE_SIZE
	check("its tiles sit inside the panel, above the line", inside2)
	Records.reactions = ["puddle>ice"]
	var iced: int = list.find_custom(func(r): return r["from"] == "puddle" and r["to"] == "ice")
	var steamed: int = list.find_custom(func(r): return r["from"] == "puddle" and r["to"] == "steam")
	check("a seen reaction's line says which spells do it", Grimoire.note(iced, 1).begins_with("Frost") and Grimoire.note(iced, 1).contains("puddle") and Grimoire.note(iced, 1).contains("ice."), Grimoire.note(iced, 1))
	# Run 281: and how many times it has happened.
	Records.reaction_counts = {}
	check("...seen once before counts were kept", Grimoire.note(iced, 1).ends_with("Seen 1 time."), Grimoire.note(iced, 1))
	Records.reaction_counts = {Records.key(Grimoire.reactions()[iced]["from"], Grimoire.reactions()[iced]["to"]): 7}
	check("...or as many times as it happened", Grimoire.note(iced, 1).ends_with("Seen 7 times."), Grimoire.note(iced, 1))
	var widest_note := 0.0
	for k in Grimoire.reactions().size():
		var rr: Dictionary = Grimoire.reactions()[k]
		var was_seen: Array = Records.reactions.duplicate()
		Records.reactions = [Records.key(rr["from"], rr["to"])]
		Records.reaction_counts = {Records.key(rr["from"], rr["to"]): 999}
		widest_note = maxf(widest_note, ThemeDB.fallback_font.get_string_size(Grimoire.note(k, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, Grimoire.NOTE_SIZE).x)
		Records.reactions = was_seen
	check("...and every such line fits the panel", widest_note < SettingsPanel.PANEL.size.x - 40.0, "%.0f" % widest_note)
	Records.reaction_counts = {}
	check("an unseen one says what to try", Grimoire.note(steamed, 1).begins_with("Not found yet") and Grimoire.note(steamed, 1).contains("fire on a puddle"), Grimoire.note(steamed, 1))
	check("the tabs count what is found on each page", Grimoire.found(1) == 1 and Grimoire.found(0) == Records.blends.size())
	check("the tabs sit right of the heading, apart", Grimoire.tab_rect(0).position.x > SettingsPanel.PANEL.position.x + 160.0 and not Grimoire.tab_rect(0).intersects(Grimoire.tab_rect(1)))
	overlay._input(key(Grimoire.KEY))
	check("the grimoire opens on the blends page", overlay.screen == "grimoire" and overlay.grimoire_page == 0)
	overlay._input(key(Grimoire.PAGE_KEY))
	check("Tab turns to the reactions page", overlay.grimoire_page == 1)
	click.position = Grimoire.tab_rect(0).get_center()
	overlay._input(click)
	check("a click on the Blends tab turns back", overlay.grimoire_page == 0)
	overlay._input(key(KEY_ESCAPE))
	Records.reactions = []
	Records.blends = []
	print("FAILURES: ", failures)
	quit(failures)
