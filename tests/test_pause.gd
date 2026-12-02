extends SceneTree
# Checks the pause screen: it stops the world and offers to go on, settings or the menu;
# settings opened from it comes back to it; Esc or 1 goes on; and letting go of the mouse
# pauses only when the game held it, nothing else is up and the world is running.
#   godot --headless --path . -s tests/test_pause.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func key(overlay: Node, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	overlay._input(e)

func _initialize() -> void:
	Spellbook.use_saves = false
	var Overlay = load("res://ui/overlay.gd")
	# When letting go of the mouse pauses (the mouse cannot be held headless, so the rule is checked on its own).
	check("letting go of the mouse in play pauses", Overlay.should_pause(true, false, false, false, false))
	check("...not if the game never held it", not Overlay.should_pause(false, false, false, false, false))
	check("...not while a screen is up", not Overlay.should_pause(true, false, true, false, false))
	check("...not when the board opens (it lets the mouse go itself)", not Overlay.should_pause(true, false, false, true, false))
	check("...not when already paused", not Overlay.should_pause(true, false, false, false, true))
	check("...and holding on does not", not Overlay.should_pause(true, true, false, false, false))

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var overlay = scene.get_node("Overlay/Screen")
	check("a sandbox opens with no screen up", overlay.screen == "" and not paused)
	overlay.pause()
	check("pause stops the world and shows the pause screen", overlay.screen == "paused" and paused and overlay.visible)
	check("...with go on, settings and menu", overlay._choices.map(func(c): return c["id"]) == ["resume", "settings", "menu"])
	var settings_text: String = overlay._choices[1]["text"]
	check("...its Settings card names every setting", Settings.ROWS.all(func(id): return id in Settings.BUTTONS or settings_text.to_lower().contains(Settings.LABELS[id].to_lower())), settings_text)
	check("...with HUD in capitals and the rest in lower case", settings_text.contains("HUD size") and settings_text.contains("mouse look speed"), settings_text)
	check("...and hides the HUD", not get_first_node_in_group("hud").visible)
	check("in the sandbox it just says Paused, with no run lines", overlay._headline == "Paused" and overlay._lines.is_empty(), overlay._headline)
	# Run 257: the seals in hand, in a row under the cards.
	overlay.queue_redraw()
	await frames(2)
	var hand: Array = overlay.parts.filter(func(p): return str(p[0]).begins_with("hand slot"))
	var book: Spellbook = get_first_node_in_group("player").spellbook
	check("the pause screen shows every seal in hand", hand.size() == book.slots.size(), str(hand.size()))
	var cards_bottom := 0.0
	for p in overlay.parts:
		if str(p[0]).begins_with("card "):
			cards_bottom = maxf(cards_bottom, (p[1] as Rect2).end.y)
	var view := Rect2(Vector2.ZERO, overlay.size)
	check("...under the cards, on the screen", hand.all(func(p): return (p[1] as Rect2).position.y > cards_bottom and view.encloses(p[1])), str(cards_bottom))
	var bottom_line: Array = overlay.parts.filter(func(p): return p[0] == overlay._detail)
	check("...clear of the line under the cards", bottom_line.size() == 1 and hand.all(func(p): return not (p[1] as Rect2).intersects(bottom_line[0][1])))
	check("...side by side, not overlapping", range(hand.size() - 1).all(func(i): return (hand[i][1] as Rect2).end.x < (hand[i + 1][1] as Rect2).position.x))
	# Run 272: the chosen seal named under the row.
	var line: String = OverlayCards.chosen_line(book)
	var chosen: Dictionary = book.chosen()
	check("...the chosen seal named under it, with its cost", line == (OverlayCards.HAND_CHOSEN % [chosen["name"], chosen["cost"]] if chosen["tree"] != null else OverlayCards.HAND_EMPTY % (book.active + 1)), line)
	var named: Array = overlay.parts.filter(func(p): return p[0] == line)
	check("...drawn under the row, on the screen", named.size() == 1 and (named[0][1] as Rect2).position.y > (hand[0][1] as Rect2).end.y and Rect2(Vector2.ZERO, overlay.size).encloses(named[0][1]))
	var was_active := book.active
	book.active = book.slots.find_custom(func(sl): return sl["tree"] == null) if book.slots.any(func(sl): return sl["tree"] == null) else book.active
	if book.chosen()["tree"] == null:
		check("...an empty slot says how to fill it", OverlayCards.chosen_line(book).contains("Q"))
	book.active = was_active
	key(overlay, KEY_2)
	check("2 opens the settings, still paused", overlay.screen == "settings" and paused)
	key(overlay, KEY_ESCAPE)
	check("Esc in the settings goes back to the pause screen", overlay.screen == "paused")
	key(overlay, KEY_ESCAPE)
	check("Esc on the pause screen goes on", overlay.screen == "" and not paused and not overlay.visible)
	check("...and the HUD is back", get_first_node_in_group("hud").visible)
	overlay.pause()
	key(overlay, KEY_1)
	check("1 goes on too", overlay.screen == "" and not paused)
	# The menu's own settings still come back to the menu.
	overlay._show("menu", Title.CARDS, "", "")
	overlay.open_settings()
	overlay.close_settings()
	check("settings from the title screen still return to it", overlay.screen == "menu")

	scene.queue_free()
	await frames(5)

	# Run 216: in a wave run the pause screen says the run so far.
	Game.mode = "waves"
	scene = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	overlay = scene.get_node("Overlay/Screen")
	var waves = get_first_node_in_group("waves")
	overlay.pause()
	check("before the first wave it just says Paused", overlay._headline == "Paused" and overlay._lines.is_empty(), overlay._headline)
	key(overlay, KEY_ESCAPE)
	waves.wave = 3
	waves.tally["felled"] = 7
	overlay.pause()
	check("in a wave run the pause screen names the wave", overlay._headline == Overlay.PAUSED_ON % waves.wave, overlay._headline)
	check("...and says the run so far, as the end screen does", overlay._lines == waves.tally_lines() and overlay._lines[0].contains("felled: 7"), str(overlay._lines))
	key(overlay, KEY_2)
	key(overlay, KEY_ESCAPE)
	check("...still there after the settings", overlay.screen == "paused" and overlay._lines == waves.tally_lines())
	key(overlay, KEY_ESCAPE)
	Game.mode = ""
	scene.queue_free()
	await frames(5)
	print("pause: %d failures" % failures)
	quit(1 if failures > 0 else 0)
