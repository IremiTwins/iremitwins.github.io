extends SceneTree
const TestWindow := preload("res://tests/window.gd")
# Checks the heads-up display: a clear screen by default, and a key sheet that is true and fits.
#   godot --headless --path . -s tests/test_hud.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new(); ev.physical_keycode = code; ev.keycode = code; ev.pressed = true
	return ev

func _initialize() -> void:
	await TestWindow.size_to(self, Vector2i(1280, 720))   # the real canvas, not headless 1280x1280
	check("the tests measure the game's 1280x720 canvas", root.get_visible_rect().size == Vector2(1280, 720), str(root.get_visible_rect().size))
	Spellbook.use_saves = false
	for path in ["res://main.tscn", "res://forest.tscn"]:
		Game.mode = "sandbox"
		var scene: Node = load(path).instantiate()
		root.add_child(scene)
		await frames(30)
		var hud = scene.get_node("HUD/Status")
		var labels := scene.find_children("*", "Label", true, false).filter(func(l): return l.text.contains("WASD"))
		check(path.get_file() + ": no lines of controls across the top of the screen", labels.is_empty())
		check(path.get_file() + ": the key sheet is shut at the start", not hud.showing_keys)
		# Run 74: every lesson's title, instruction (three lines at most) and keys fit the panel,
		# before and after its seal is drawn (sandbox, where lessons run).
		var tutorial = scene.find_children("*", "", true, false).filter(func(n): return n is Tutorial)
		if not tutorial.is_empty():
			var lesson_cut: Array = []
			var book: Spellbook = tutorial[0].book
			for i in Tutorial.LESSONS.size():
				book.set_note("lesson", i)
				book.set_note("lessons_hidden", false)
				await process_frame
				await process_frame
				lesson_cut += hud.clipped
			book.set_note("lesson", 0)
			check(path.get_file() + ": every lesson fits its panel", lesson_cut.is_empty(), str(lesson_cut))
		# Run 71: passing a lesson flares the panel gold (moving on to a later lesson); the first
		# lesson shown, or the same one, does not.
		check(path.get_file() + ": a lesson passed flares the panel, and only then", HudLesson.lesson_passed(0, 1) and not HudLesson.lesson_passed(-1, 0)
			and not HudLesson.lesson_passed(2, 2) and not HudLesson.lesson_passed(3, -1) and HudLesson.LESSON_PASS_TIME > 0.0)
		# Run 67: an empty slot (a wave run starts with three) shows a dashed circle, and when it is
		# chosen the line under the slots says how to fill it.
		check(path.get_file() + ": a wave run starts with empty slots, and the HUD says how to fill one", Spellbook.RUN_SEALS.any(func(s): return s.is_empty())
			and hud.EMPTY_CAPTION.contains("Q") and HudSlots.EMPTY_RING > 0.0 and HudSlots.EMPTY_RING < 1.0)
		# Run 63: a hit gem has no small label (the big words say it); a miss says why.
		check(path.get_file() + ": a hit gem has no label beside it, a miss says why", HudRing.beat_note({"state": "hit", "label": "perfect"}) == ""
			and HudRing.beat_note({"state": "missed", "label": "early"}) == "early" and HudRing.beat_note({"state": "open", "label": ""}) == "")
		# Run 58: the gems on the casting ring are bigger, the next one swells and glows as the
		# bright point comes, and fits inside the ring's groove side to side.
		check(path.get_file() + ": the ring's gems are big enough to see and the next one swells", HudRing.GEM_SIZE >= 8.0 and HudRing.GEM_SWELL > 0.0 and HudRing.GEM_LATER < 1.0)
		check(path.get_file() + ": the next gem's glow stays near the ring", HudRing.GEM_HALO < HudRing.RING_RADIUS * 0.5)
		# Run 96: a soft dark band under the ring, so it reads over the mage's hat; the middle, where you aim, stays clear.
		check(path.get_file() + ": the ring has a soft band under it that leaves the middle clear", HudRing.RING_SHADE > 0.0 and HudRing.RING_SHADE < 0.6
			and HudRing.RING_RADIUS - (HudRing.RING_SHADE_WIDTH + 8.0) / 2.0 > 20.0)
		# Run 261: the cost tick on the mana bar is red, with the missing stretch shaded, while the
		# chosen seal costs more than the mana held; white otherwise.
		var mana_book: Spellbook = hud._player.spellbook
		var was_mana: float = mana_book.mana
		var was_unlimited: bool = mana_book.unlimited
		mana_book.unlimited = false
		mana_book.mana = mana_book.mana_max
		hud.queue_redraw()
		await process_frame
		await process_frame
		var has_seal: bool = mana_book.chosen()["tree"] != null
		check(path.get_file() + ": with mana to spare the cost tick is plain", has_seal and hud.tick_shown == "plain", hud.tick_shown)
		mana_book.mana = 0.0
		hud.queue_redraw()
		await process_frame
		await process_frame
		check(path.get_file() + ": short of mana it is red, the missing stretch shaded", hud.tick_shown == "short", hud.tick_shown)
		check(path.get_file() + ": the shade is a tint, not a block", hud.SHORT_FILL > 0.1 and hud.SHORT_FILL < 0.6)
		# Run 282: a soft chime the moment the bar fills right up (not with unlimited mana).
		var chimes: int = hud.full_chimed
		mana_book.mana = mana_book.mana_max - 1.0
		await process_frame
		mana_book.mana = mana_book.mana_max
		await process_frame
		await process_frame
		check(path.get_file() + ": the mana bar filling up chimes once", hud.full_chimed == chimes + 1, str(hud.full_chimed - chimes))
		mana_book.unlimited = true
		mana_book.mana = mana_book.mana_max - 1.0
		await process_frame
		mana_book.mana = mana_book.mana_max
		await process_frame
		check(path.get_file() + ": ...not with unlimited mana", hud.full_chimed == chimes + 1)
		mana_book.mana = was_mana
		mana_book.unlimited = was_unlimited
		hud._unhandled_input(_key(KEY_K))
		check(path.get_file() + ": K opens the key sheet", hud.showing_keys)
		hud._unhandled_input(_key(KEY_K))
		check(path.get_file() + ": ...and K shuts it again", not hud.showing_keys)
		if path == "res://main.tscn":
			# Run 99: the sheet says what S and G do on the title screen F1 brings back.
			var f1: Array = HudKeys.SHEET.filter(func(row): return row[0] == "F1")
			check("the key sheet's F1 line names the title's S (settings) and G (grimoire)", f1.size() == 1 and f1[0][1].contains("S settings") and f1[0][1].contains("G grimoire") and f1[0][1].contains("A place")
				and OS.get_keycode_string(Grimoire.KEY) == "G")
			# Every action the game sets up is on the sheet, so it stays true when keys change.
			var covered := {}
			for row in HudKeys.SHEET:
				for action in row[2]: covered[action] = true
			var missing := InputMap.get_actions().filter(func(a): return not String(a).begins_with("ui_") and not covered.has(a))
			check("every key the game listens for is on the key sheet", missing.is_empty(), str(missing))
			var unknown := covered.keys().filter(func(a): return not InputMap.has_action(a))
			check("...and the sheet names no key the game does not have", unknown.is_empty(), str(unknown))
			var box: Rect2 = HudKeys.sheet_rect(hud._font)
			check("the key sheet fits on the smallest screen (960x540)", Rect2(0, 0, 960, 540).encloses(box), str(box))
			# Run 234: only the keys of the hero you play.
			var mage_rows: Array = HudKeys.rows("mage")
			var knight_rows: Array = HudKeys.rows("knight")
			check("the Mage's sheet has no Knight rows, and the casting rows", not mage_rows.any(func(r): return r[0].begins_with("Knight")) and mage_rows.any(func(r): return r[0] == "Z X C V B N"))
			check("the Knight's sheet has its own rows, named plainly, and no casting rows", knight_rows.any(func(r): return r[0] == "Shield up + click") and not knight_rows.any(func(r): return r[0] in HudKeys.MAGE_ONLY))
			check("...and no two blank lines in a row", range(1, knight_rows.size()).all(func(i): return not (knight_rows[i][0] == "" and knight_rows[i - 1][0] == "")))
			# Text over the bright world has a backing (run 13).
			var hint: Rect2 = HudKeys.hint_rect(hud._font)
			check("the K hint has a backing in the top left corner", hint.position.x < 20.0 and hint.position.y < 20.0 and hint.size.x > 40.0)
			check("...the K key cap sits inside it", hint.encloses(HudKeys.key_cap_rect()))
			var word: float = hud._font.get_string_size(HudKeys.HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, HudKeys.HINT_SIZE).x
			check("...with room for the word beside the cap", HudKeys.key_cap_rect().end.x + 8.0 + word <= hint.end.x)
			check("HUD text has a firm dark outline", hud.OUTLINE_SIZE >= 5 and hud.OUTLINE_ALPHA >= 0.7)
			# Small text, run 16: nothing in the HUD, the board or the screens below 12 px in the
			# 1280x720 canvas (9 px in the site's 960x540 frame); labels 14, the board 13.
			check("HUD labels are 14 px, the smallest HUD text 13", hud.LABEL_SIZE >= 14)
			check("the board's small text is 13 px", Inscription_SMALL() >= 13)
			var tiny := RegEx.create_from_string("(_text\\(|_para\\(|draw_string\\(|draw_multiline_string\\().*, (8|9|10|11)(,|\\))")
			var offenders: Array = []
			for script_path in ["res://ui/hud.gd", "res://ui/hud_ring.gd", "res://ui/overlay.gd", "res://ui/title.gd", "res://ui/settings.gd", "res://sigil/inscription.gd", "res://sigil/board_columns.gd", "res://sigil/stamp_row.gd", "res://sigil/seal_map.gd"]:
				var lines := FileAccess.get_file_as_string(script_path).split("\n")
				for n in lines.size():
					if tiny.search(lines[n]) != null:
						offenders.append("%s:%d" % [script_path.get_file(), n + 1])
			check("no text drawn smaller than 12 px anywhere in the UI", offenders.is_empty(), str(offenders))
			# Bar labels and the wave counter sit on a backing that holds their words (run 22).
			var label: Rect2 = hud.label_rect(Vector2(270, 600), "Health 10 / 10", hud.LABEL_SIZE)
			var words: float = hud._font.get_string_size("Health 10 / 10", HORIZONTAL_ALIGNMENT_LEFT, -1, hud.LABEL_SIZE).x
			check("a bar's label sits on a backing wider and taller than its words", label.size.x > words and label.size.y > hud.LABEL_SIZE and label.position.x < 270.0 and label.end.y > 600.0)
			check("the wave counter has a backing on screen at the top right", Rect2(0, 0, 1280, 720).encloses(hud.label_rect(Vector2(1280 - 24 - 140, 40), "Wave 1 in 3", hud.BANNER_SIZE)))
			# The cards after a wave: every scroll's and boon's words fit, and every card says what kind it is.
			var card_screen = load("res://ui/overlay.gd").new()
			var card_font: Font = hud._font
			var cards_cut: Array = []
			var all_texts: Array = []
			for word_id in Spellbook.WORDS:
				all_texts.append(Spellbook.WORDS[word_id]["text"])
			for boon_id in Waves.BOONS:
				all_texts.append(Waves.BOONS[boon_id]["text"])
			for card_text in all_texts:
				var whole: float = card_font.get_multiline_string_size(card_text, HORIZONTAL_ALIGNMENT_LEFT, OverlayCards.CARD_TEXT_WIDTH, OverlayCards.CARD_TEXT_SIZE).y
				var shown: float = card_font.get_multiline_string_size(card_text, HORIZONTAL_ALIGNMENT_LEFT, OverlayCards.CARD_TEXT_WIDTH, OverlayCards.CARD_TEXT_SIZE, OverlayCards.CARD_TEXT_LINES).y
				if whole > shown + 1.0 or 134.0 + shown > 230.0:
					cards_cut.append(card_text)
			check("every scroll's and boon's words fit on a card", cards_cut.is_empty(), str(cards_cut))
			# Run 78: every scroll and boon has a picture of its own on its card.
			var no_picture: Array = Spellbook.WORDS.keys().filter(func(w): return not CardArt.has_picture(w))
			no_picture += Waves.BOONS.keys().filter(func(b): return not CardArt.has_picture(b))
			check("every scroll and boon has a picture on its card", no_picture.is_empty(), str(no_picture))
			var was_screen: String = card_screen.screen
			card_screen.screen = "cards"
			# Run 59: the card under the mouse rises like a title card; the others' edges rest quieter.
			check("cards under the mouse stand out: a lift and a brighter edge", Title.HOVER_LIFT > 0.0 and OverlayCards.EDGE_RESTING < 1.0)
			check("a scroll card and a boon card each say what kind they are", OverlayCards.kind_of("cards", {"scroll": true}) == OverlayCards.KIND_SCROLL and OverlayCards.kind_of("cards", {}) == OverlayCards.KIND_BOON)
			card_screen.screen = was_screen
			card_screen.free()
			# The two lines under the casting ring: each short enough, and every beat key on them.
			for line in HudRing.RING_KEYS:
				check("ring key line '%s' is short enough" % line.substr(0, 16), hud._font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, HudRing.RING_KEYS_SIZE).x <= HudRing.RING_KEYS_MOST)
			var ring_text: String = " ".join(HudRing.RING_KEYS) + " "
			for action in ["beat_fire", "beat_frost", "beat_water", "beat_wind", "beat_lightning", "beat_earth", "beat_more", "beat_bigger", "beat_self"]:
				var key := OS.get_keycode_string(InputMap.action_get_events(action)[0].physical_keycode)
				check("the ring's key lines name %s's key (%s)" % [action, key], ring_text.contains(" " + key + " "))
			# The lesson panel: every lesson's title, instructions and the keys line fit inside it.
			var room: float = HudLesson.LESSON_WIDTH - 24.0
			check("the lesson panel's keys line fits", hud._font.get_string_size(Tutorial.KEYS, HORIZONTAL_ALIGNMENT_LEFT, -1, hud.LABEL_SIZE - 1).x <= room)
			var too_long: Array = []
			for i in Tutorial.LESSONS.size():
				var title := "Lesson %d of %d: %s" % [i + 1, Tutorial.LESSONS.size(), Tutorial.LESSONS[i]["title"]]
				if hud._font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > room:
					too_long.append(title)
				for key in ["place", "do"]:
					var said: String = Tutorial.LESSONS[i][key]
					if hud._font.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, room, 13).y > hud._font.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, room, 13, 3).y + 1.0:
						too_long.append(said)
			check("every lesson's title and instructions fit the panel", too_long.is_empty(), str(too_long))
			var said := "Unlimited mana: seals cost nothing."
			var line: Rect2 = hud.message_rect(said)
			var text_w: float = hud._font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, hud.MESSAGE_SIZE).x
			check("a spoken line sits on a backing wider than its words", line.size.x > text_w + 10.0)
			check("...centred", absf(line.get_center().x - hud.size.x / 2.0) < 1.0, str(line))
			check("...clear of the seal slots at the bottom", line.end.y < hud.slots_top(), str(line))
			# Seal slots: five fit left of the middle; choosing another flares it.
			check("the five seal slots fit in the left half", hud.slot_box(4).end.x < hud.size.x / 2.0, str(hud.slot_box(4)))
			var book: Spellbook = get_first_node_in_group("player").spellbook
			hud._process(0.5)
			book.active = (book.active + 1) % book.slots.size()
			hud._process(0.016)
			check("choosing another slot flares it", hud.slots.switch_age < HudSlots.SLOT_SWITCH_TIME)
			hud._process(HudSlots.SLOT_SWITCH_TIME)
			check("...briefly", hud.slots.switch_age >= HudSlots.SLOT_SWITCH_TIME)
		scene.queue_free()
		await frames(5)
	# A screen that asks for a choice hides the HUD: its spoken line sat on the cards' hint.
	Game.mode = "waves"
	var run: Node = load("res://forest.tscn").instantiate()
	root.add_child(run)
	await frames(30)
	var status = run.get_node("HUD/Status")
	var overlay = run.get_node("Overlay/Screen")
	var mage = get_first_node_in_group("player")
	mage.say("Skeletons are coming.", 5.0)
	check("the HUD shows in a wave run", status.is_visible_in_tree())
	overlay.offer_cards(run.get_node("Waves").cards())
	check("the cards screen hides the HUD and its spoken line", not status.is_visible_in_tree())
	overlay.pick(2)
	await frames(2)
	check("...and picking a card brings it back", status.is_visible_in_tree())
	# Run 123: sealing the board makes the slot just written glow gold for a moment.
	status.seal_flare(2)
	check("a seal just written makes its slot glow", status.slots.sealed_slot == 2 and status.slots.sealed_age < HudSlots.SEALED_TIME)
	status._process(HudSlots.SEALED_TIME + 0.1)
	check("...for a moment only", status.slots.sealed_age >= HudSlots.SEALED_TIME)
	# Run 114: what a hit takes stays on the health bar a moment as a pale stretch, then drains away.
	mage.health = mage.max_health
	status.health.drain(mage.health, 0.1)
	mage.health -= 3
	status.health.drain(mage.health, 0.1)
	var held: float = status.health.shown
	for i in 30:
		status.health.drain(mage.health, 0.1)
	check("a hit's loss holds a moment on the health bar, then drains to the real health", is_equal_approx(held, mage.max_health) and is_equal_approx(status.health.shown, mage.health), "%.1f then %.1f" % [held, status.health.shown])
	mage.health = mage.max_health
	overlay.show_fallen(3, 4)
	check("the end-of-run screen hides the HUD too", not status.is_visible_in_tree())
	paused = false
	run.queue_free()
	await frames(5)
	print("FAILURES: ", failures)
	# Run 183: the mana bar answers a refused cast and mana coming back.
	var hud2 = load("res://ui/hud.gd").new()
	hud2.mana_short()
	check("a cast refused for lack of mana flashes the mana bar", is_equal_approx(hud2._short, hud2.SHORT_TIME))
	var book2 := Spellbook.new()
	book2.mana_max = 60.0
	book2.mana = 10.0
	hud2._mana_flashes(book2, 0.0)
	book2.mana = 20.0
	hud2._mana_flashes(book2, 0.1)
	check("...and mana coming back lights its filling edge", hud2._gain > 0.0)
	hud2._mana_flashes(book2, hud2.SHORT_TIME + hud2.GAIN_TIME)
	check("...both fade", hud2._short == 0.0 and hud2._gain == 0.0)
	check("a refused cast tells the HUD", FileAccess.get_file_as_string("res://player/mage_cast.gd").contains("\"mana_short\""))
	book2.free()
	hud2.free()
	quit(failures)

func Inscription_SMALL() -> int:
	return load("res://sigil/inscription.gd").SMALL
