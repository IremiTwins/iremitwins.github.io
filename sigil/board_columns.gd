class_name BoardColumns
extends RefCounted
## The board's two side columns and the reading under it, split out of sigil/inscription.gd:
## left, the six essences
## (and what this seal is made of, and the blends found); right, under the map, the six
## behaviours as examples (ink) or as pieces to click (pieces), then the stamp row
## (sigil/stamp_row.gd). The board calls these with itself as `board`: they read its
## state and draw with its colours and text helpers (_text, _para), which record any
## text that would be cut off.

## In pieces mode: the same six behaviours as things to click. [kind, headline, detail]
## The key line above the board: the keys everyone needs, then the rest, quieter.
const KEYS_MAIN := {"pieces": "Click a piece: add it    Right click: take it out    Q: seal    Esc or Backspace: cancel",
	"ink": "Draw with the mouse    Right click: erase    Q: seal    Esc or Backspace: cancel"}
const KEYS_MORE := {"pieces": "Tab: draw by hand    Z: undo    X: clear    E: examples    1-5: chain    - = 0: mana",
	"ink": "Tab: use pieces    Z: undo    X: clear    E: examples    1-5: chain    - = 0: mana"}
const EXAMPLE_TAG := "Example: %s"   ## the header's right end while an example seal is on the board (run 239)
const EXAMPLE_TAG_SIZE := 18
const SLOT_NUMBER_SIZE := 12    ## a chain button's slot number when its cost shows under it (run 266)
const SLOT_COST_SIZE := 10      ## ...and that cost, small, bottom right
const NEW_TAG := "new"         ## after a word learned this run and not used yet (run 231)
const NEW_TAG_SIZE := 12
const KEYS_SIZE := 14
const KEYS_GAP := 28.0
const PIECES := [
	["arrow", "Line out: it flies.", "Click to add a bolt. Drag its tip to aim."],
	["row", "Line through: a row of 5.", "Click to add. Drag it to turn the row."],
	["ward", "Ring inside: it waits.", "A ward, set off by whoever steps in."],
	["dot", "Dot: once more.", "Each click adds a pulse."],
	["eye", "Eye: it seeks.", "It finds the nearest creature."],
	["token", "Chain a slot:", "Pick one, or press 1 to 5."],
]

## A piece's name in the cost line's "with ..." (stamps use their title, essences their name).
const PIECE_NAMES := {"arrow": "another line out", "row": "another row", "ward": "a ward ring", "dot": "another dot", "eye": "an eye"}

## The "how it behaves" column: a tiny example seal, a headline and a line of detail for each mark.
const BEHAVIOURS := [
	[{"fire": 1, "arrows": [0.0]}, "A line out: it flies.", "Up is where you look. More lines, more bolts."],
	[{"fire": 1, "rows": [90.0]}, "A line right through: a row.", "Laid the way the line runs."],
	[{"fire": 1, "ward": true}, "A ring inside: it waits.", "A ward, set off by whoever steps in."],
	[{"fire": 1, "dots": 2}, "Dots: again and again.", "One more pulse for each dot."],
	[{"fire": 1, "eye": true}, "A small loop: it seeks.", "It finds the nearest creature."],
	[{"fire": 1, "tokens": [0]}, "Keys 1 to 5: chain a slot.", "That seal goes off from where this one does."],
]


## The left column's line under the essences, and the space between its blocks.
const LEFT_HINT := "More marks make it bigger, up to four. Two different essences blend into a new element."
const LEFT_GAP := 14.0
## Said once per column in a wave run, instead of "scroll not found" under every locked row.
const LOCKED_NOTE := "Dimmed: find them in waves."
## The right column's header, beside which LOCKED_NOTE sits in a wave run.
const BEHAVIOURS_HEADER := "Around it: how it behaves"
## Run 153 (loop/BOARD_PLAN.md slice B: the columns quieter): each essence and behaviour shows
## its name only, in the middle of its row; its line of help shows under the stamps while the
## mouse is over it (help_at), where the stamps' help already shows.
const ESSENCE_NAME_SIZE := 16
const ESSENCE_NAME_DROP := 26.0   ## from a row's top line (y) to the name's baseline
const PIECE_NAME_SIZE := 15
const PIECE_NAME_DROP := 20.0

## How the lesson points at what to click (pieces mode, while a lesson is not yet passed):
## a pulsing outline in this colour, this thick, beating this fast (times a second).
const POINT_COLOR := Color(0.5, 0.95, 0.55)
const POINT_WIDTH := 2.5
const POINT_RATE := 1.6


## The pieces the running lesson still wants that the seal does not have yet, as
## [{"kind", "value"}] in the board's own terms (essence/value, arrow, row, dot, ward, eye,
## token, stamp/value). Empty in ink mode, with no lesson, or once it is passed.
static func wanted(board: Control) -> Array:
	if board._mode != "pieces" or board._lesson < 0 or board._lesson_passed() or board._tutorial == null:
		return []
	var want: Dictionary = board._tutorial.example(board._slot)
	var have: Dictionary = board._recipe
	var out: Array = []
	for essence in Seal.ESSENCE_ORDER:
		if want[essence] > have.get(essence, 0):
			out.append({"kind": "essence", "value": essence})
	for pair in [["arrow", "arrows"], ["row", "rows"]]:
		if want[pair[1]].size() > have[pair[1]].size():
			out.append({"kind": pair[0], "value": null})
	if want["dots"] > have["dots"]:
		out.append({"kind": "dot", "value": null})
	for kind in ["ward", "eye"]:
		if want[kind] and not have[kind]:
			out.append({"kind": kind, "value": null})
	if want["tokens"].size() > have["tokens"].size():
		out.append({"kind": "token", "value": null})
	for stamp in Seal.TRAITS:
		if want[stamp] and not have[stamp]:
			out.append({"kind": "stamp", "value": stamp})
	return out


## A pulsing outline round `box` if `piece` is one the lesson wants.
static func point_at(board: Control, box: Rect2, piece: Dictionary, wants: Array) -> void:
	if not wants.has(piece):
		return
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * POINT_RATE)
	board.draw_rect(box.grow(2.0 + beat * 2.0), Color(POINT_COLOR, 0.45 + 0.55 * beat), false, POINT_WIDTH)


static func essence_box(board: Control, layout: Vector2, i: int) -> Rect2:
	return Rect2(layout + Vector2(-4.0, 31.0 + i * 43.0), Vector2(board.LEFT_WIDTH - 4.0, 41.0))


static func piece_box(board: Control, right: Vector2, i: int) -> Rect2:
	return Rect2(right + Vector2(-4.0, 11.0 + i * 36.0), Vector2(board.RIGHT_WIDTH + 4.0, 35.0))


static func token_box(board: Control, right: Vector2, i: int, slot: int) -> Rect2:
	return Rect2(right + Vector2(board.RIGHT_WIDTH - (Spellbook.SLOT_COUNT - slot) * 32.0, 13.0 + i * 36.0), Vector2(29.0, 29.0))


## Left of the board: the six essences.
static func draw_essences(board: Control, at: Vector2) -> void:
	board._text(at + Vector2(0, 16), "Inside: what it is made of", 16, board.INK)
	var y := 30.0
	var hover = BoardMouse.palette_at(board, board._mouse)
	var wants := wanted(board)
	for essence in Seal.ESSENCE_ORDER:
		point_at(board, essence_box(board, at, Seal.ESSENCE_ORDER.find(essence)), {"kind": "essence", "value": essence}, wants)
		if board._mode == "pieces":
			var box := essence_box(board, at, Seal.ESSENCE_ORDER.find(essence))
			board.draw_rect(box, Color(1, 1, 1, 0.1 if hover.get("value") == essence else 0.04))
			if board._recipe.get(essence, 0) > 0:
				board.draw_rect(box, Color(Seal.COLORS[essence], 0.7), false, 1.5)
				board._text(box.position + Vector2(box.size.x - 30.0, 26.0), "x%d" % board._recipe[essence], 15, Seal.COLORS[essence])
		SealArt.glyph(board, essence, at + Vector2(18, y + 20), 26.0, Seal.COLORS[essence], 2.4)
		var known = board._book.knows(essence)
		if not known:
			draw_locked(board, essence_box(board, at, Seal.ESSENCE_ORDER.find(essence)))
		board._text(at + Vector2(46, y + ESSENCE_NAME_DROP), essence.capitalize(), ESSENCE_NAME_SIZE, Color(Seal.COLORS[essence], 1.0 if known else 0.45), board.LEFT_WIDTH - 50.0 - 34.0)
		if board._book.is_fresh(essence):
			new_tag(board, at + Vector2(46 + board._font.get_string_size(essence.capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, ESSENCE_NAME_SIZE).x + 8.0, y + ESSENCE_NAME_DROP))
		y += 43.0
	y += 16.0
	var width: float = board.LEFT_WIDTH - 8.0
	if not Seal.ESSENCE_ORDER.all(func(e): return board._book.knows(e)):
		y += _para_height(board, at + Vector2(0, y), LOCKED_NOTE, board.SMALL, board.LOCKED, width, 2) + 2.0
	y += _para_height(board, at + Vector2(0, y), LEFT_HINT, board.SMALL, board.MUTED, width, 3) + LEFT_GAP
	# (What this seal is made of is on its card, top right: sigil/seal_card.gd, run 148.)
	var found: Array = board._book.notes["found"]
	board._text(at + Vector2(0, y), "Blends found: %d of %d" % [found.size(), Elements.BLENDS.size()], 13, board.INK, board.LEFT_WIDTH - 8.0)
	var bottom := y + 4.0
	if not found.is_empty():
		var names := ", ".join(found.map(func(blend): return Elements.INFO[blend]["name"].to_lower()))
		board._para(at + Vector2(0, y + 15), names, board.SMALL - 1, board.MUTED, board.LEFT_WIDTH - 8.0, 4)
		bottom = y + 15.0 + board._font.get_multiline_string_size(names, HORIZONTAL_ALIGNMENT_LEFT, board.LEFT_WIDTH - 8.0, board.SMALL - 1, 4).y - (board.SMALL - 1)
	board.left_bottom = at.y + bottom   # the reading starts below this (BoardLayout.reading_place)


## A paragraph, drawn; returns how tall it came out (a line's baseline to the next block).
static func _para_height(board: Control, at: Vector2, text: String, size: int, color: Color, width: float, lines: int) -> float:
	board._para(at, text, size, color, width, lines)
	return board._font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size, lines).y


## Greys out something the mage has no scroll for yet (wave runs only). The row then shows
## only its dimmed name; LOCKED_NOTE says once per column why.
static func draw_locked(board: Control, box: Rect2) -> void:
	board.draw_rect(box, Color(0.04, 0.05, 0.08, 0.78))


## Right of the board, under the map: the marks that change how a seal behaves.
static func draw_behaviours(board: Control, at: Vector2) -> void:
	board._text(at + Vector2(0, 4), BEHAVIOURS_HEADER, 16, board.INK)
	if not PIECES.all(func(piece): return board._book.knows(piece[0])):
		var note_width: float = board._font.get_string_size(LOCKED_NOTE, HORIZONTAL_ALIGNMENT_LEFT, -1, board.SMALL).x
		# The header's own width is the room the note has; past that it would run into it.
		var room_left: float = board.RIGHT_WIDTH - board._font.get_string_size(BEHAVIOURS_HEADER + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		board._text(at + Vector2(board.RIGHT_WIDTH - note_width, 4), LOCKED_NOTE, board.SMALL, board.LOCKED, room_left)
	var y := 14.0
	var hover = BoardMouse.palette_at(board, board._mouse)
	var wants := wanted(board)
	for i in BEHAVIOURS.size():
		var example: Dictionary = board._examples[i]
		var known = board._book.knows(PIECES[i][0])
		if board._mode == "pieces" and known:
			var kind: String = PIECES[i][0]
			point_at(board, piece_box(board, at, i), {"kind": kind, "value": null}, wants)
			var have := 0
			match kind:
				"arrow": have = board._recipe["arrows"].size()
				"row": have = board._recipe["rows"].size()
				"dot": have = board._recipe["dots"]
				"ward", "eye": have = 1 if board._recipe[kind] else 0
			var box := piece_box(board, at, i)
			if kind != "token":
				board.draw_rect(box, Color(1, 1, 1, 0.1 if hover.get("kind") == kind else 0.04))
				if have > 0:
					board.draw_rect(box, Color(board.GOOD, 0.7), false, 1.5)
					board._text(box.position + Vector2(box.size.x - 34.0, 23.0), "on" if kind in ["ward", "eye"] else "x%d" % have, 14, board.GOOD)
			else:
				for slot in Spellbook.SLOT_COUNT:
					var slot_box := token_box(board, at, i, slot)
					var mine = slot == board._slot
					var held: int = board._recipe["tokens"].count(slot)
					board.draw_rect(slot_box, Color(1, 1, 1, 0.03 if mine else 0.16 if hover == {"kind": "token", "value": slot} else 0.07))
					board.draw_rect(slot_box, Color(board.GOOD, 0.8) if held > 0 else Color(board.EDGE, 0.5 if mine else 1.0), false, 1.5)
					var cost := slot_cost(board, slot)
					if cost == "":
						board._text(slot_box.position + Vector2(10.0, 20.0), str(slot + 1), 14, Color(board.MUTED, 0.4) if mine else board.INK)
					else:   # run 266: the slot's own cost, small, under its number (what chaining it adds)
						board._text(slot_box.position + Vector2(4.0, 13.0), str(slot + 1), SLOT_NUMBER_SIZE, board.INK)
						var w: float = board._font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, SLOT_COST_SIZE).x
						board._text(slot_box.end - Vector2(w + 3.0, 4.0), cost, SLOT_COST_SIZE, board.MUTED)
		SealArt.draw(board, example["marks"], example["reading"], at + Vector2(0, y - 2), 36.0 / InkReader.CANVAS, 0.55, board._book.slots)
		if not known:
			draw_locked(board, piece_box(board, at, i))
		# Room for the text: up to the slot buttons on the chain row, else up to the "x2" count.
		var room = board.RIGHT_WIDTH - 46.0 - (Spellbook.SLOT_COUNT * 32.0 + 4.0 if PIECES[i][0] == "token" and board._mode == "pieces" and known else 40.0)
		var headline: String = PIECES[i][1] if board._mode == "pieces" else BEHAVIOURS[i][1]
		board._text(at + Vector2(46, y + PIECE_NAME_DROP), headline if known else headline.trim_suffix(":"), PIECE_NAME_SIZE, board.INK if known else Color(board.INK, 0.45), room)
		var said: float = board._font.get_string_size(headline, HORIZONTAL_ALIGNMENT_LEFT, -1, PIECE_NAME_SIZE).x
		if known and board._book.is_fresh(PIECES[i][0]) and said + 50.0 < room:
			new_tag(board, at + Vector2(46 + said + 8.0, y + PIECE_NAME_DROP))
		y += 36.0
	StampRow.draw(board, at, board.RIGHT_WIDTH, board._reading["recipe"], board._mouse, board._book, help_at(board, at))
	for k in Seal.TRAITS.size():
		point_at(board, StampRow.box(at, k, board.RIGHT_WIDTH), {"kind": "stamp", "value": StampRow.order()[k]}, wants)


## Run 231: a small gold "new" tag (NEW_TAG) after a name, for a word learned this run that no
## seal has used yet. `at` is the name's baseline end.
static func new_tag(board: Control, at: Vector2) -> void:
	var w: float = board._font.get_string_size(NEW_TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, NEW_TAG_SIZE).x
	var box := Rect2(at + Vector2(0, -NEW_TAG_SIZE - 1.0), Vector2(w + 8.0, NEW_TAG_SIZE + 5.0))
	board.draw_rect(box, Look.GOLD)
	board._text(Vector2(box.position.x + 4.0, at.y + 1.0), NEW_TAG, NEW_TAG_SIZE, Look.SHADE)


## The line of help for the essence or behaviour under the mouse (either mode), or "".
## `right` is where the behaviours column starts. Shown under the stamps (StampRow.draw).
static func help_at(board: Control, right: Vector2) -> String:
	var layout: Vector2 = BoardLayout.layout_origin(board)
	for i in Seal.ESSENCE_ORDER.size():
		if essence_box(board, layout, i).has_point(board._mouse):
			var essence: String = Seal.ESSENCE_ORDER[i]
			if not board._book.knows(essence):
				return "%s: no scroll for this yet. Find it in waves." % essence.capitalize()
			return "%s: %s. More marks make it bigger, up to four." % [essence.capitalize(), Elements.INFO[essence]["note"]]
	for i in PIECES.size():
		if piece_box(board, right, i).has_point(board._mouse):
			if not board._book.knows(PIECES[i][0]):
				return "No scroll for this yet. Find it in waves."
			var words: Array = PIECES[i] if board._mode == "pieces" else BEHAVIOURS[i]
			return "%s %s" % [words[1], words[2]]
	return ""


## Under everything: what the seal will do, in words, its cost, and what is still missing.
static func draw_reading(board: Control, at: Vector2, width: float) -> void:
	var recipe = board._reading["recipe"]
	var y := 0.0
	if Seal.is_complete(recipe):
		var text := SealWords.describe(recipe)
		board._para(at, text, 16, board.INK, width, 3)
		y += board._font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, 16, 3).y + 4.0
		var numbers := ""   # the numbers are on the seal's card now (sigil/seal_card.gd)
		var cost = Seal.cost(recipe, board._recipes(), board._slot)
		var affordable: bool = board._book.unlimited or cost <= board._book.mana_max
		var holding = "unlimited mana" if board._book.unlimited else "you can hold %d; press = for more" % int(board._book.mana_max)
		var cost_text := "Costs %d mana%s (%s)." % [cost, cost_preview(board, cost), holding]
		var cost_width: float = board._font.get_string_size(cost_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var numbers_width: float = board._font.get_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, SealNumbers.SIZE).x
		var beside := numbers != "" and cost_width + SealNumbers.BESIDE_GAP + numbers_width <= width
		if numbers != "" and not beside:   # its own line, between the words and the cost
			board._para(at + Vector2(0, y), numbers, SealNumbers.SIZE, SealNumbers.COLOR, width, SealNumbers.LINES)
			y += board._font.get_multiline_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, width, SealNumbers.SIZE, SealNumbers.LINES).y + 2.0
		board._text(at + Vector2(0, y), cost_text, 13, board.GOOD if affordable else board.BAD, width)
		if beside:   # a wide reading has room for them on the cost's line
			board._text(at + Vector2(cost_width + SealNumbers.BESIDE_GAP, y), numbers, SealNumbers.SIZE, SealNumbers.COLOR, numbers_width + 2.0)
		y += 19.0
	else:
		board._text(at, "This seal does nothing yet.", 16, board.MUTED)
		y += 21.0
	for line in board._reading["notes"].slice(0, 2):
		board._text(at + Vector2(0, y), "- " + line, 13, board.WARN, width)
		y += 18.0
	if board._status != "":
		board._para(at + Vector2(0, y), board._status, 13, board.MUTED, width, 2)
		y += board._font.get_multiline_string_size(board._status, HORIZONTAL_ALIGNMENT_LEFT, width, 13, 2).y - 13.0
	board.reading_bottom = at.y + y + 4.0   # the last line's baseline, and a little for the letters below it


## What a click would do to the cost, after "Costs N mana": with a piece under the mouse,
## what the seal would cost with it added ("; with Frost, 14"); otherwise what one size
## bigger would cost ("; one size bigger, 14"). "" when there is nothing to say.
static func cost_preview(board: Control, cost: int) -> String:
	if board._mode != "pieces":
		return ""
	var hover: Dictionary = BoardMouse.palette_at(board, board._mouse)
	var kind: String = hover.get("kind", "")
	var value = hover.get("value")
	var label := ""
	if kind != "" and not board._book.knows(value if kind in ["essence", "stamp"] else kind):
		return ""
	if kind == "":   # nothing under the mouse: one size bigger, if it can grow
		var kinds := Seal.essences_of(board._recipe)
		if kinds.is_empty():
			return ""
		kind = "essence"
		value = kinds[0]
		label = "one size bigger"
	var tried: Dictionary = board._recipe.duplicate(true)
	SealPieces.add(tried, kind, value, null, board._slot)
	if tried == board._recipe or not Seal.is_complete(tried):
		return ""
	var then: int = Seal.cost(tried, board._recipes(), board._slot)
	if then == cost:
		return ""
	if label == "":
		label = "with " + (Elements.INFO[value]["name"] if kind == "essence" else Seal.TRAITS[value]["title"] if kind == "stamp" else PIECE_NAMES.get(kind, kind) if kind != "token" else "slot %d chained" % (value + 1))
	return "; %s, %d" % [label, then]


## What slot `slot`'s seal costs, for its chain button ("" for this board's own slot, an empty
## one, or one with no scroll for chains yet).
static func slot_cost(board: Control, slot: int) -> String:
	if slot == board._slot or slot >= board._book.slots.size():
		return ""
	var held: Dictionary = board._book.slots[slot]
	return str(held["cost"]) if held["tree"] != null else ""


## Above everything: the slot (and the lesson, if one is running) and the keys.
static func draw_header(board: Control, layout: Vector2, full_width: float) -> void:
	if board._lesson >= 0:
		var lesson: Dictionary = Tutorial.LESSONS[board._lesson]
		board._text(layout + Vector2(0, -44), "Slot %d   Lesson %d of %d: %s" % [board._slot + 1, board._lesson + 1, Tutorial.LESSONS.size(), lesson["title"]], 20, board.GOOD, full_width)
		board._text(layout + Vector2(0, -27), ("Done: Enter seals it.   " + lesson["why"]) if board._lesson_passed() else lesson["place" if board._mode == "pieces" else "do"], 14, board.INK if not board._lesson_passed() else board.GOOD, full_width)
	else:
		board._text(layout + Vector2(0, -38), "Inscription: slot %d" % (board._slot + 1), 24, Look.GOLD)
	# Run 239: an example seal still as loaded is named at the right, so it is clear the slot holds it until sealed.
	var shown: String = board.example_shown()
	if shown != "":
		var tag: String = EXAMPLE_TAG % shown
		var w: float = board._font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, EXAMPLE_TAG_SIZE).x
		board._text(layout + Vector2(full_width - w, -38), tag, EXAMPLE_TAG_SIZE, Look.GOLD)
	# The keys: the few everyone needs, bright; the rest after them, quieter (loop/BOARD_PLAN.md slice D).
	var main: String = KEYS_MAIN[board._mode]
	board._text(layout + Vector2(0, -8), main, KEYS_SIZE, board.INK, full_width)
	var after: float = board._font.get_string_size(main, HORIZONTAL_ALIGNMENT_LEFT, -1, KEYS_SIZE).x + KEYS_GAP
	board._text(layout + Vector2(after, -8), KEYS_MORE[board._mode], 13, board.MUTED, full_width - after)


## What an empty board says to do first ("" once something is on it).
static func empty_hint(board: Control) -> String:
	if board._mode == "pieces":
		return "Click an essence on the left to begin" if Seal.essence_count(board._recipe) == 0 and board._recipe["tokens"].is_empty() else ""
	if not board._marks.is_empty() or not board._stroke.is_empty():
		return ""
	return "Trace the faint seal, circle first" if board._lesson >= 0 else "Draw a circle to begin"
