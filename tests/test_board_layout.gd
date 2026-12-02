extends SceneTree
const TestWindow := preload("res://tests/window.gd")
# Checks that nothing on the inscription board is cut off: every lesson line, every
# stamp's hover text, every example's note, both board modes, sandbox and a wave run
# (where most pieces are still locked), and that the layout fits the 960x540 frame.
#   godot --headless --path . -s tests/test_board_layout.gd
var failures := 0
var board
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new(); ev.physical_keycode = code; ev.keycode = code; ev.pressed = true
	return ev

## Redraws the board and returns what it cut off (or ["<not drawn>"] if it never drew).
func redraw() -> Array:
	var drew := [false]
	var mark := func(): drew[0] = true
	board.draw.connect(mark)
	board.queue_redraw()
	await frames(2)
	board.draw.disconnect(mark)
	return board.clipped.duplicate() if drew[0] else ["<not drawn>"]

func _initialize() -> void:
	await TestWindow.size_to(self, Vector2i(1280, 720))   # the real canvas, not headless 1280x1280
	check("the tests measure the game's 1280x720 canvas", root.get_visible_rect().size == Vector2(1280, 720), str(root.get_visible_rect().size))
	Spellbook.use_saves = false
	for mode in ["sandbox", "waves"]:
		Game.mode = mode
		var scene: Node = load("res://forest.tscn").instantiate()
		root.add_child(scene)
		await frames(30)
		var p = scene.get_node("Player")
		board = get_first_node_in_group("inscription")
		for board_mode in ["pieces", "ink"]:
			p.spellbook.notes["board"] = board_mode
			p.open_inscription()
			await frames(2)
			var where := "%s, %s" % [mode, board_mode]
			check(where + ": the board opens and draws with nothing cut off", (await redraw()).is_empty(), str(board.clipped))
			var total: float = board.LEFT_WIDTH + board.GAP + BoardLayout.side(board) + board.GAP + board.RIGHT_WIDTH
			if mode == "waves":
				# Run 54: locked rows show only their dimmed name; the column says why once,
				# beside its header, with room between them.
				var f: Font = board._font
				var beside: float = f.get_string_size(BoardColumns.BEHAVIOURS_HEADER + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + f.get_string_size(BoardColumns.LOCKED_NOTE, HORIZONTAL_ALIGNMENT_LEFT, -1, board.SMALL).x
				check(where + ": the locked note fits beside the behaviours header", beside <= board.RIGHT_WIDTH, "%.0f > %.0f" % [beside, board.RIGHT_WIDTH])
				check(where + ": some pieces are locked, so the note shows", not BoardColumns.PIECES.all(func(piece): return p.spellbook.knows(piece[0])))
			check(where + ": the three columns fit across the screen", BoardLayout.layout_origin(board).x + total <= board.size.x, "%.0f > %.0f" % [BoardLayout.layout_origin(board).x + total, board.size.x])
			# Each stamp's hover text.
			var cut: Array = []
			var right: Vector2 = BoardLayout.origin(board) + Vector2(BoardLayout.side(board) + board.GAP, board.BEHAVIOURS_TOP)
			# Run 56: three rows of stamps; run 124 went five across (thirteen). Each button stays wide
			# enough for the longest stamp name at its own size.
			var n := Seal.TRAITS.size()
			var longest := 0.0
			for stamp in Seal.TRAITS:
				longest = maxf(longest, board._font.get_string_size(Seal.TRAITS[stamp]["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, StampRow.TITLE_SIZE).x)
			var room := StampRow.title_room(StampRow.box(right, 0, board.RIGHT_WIDTH))
			check(where + ": every stamp name fits its button (%d stamps)" % n, longest <= room, "%.0f > %.0f px" % [longest, room])
			var last := StampRow.box(right, n - 1, board.RIGHT_WIDTH)
			check(where + ": the stamp rows end above the line beneath them", last.end.y < StampRow.beneath(right).y - 8.0, "%.0f" % last.end.y)
			for i in Seal.TRAITS.size():
				board._mouse = StampRow.box(right, i, board.RIGHT_WIDTH).get_center()
				cut += await redraw()
			board._mouse = Vector2(-1, -1)
			check(where + ": every stamp's hover text fits under the stamps", cut.is_empty(), str(cut))
			# Run 156: the stamps in groups, each in one; the line naming the groups fits the column.
			check(where + ": every stamp is in exactly one group, and has a button", Seal.TRAITS.keys().all(func(st): return StampRow.GROUPS.filter(func(g): return st in g[2]).size() == 1)
				and StampRow.order().size() == Seal.TRAITS.size())
			var legend := 0.0
			for g in StampRow.GROUPS:
				legend += StampRow.SWATCH + 4.0 + board._font.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, board.SMALL).x + StampRow.LEGEND_GAP
			check(where + ": the groups' names fit on one line", legend - StampRow.LEGEND_GAP <= board.RIGHT_WIDTH, "%.0f" % legend)
			# Each lesson, before and after it is passed.
			cut = []
			var tutorial: Tutorial = get_first_node_in_group("tutorial")
			for i in Tutorial.LESSONS.size():
				board._lesson = i
				cut += await redraw()
				board._marks = InkWriter.ink_for(Seal.recipe(Tutorial.LESSONS[i]["seal"].duplicate(true)))
				board._reread()
				cut += await redraw()
			board._lesson = -1
			check(where + ": every lesson line fits, before and after it is passed", cut.is_empty(), str(cut))
			if mode == "sandbox":
				cut = []
				var low: Array = []
				for i in Seal.EXAMPLES.size():
					board._input(_key(KEY_E))
					cut += await redraw()
					if board.reading_bottom > float(ProjectSettings.get_setting("display/window/size/viewport_height")) - 4.0:
						low.append("%s %.0f" % [Seal.EXAMPLES[i]["name"], board.reading_bottom])
				check(where + ": every example seal's note and reading fits", cut.is_empty(), str(cut))
				# Run 62: and ends above the bottom of the screen (the biggest one ran off it).
				check(where + ": every example's reading ends on screen", low.is_empty(), str(low))
				# Run 239: the header names the example while the board still shows it, not after a change.
				var named: String = board.example_shown()
				board._marks.append(InkReader.stamp("sentry", Vector2(InkReader.CANVAS / 2.0, InkReader.CANVAS / 2.0)))
				board._reread()
				check(where + ": the header names the example on the board, until it is changed", named == Seal.EXAMPLES[-1]["name"] and board.example_shown() == "", named)
				# Run 107: a short reading sits just under the board, beside the right column; one that
				# runs past READING_LINES there goes full width, below the right column.
				var layout: Vector2 = BoardLayout.layout_origin(board)
				# Run 153: the columns show names only; the help for what is under the mouse shows under the stamps.
				board._mouse = BoardColumns.essence_box(board, layout, 0).get_center()
				var essence_help: String = BoardColumns.help_at(board, right)
				board._mouse = BoardColumns.piece_box(board, right, 0).get_center()
				var piece_help: String = BoardColumns.help_at(board, right)
				board._mouse = Vector2(-50, -50)
				check(where + ": an essence's and a behaviour's help show while the mouse is over them, not otherwise",
					essence_help.begins_with(Seal.ESSENCE_ORDER[0].capitalize()) and piece_help.contains((BoardColumns.PIECES if board._mode == "pieces" else BoardColumns.BEHAVIOURS)[0][2]) and BoardColumns.help_at(board, right) == "",
					"%s | %s" % [essence_help, piece_help])
				var full: float = board.LEFT_WIDTH + board.GAP + BoardLayout.side(board) + board.GAP + board.RIGHT_WIDTH
				board._marks = InkWriter.ink_for(Seal.recipe({"fire": 1, "arrows": [0.0]}))
				board._reread()
				var short: Rect2 = BoardLayout.reading_place(board, layout, full)
				check(where + ": a short reading sits just under the board, no wider than the board's right edge", short.position.y >= layout.y + BoardLayout.side(board) + board.READING_GAP - 0.5
					and short.size.x < full - board.RIGHT_WIDTH)
				# Run 115: with a blend on the board the left column runs longer; the reading starts below it.
				var crowded: Array = []
				for ex in Seal.EXAMPLES:
					board._marks = InkWriter.ink_for(Seal.recipe(ex["seal"].duplicate(true)))
					board._reread()
					await redraw()
					if BoardLayout.reading_place(board, layout, full).position.y - 12.0 < board.left_bottom:
						crowded.append(ex["name"])
				check(where + ": the reading never runs into the left column's text", crowded.is_empty(), str(crowded))
				# Run 116: the cost line says what a click would do to the cost.
				board._mode = "pieces"
				board._marks = InkWriter.ink_for(Seal.recipe({"fire": 1, "arrows": [0.0]}))
				board._reread()
				board._adopt_recipe()
				board._mouse = Vector2(-1, -1)
				var plain: String = BoardColumns.cost_preview(board, Seal.cost(board._recipe, board._recipes(), board._slot))
				board._mouse = BoardColumns.essence_box(board, layout, Seal.ESSENCE_ORDER.find("frost")).get_center()
				var frost: String = BoardColumns.cost_preview(board, Seal.cost(board._recipe, board._recipes(), board._slot))
				var column: Vector2 = BoardLayout.origin(board) + Vector2(BoardLayout.side(board) + board.GAP, board.BEHAVIOURS_TOP)
				board._mouse = StampRow.box(column, 0, board.RIGHT_WIDTH).get_center()
				var stamped: String = BoardColumns.cost_preview(board, Seal.cost(board._recipe, board._recipes(), board._slot))
				check(where + ": with nothing under the mouse, the cost line says what one size bigger costs", plain.begins_with("; one size bigger, "), plain)
				check(where + ": over an essence, what the seal would cost with it", frost.begins_with("; with Frost, "), frost)
				check(where + ": over a stamp, what it would cost stamped", stamped.begins_with("; with " + Seal.TRAITS[StampRow.order()[0]]["title"]), stamped)
				# Run 266: each other slot's cost on its chain button, small under its number.
				check(where + ": the board's own slot shows no cost on its chain button", BoardColumns.slot_cost(board, board._slot) == "")
				var other: int = (board._slot + 1) % Spellbook.SLOT_COUNT
				var held: Dictionary = board._book.slots[other]
				check(where + ": another slot's button shows what it costs", BoardColumns.slot_cost(board, other) == (str(held["cost"]) if held["tree"] != null else ""), BoardColumns.slot_cost(board, other))
				var f2: Font = board._font
				var num_w := f2.get_string_size("5", HORIZONTAL_ALIGNMENT_LEFT, -1, BoardColumns.SLOT_NUMBER_SIZE).x
				var cost_w := f2.get_string_size("999", HORIZONTAL_ALIGNMENT_LEFT, -1, BoardColumns.SLOT_COST_SIZE).x
				var button: Rect2 = BoardColumns.token_box(board, column, BoardColumns.PIECES.find(BoardColumns.PIECES.filter(func(p): return p[0] == "token")[0]), other)
				check(where + ": a three-figure cost fits its button, on a line under the number", cost_w + 6.0 <= button.size.x and num_w + 4.0 < button.size.x and 13.0 < button.size.y - 4.0 - BoardColumns.SLOT_COST_SIZE * 0.7, "%.0f + %.0f in %.0f" % [num_w, cost_w, button.size.x])
				# Run 252: the stamp's price, under its words.
				var first: String = StampRow.order()[0]
				var now: int = Seal.cost(board._recipe, board._recipes(), board._slot)
				var tag: String = StampRow.price(board, first)
				var then_cost := int(stamped.get_slice(", ", 1))
				check(where + ": the stamp's own line says what it adds, the same as the cost line", tag == StampRow.PRICE % [then_cost - now, now, then_cost] or (then_cost == 0 and tag == StampRow.PRICE_FREE), tag + " / " + stamped)
				var stamped_recipe: Dictionary = board._recipe.duplicate(true)
				stamped_recipe[first] = true
				var kept = board._recipe
				board._recipe = stamped_recipe
				check(where + ": a stamp already on says so", StampRow.price(board, first) == StampRow.PRICE_ON)
				board._recipe = kept
				var note_bottom: float = StampRow.beneath(column).y + board._font.get_multiline_string_size("x\nx", HORIZONTAL_ALIGNMENT_LEFT, -1, board.SMALL).y + StampRow.PRICE_GAP + board.SMALL
				check(where + ": the price line fits on the screen under two lines of words", note_bottom < board.size.y - 4.0, "%.0f / %.0f" % [note_bottom, board.size.y])
				board._mouse = Vector2(-1, -1)
				var widest := Rect2()
				for ex in Seal.EXAMPLES:
					board._marks = InkWriter.ink_for(Seal.recipe(ex["seal"].duplicate(true)))
					board._reread()
					var place: Rect2 = BoardLayout.reading_place(board, layout, full)
					if place.size.x > widest.size.x:
						widest = place
				check(where + ": the longest readings go full width, below the right column", is_equal_approx(widest.size.x, full) and is_equal_approx(widest.position.y, layout.y + BoardLayout.reading_top(board)))
			board._input(_key(KEY_ESCAPE))
			await frames(2)
		scene.queue_free()
		await frames(5)
	print("FAILURES: ", failures)
	quit(failures)
