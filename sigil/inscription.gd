extends Control
## The inscription board: where the mage makes a seal.
##
## While it is open the world is paused. There are two ways to work, and Tab
## switches between them:
##   pieces  click or drag essences and behaviours onto the circle; drag a
##           line's tip to aim it. Nothing has to be drawn. (The default.)
##   ink     draw every mark freehand with the left mouse button.
## Both end up as the same marks, so everything else in the game is the same.
##
## Next to the drawing, the board always shows what the seal will do: a few
## plain sentences and a small map seen from above. That live answer is how
## the language is learned; the two side columns are the whole vocabulary.
##
## This script only handles drawing and display. Reading the ink is done by
## InkReader, and what a reading means is decided by Seal.

## Sent when the mage seals the drawing.
signal sealed(marks: Array)

const INK := Color(0.9, 0.91, 0.94)
const MUTED := Color(0.62, 0.65, 0.72)
const WARN := Color(0.9, 0.72, 0.32)
const GOOD := Color(0.5, 0.82, 0.5)
const BAD := Color(0.95, 0.5, 0.45)
const PANEL := Color(0.07, 0.08, 0.12, 0.96)
const EDGE := Color(0.3, 0.33, 0.42)

const LEFT_WIDTH := 232.0
const RIGHT_WIDTH := 400.0
const GAP := 20.0
## The map is drawn at this many pixels per metre.
const MAP_SCALE := 8.5
## On the map: how far ahead the mage is looking, and how far a chained seal's bolts fly (metres).
const MAP_LOOK_DISTANCE := 5.0
const MAP_CHAIN_REACH := 6.0

## In pieces mode: the same six behaviours as things to click. [kind, headline, detail]
const PIECES := [
	["arrow", "Line out: it flies.", "Click to add a bolt. Drag its tip to aim."],
	["row", "Line through: a row of 5.", "Click to add. Drag it to turn the row."],
	["ward", "Ring inside: it waits.", "A ward, set off by whoever steps in."],
	["dot", "Dot: once more.", "Each click adds a pulse."],
	["eye", "Eye: it seeks.", "It finds the nearest creature."],
	["token", "Chain a slot:", "Pick one, or press 1 to 5."],
]
const MAX_MARKS := 4      ## essence marks in one seal (pieces mode): small, wide, huge, vast
const MAX_ARROWS := 12
const MAX_ROWS := 3
const MAX_DOTS := 6
const MAX_TOKENS := 3
## The stamped behaviour marks sit in a row of buttons under the six behaviours.
const STAMP_TOP := 232.0
const STAMP_WIDTH := 77.0
const AIM_STEP := 15.0    ## dragged lines snap to this many degrees
## Where a new line out points: straight ahead first, then fanning out.
const ARROW_ANGLES := [0.0, -30.0, 30.0, -60.0, 60.0, -90.0, 90.0, 180.0, -120.0, 120.0, -150.0, 150.0]

## The "how it behaves" column: a tiny example seal, a headline and a line of detail for each mark.
const BEHAVIOURS := [
	[{"fire": 1, "arrows": [0.0]}, "A line out: it flies.", "Up is where you look. More lines, more bolts."],
	[{"fire": 1, "rows": [90.0]}, "A line right through: a row.", "Laid the way the line runs."],
	[{"fire": 1, "ward": true}, "A ring inside: it waits.", "A ward, set off by whoever steps in."],
	[{"fire": 1, "dots": 2}, "Dots: again and again.", "One more pulse for each dot."],
	[{"fire": 1, "eye": true}, "A small loop: it seeks.", "It finds the nearest creature."],
	[{"fire": 1, "tokens": [0]}, "Keys 1 to 5: chain a slot.", "That seal goes off from where this one does."],
]

var _book: Spellbook            ## the spellbook being edited
var _slot := 0                  ## which of its slots
var _marks: Array = []          ## what is drawn
var _history: Array = []        ## earlier versions of _marks, for undo
var _reading: Dictionary = {}   ## InkReader.read(_marks)
var _stroke: Array = []         ## the stroke being drawn right now (canvas units)
var _drawing := false
var _settling: Array = []       ## the last raw stroke, shown fading while the ink settles
var _settle_time := 0.0
var _status := ""               ## one line about the last stroke
var _pointer := Vector2(-1, -1) ## where the mouse is, in canvas units
var _font: Font
var _examples: Array = []       ## the tiny example seals for the behaviours column
var _tutorial: Tutorial         ## the lessons, if the level has them
var _lesson := -1               ## the lesson being drawn for (-1 = none)
var _ghost_marks: Array = []    ## the lesson's example seal, shown faintly to trace
var _ghost := Control.new()     ## draws it (a separate node so it can be made faint as a whole)
var _example := -1              ## which of Seal.EXAMPLES was loaded last (E steps through them)
var _opened_with = null         ## the seal's recipe as it was when the board opened
var _mode := "pieces"           ## "pieces" or "ink"
var _recipe: Dictionary = {}    ## pieces mode: what the seal holds. The marks are laid out from this.
var _carry: Dictionary = {}     ## pieces mode: the piece picked up from a side column {"kind", "value"}
var _grab: Dictionary = {}      ## pieces mode: the line being turned {"list": "arrows" or "rows", "i"}
var _mouse := Vector2(-1, -1)   ## where the mouse is, on screen


func _ready() -> void:
	add_to_group("inscription")
	_font = ThemeDB.fallback_font
	for behaviour in BEHAVIOURS:
		var marks := InkReader.ink_for(Seal.recipe(behaviour[0]))
		_examples.append({"marks": marks, "reading": InkReader.read(marks)})
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.modulate = Color(1, 1, 1, 0.38)
	_ghost.draw.connect(_draw_ghost)
	add_child(_ghost)
	hide()


## Opens the board on one of the spellbook's slots.
func open(book: Spellbook, slot: int) -> void:
	_book = book
	_slot = slot
	_marks = book.slots[slot]["marks"].duplicate(true)
	_history.clear()
	_stroke.clear()
	_drawing = false
	_status = ""
	# The board always opens on the slot's own seal, so work is never lost. During a
	# lesson, the lesson's seal is shown faintly whenever the circle is empty.
	_tutorial = get_tree().get_first_node_in_group("tutorial") as Tutorial
	_lesson = _tutorial.index() if _tutorial != null and _tutorial.running() else -1
	_ghost_marks = []
	if _lesson >= 0:
		_ghost_marks = InkReader.ink_for(_tutorial.example(slot))
		if not _marks.is_empty():
			_status = "This slot already holds a seal. Change it to fit the lesson, or press X to empty it and see the example."
	_mode = book.notes.get("board", "pieces")
	Sound.ui(self, "ui_open", -6.0)
	_carry = {}
	_grab = {}
	_reread()
	_adopt_recipe()
	if _mode == "pieces" and _marks.is_empty():
		_marks = InkReader.ink_for(_recipe)   # pieces always sit in a circle
		_reread()
	_opened_with = _reading["recipe"].duplicate(true) if _reading["recipe"] != null else null
	show()
	get_tree().call_group("hud", "hide")  # the HUD would show through the board
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close(keep: bool) -> void:
	# In a wave run a seal can only use the words the mage has found scrolls for.
	var missing: Array = _book.unknown_in(_reading["recipe"]) if keep else []
	if not missing.is_empty():
		_status = "You have not found the scroll for %s yet. Take it out, or press Esc." % " or ".join(missing.map(func(word): return _word_name(word)))
		Sound.ui(self, "ui_error", -8.0)
		queue_redraw()
		return
	hide()
	get_tree().call_group("hud", "show")
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sound.ui(self, "ui_seal" if keep and Seal.is_complete(_reading["recipe"]) else "ui_open", -6.0, 1.0 if keep else 0.8)
	if keep:
		sealed.emit(_marks)


func _reread() -> void:
	_reading = InkReader.read(_marks)
	queue_redraw()
	_ghost.queue_redraw()


# --- Pieces mode ----------------------------------------------------------------------

## Takes whatever is on the board now as the recipe that pieces are added to and taken from.
func _adopt_recipe() -> void:
	var read = _reading["recipe"]
	_recipe = read.duplicate(true) if read != null else Seal.empty_recipe()


## Lays the marks out afresh from the recipe.
func _relay() -> void:
	_marks = InkReader.ink_for(_recipe)
	_reread()


## Tab: the other way of working. The seal on the board is kept.
func _switch_mode() -> void:
	_mode = "ink" if _mode == "pieces" else "pieces"
	_book.set_note("board", _mode)
	_carry = {}
	_grab = {}
	if _mode == "pieces":
		_adopt_recipe()
		if _marks.is_empty():
			_relay()
		_status = "Pieces: click or drag them onto the circle. Tab goes back to drawing by hand."
	else:
		_status = "Ink: draw every mark by hand. Tab goes back to pieces."
	queue_redraw()


## The centre of the tidy circle that pieces sit in, in canvas units (must match InkReader.ink_for).
func _seal_center() -> Vector2:
	return Vector2(InkReader.CANVAS / 2.0, InkReader.CANVAS / 2.0 + 8.0)


## Which way `p` is from the centre of the circle, in degrees from straight up, snapped.
func _angle_at(p: Vector2) -> float:
	var d := p - _seal_center()
	return wrapf(snappedf(rad_to_deg(atan2(d.x, -d.y)), AIM_STEP), -180.0, 180.0)


## What a locked word is called on the board.
func _word_name(word: String) -> String:
	return {"row": "a line through", "ward": "a ring inside", "dot": "dots", "eye": "the eye", "token": "chaining"}.get(word, word)


## Adds one piece to the seal. `at` is where it was dropped on the canvas (null if it was only clicked).
func _add_piece(kind: String, value = null, at = null) -> void:
	var word: String = value if kind in ["essence", "stamp"] else kind
	if not _book.knows(word):
		_status = "You have not found the scroll for %s yet." % _word_name(word)
		Sound.ui(self, "ui_error", -8.0)
		queue_redraw()
		return
	var before := _recipe.duplicate(true)
	match kind:
		"essence":
			var kinds := Seal.essences_of(_recipe)
			if not value in kinds and kinds.size() >= 2:
				_status = "A seal blends two essences at most. Right-click one in the circle to take it out."
			elif Seal.essence_count(_recipe) >= MAX_MARKS:
				_status = "%d marks is as much as one seal holds." % MAX_MARKS
			else:
				_recipe[value] += 1
				var element := Seal.element_of(_recipe)
				var parts := Elements.parts_of(element)
				_status = ("%s: %s." % [value.capitalize(), Elements.INFO[element]["note"]] if parts.is_empty()
					else "%s and %s blend into %s: %s." % [parts[0].capitalize(), parts[1], Elements.INFO[element]["name"].to_lower(), Elements.INFO[element]["note"]])
		"arrow":
			if _recipe["arrows"].size() >= MAX_ARROWS:
				_status = "%d lines out is the most a seal takes." % MAX_ARROWS
			else:
				var angle := 0.0
				if at != null and at.distance_to(_seal_center()) > 40.0:
					angle = _angle_at(at)
				else:
					for candidate in ARROW_ANGLES:
						if not _recipe["arrows"].has(candidate):
							angle = candidate
							break
				_recipe["arrows"].append(angle)
				_status = "A line out: the spell flies that way. Drag its tip to aim. Up is where you look."
		"row":
			if _recipe["rows"].size() >= MAX_ROWS:
				_status = "%d rows is the most a seal takes." % MAX_ROWS
			else:
				_recipe["rows"].append([90.0, 0.0, 45.0][_recipe["rows"].size()])
				_status = "A line right through: five bursts in a row along it. Drag it to turn the row."
		"ward":
			_recipe["ward"] = not _recipe["ward"]
			_status = "A ring inside: the spell waits on the ground." if _recipe["ward"] else "Ward taken out."
		"stamp":
			_recipe[value] = not _recipe[value]
			_status = "%s: %s" % [Seal.TRAITS[value]["title"], Seal.TRAITS[value]["text"]] if _recipe[value] else "%s taken out." % Seal.TRAITS[value]["title"]
		"eye":
			_recipe["eye"] = not _recipe["eye"]
			_status = "An eye: the spell seeks the nearest creature." if _recipe["eye"] else "Eye taken out."
		"dot":
			if _recipe["dots"] >= MAX_DOTS:
				_status = "%d dots is the most a seal takes." % MAX_DOTS
			else:
				_recipe["dots"] += 1
				_status = "A dot: one more pulse."
		"token":
			if value == _slot:
				_status = "A seal cannot hold itself. Chain one of the other slots."
			elif _recipe["tokens"].size() >= MAX_TOKENS:
				_status = "Three chained seals is the most one seal takes."
			else:
				_recipe["tokens"].append(value)
				_status = "Slot %d's seal is chained in: it goes off from wherever this one does." % (value + 1)
	if _recipe == before:
		Sound.ui(self, "ui_error", -8.0)
		queue_redraw()
		return
	Sound.ui(self, "ui_click", -4.0)
	_history.append(_marks.duplicate(true))
	_relay()


## Takes one piece of a kind out of the seal (the last one added).
func _remove_piece(kind: String, value = null, index := -1) -> void:
	var before := _recipe.duplicate(true)
	match kind:
		"essence":
			_recipe[value] = maxi(_recipe[value] - 1, 0)
		"arrow", "row":
			var list: Array = _recipe["arrows" if kind == "arrow" else "rows"]
			if not list.is_empty():
				list.remove_at(index if index >= 0 and index < list.size() else list.size() - 1)
		"ward", "eye":
			_recipe[kind] = false
		"stamp":
			_recipe[value] = false
		"dot":
			_recipe["dots"] = maxi(_recipe["dots"] - 1, 0)
		"token":
			var tokens: Array = _recipe["tokens"]
			if value != null and tokens.has(value):
				tokens.remove_at(tokens.rfind(value))
			elif value == null and not tokens.is_empty():
				tokens.pop_back()
	if _recipe == before:
		_status = "There is none of that in the seal."
		queue_redraw()
		return
	_history.append(_marks.duplicate(true))
	_status = "Taken out."
	Sound.ui(self, "ui_click", -6.0, 0.75)
	_relay()


## Pieces mode, right click on the circle: takes out the piece under the mouse.
func _remove_mark_at(p: Vector2) -> void:
	var i := _mark_near(p)
	if i < 0:
		_status = "Nothing to take out there. Right-click right on a piece."
		queue_redraw()
		return
	var mark: Dictionary = _marks[i]
	match _reading["roles"].get(mark["id"], ""):
		"essence": _remove_piece("essence", mark["rune"])
		"ward": _remove_piece("ward")
		"eye": _remove_piece("eye")
		"dot": _remove_piece("dot")
		"stamp": _remove_piece("stamp", mark["name"])
		"token": _remove_piece("token", mark["slot"])
		"arrow": _remove_piece("arrow", null, _line_index(i, "arrow"))
		"row": _remove_piece("row", null, _line_index(i, "row"))
		"ring":
			_status = "The circle stays. X clears everything in it."
			queue_redraw()
		_:
			# Something drawn by hand that means nothing: tidying the seal drops it.
			_history.append(_marks.duplicate(true))
			_status = "Taken out."
			_relay()


## The mark at `mark_index` is the how-many-th line with this role?
func _line_index(mark_index: int, role: String) -> int:
	var count := 0
	for i in mark_index:
		if _reading["roles"].get(_marks[i]["id"], "") == role:
			count += 1
	return count


## The line out or row under `p`, as {"list", "i"}, or {} if there is none.
func _line_near(p: Vector2) -> Dictionary:
	for i in _marks.size():
		var mark: Dictionary = _marks[i]
		var role: String = _reading["roles"].get(mark["id"], "")
		if mark["k"] == "line" and role in ["arrow", "row"] and Geometry2D.get_closest_point_to_segment(p, mark["a"], mark["b"]).distance_to(p) < 13.0:
			return {"list": "arrows" if role == "arrow" else "rows", "i": _line_index(i, role)}
	return {}


## Turns the line being dragged to follow the mouse.
func _turn_grabbed(p: Vector2) -> void:
	var d := p - _seal_center()
	if d.length() < 20.0:
		return
	var list: Array = _recipe[_grab["list"]]
	if _grab["i"] >= list.size():
		return
	# A line out points at the mouse. A row runs past the centre, so its middle follows the mouse instead.
	var angle := _angle_at(p) if _grab["list"] == "arrows" else wrapf(snappedf(rad_to_deg(atan2(-d.y, -d.x)), AIM_STEP), -180.0, 180.0)
	if list[_grab["i"]] != angle:
		list[_grab["i"]] = angle
		_relay()


## What is under the mouse in the side columns: {"kind", "value"} or {}.
func _palette_at(screen: Vector2) -> Dictionary:
	if _mode != "pieces":
		return {}
	var layout := _layout_origin()
	for i in Seal.ESSENCE_ORDER.size():
		if _essence_box(layout, i).has_point(screen):
			return {"kind": "essence", "value": Seal.ESSENCE_ORDER[i]}
	var right := _board_origin() + Vector2(_board_side() + GAP, 222.0)
	if _stamp_at(screen) != "":
		return {"kind": "stamp", "value": _stamp_at(screen)}
	for i in PIECES.size():
		if PIECES[i][0] == "token":
			for slot in Spellbook.SLOT_COUNT:
				if _token_box(right, i, slot).has_point(screen):
					return {"kind": "token", "value": slot}
		elif _piece_box(right, i).has_point(screen):
			return {"kind": PIECES[i][0], "value": null}
	return {}


func _stamp_box(right: Vector2, i: int) -> Rect2:
	return Rect2(right + Vector2(-4.0 + i * (STAMP_WIDTH + 4.0), STAMP_TOP), Vector2(STAMP_WIDTH, 32.0))


## Which stamp button is under the mouse ("" if none). The buttons work in both modes.
func _stamp_at(screen: Vector2) -> String:
	var right := _board_origin() + Vector2(_board_side() + GAP, 222.0)
	var names: Array = Seal.TRAITS.keys()
	for i in names.size():
		if _stamp_box(right, i).has_point(screen):
			return names[i]
	return ""


## Ink mode: a stamp button puts its mark into the drawing, or takes it out again.
func _toggle_stamp_ink(trait_name: String) -> void:
	if not _book.knows(trait_name):
		_status = "You have not found the scroll for %s yet." % trait_name
		Sound.ui(self, "ui_error", -8.0)
		queue_redraw()
		return
	_remember()
	var had := _marks.filter(func(mark): return mark["k"] == "stamp" and mark["name"] == trait_name)
	if had.is_empty():
		var count := _marks.filter(func(mark): return mark["k"] == "stamp").size()
		var ring = _reading["ring"]
		var middle: Vector2 = ring["c"] if ring != null else Vector2(200, 208)
		var reach: float = ring["r"] if ring != null else 118.0
		_marks.append(InkReader.stamp(trait_name, middle + Vector2((count - 2) * 30.0, reach * 0.76)))
		_status = "%s: %s" % [Seal.TRAITS[trait_name]["title"], Seal.TRAITS[trait_name]["text"]]
	else:
		_marks = _marks.filter(func(mark): return not (mark["k"] == "stamp" and mark["name"] == trait_name))
		_status = "%s taken out." % Seal.TRAITS[trait_name]["title"]
	Sound.ui(self, "ui_click", -4.0)
	_reread()


## E: loads the next example seal onto the board (sandbox only). Z brings back what was there.
func _load_example() -> void:
	if _book.in_run():
		_status = "The examples are for the sandbox."
		queue_redraw()
		return
	_example = (_example + 1) % Seal.EXAMPLES.size()
	var example: Dictionary = Seal.EXAMPLES[_example]
	_history.append(_marks.duplicate(true))
	_marks = InkReader.ink_for(Seal.recipe(example["seal"].duplicate(true)))
	_reread()
	_adopt_recipe()
	_status = "Example %d of %d, %s. %s  (E: next   Z: back to yours)" % [_example + 1, Seal.EXAMPLES.size(), example["name"], example["note"]]
	Sound.ui(self, "ui_click", -4.0)


func _essence_box(layout: Vector2, i: int) -> Rect2:
	return Rect2(layout + Vector2(-4.0, 31.0 + i * 43.0), Vector2(LEFT_WIDTH - 4.0, 41.0))


func _piece_box(right: Vector2, i: int) -> Rect2:
	return Rect2(right + Vector2(-4.0, 11.0 + i * 36.0), Vector2(RIGHT_WIDTH + 4.0, 35.0))


func _token_box(right: Vector2, i: int, slot: int) -> Rect2:
	return Rect2(right + Vector2(RIGHT_WIDTH - (Spellbook.SLOT_COUNT - slot) * 32.0, 13.0 + i * 36.0), Vector2(29.0, 29.0))


func _pieces_mouse(event: InputEventMouseButton) -> void:
	var p := _to_canvas(event.position)
	var under := _palette_at(event.position)
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not under.is_empty():
			_carry = under
		elif _on_canvas(p):
			_grab = _line_near(p)
			if not _grab.is_empty():
				_history.append(_marks.duplicate(true))
				if _recipe != _reading["recipe"]:
					_adopt_recipe()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if not _carry.is_empty():
			var piece := _carry
			_carry = {}
			# Let go over the circle, or without having left the piece: it goes in.
			if _on_canvas(p) or under == piece:
				_add_piece(piece["kind"], piece["value"], p if _on_canvas(p) else null)
		_grab = {}
		queue_redraw()
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if not under.is_empty():
			_remove_piece(under["kind"], under["value"])
		elif _on_canvas(p):
			_remove_mark_at(p)


## True once the drawing shows what the lesson asks for.
func _lesson_passed() -> bool:
	return _lesson >= 0 and Tutorial.passes(_lesson, _reading["recipe"])


## True if the seal on the board is not the one the board opened with.
func changed() -> bool:
	return _reading["recipe"] != _opened_with


func _draw_ghost() -> void:
	var recipe = _reading["recipe"]
	var holds_something: bool = recipe != null and (Seal.essence_count(recipe) > 0 or not recipe["tokens"].is_empty())
	if _lesson < 0 or _lesson_passed() or holds_something:
		return
	SealArt.draw(_ghost, _ghost_marks, InkReader.read(_ghost_marks), _board_origin(), _board_side() / InkReader.CANVAS, 1.0, _book.slots)


## Every slot's recipe, with this board's drawing standing in for the slot being edited.
func _recipes() -> Array:
	var all := _book.recipes()
	all[_slot] = _reading["recipe"]
	return all


# --- Where things are on screen ------------------------------------------------

## Side length of the square drawing area, in screen units.
func _board_side() -> float:
	return clampf(size.y - 250.0, 300.0, 440.0)


## Top-left corner of the whole layout (left column, board, right column).
func _layout_origin() -> Vector2:
	var total := LEFT_WIDTH + GAP + _board_side() + GAP + RIGHT_WIDTH
	return Vector2(maxf((size.x - total) / 2.0, 12.0), 74.0)


func _board_origin() -> Vector2:
	return _layout_origin() + Vector2(LEFT_WIDTH + GAP, 0)


func _to_screen(p: Vector2) -> Vector2:
	return _board_origin() + p * (_board_side() / InkReader.CANVAS)


func _to_canvas(p: Vector2) -> Vector2:
	return (p - _board_origin()) * (InkReader.CANVAS / _board_side())


func _on_canvas(p: Vector2) -> bool:
	return Rect2(0, 0, InkReader.CANVAS, InkReader.CANVAS).has_point(p)


# --- Input ------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key in [KEY_ENTER, KEY_KP_ENTER, KEY_Q]:
			# A lesson starts from an empty board. Sealing it still empty would wipe the slot, so that is a cancel.
			_close(true)
		elif key == KEY_ESCAPE:
			_close(false)
		elif key == KEY_Z:
			_undo()
		elif key == KEY_TAB:
			_switch_mode()
		elif key == KEY_E:
			_load_example()
		elif key == KEY_X:
			_remember()
			_marks.clear()
			_status = "Cleared."
			_reread()
			if _mode == "pieces":
				_adopt_recipe()
				_relay()
		elif key >= KEY_1 and key < KEY_1 + Spellbook.SLOT_COUNT:
			if _mode == "pieces":
				_add_piece("token", key - KEY_1)
			else:
				_stamp_token(key - KEY_1)
		elif key in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_EQUAL, KEY_KP_ADD]:
			_book.step_mana_max(1 if key in [KEY_EQUAL, KEY_KP_ADD] else -1)
			queue_redraw()
		elif key == KEY_0:
			_book.toggle_unlimited()
			queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and _mode == "pieces":
		_pieces_mouse(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _stamp_at(event.position) != "":
		_toggle_stamp_ink(_stamp_at(event.position))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var p := _to_canvas(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _on_canvas(p):
				_drawing = true
				_stroke = [p]
			elif not event.pressed and _drawing:
				_drawing = false
				_finish_stroke()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_erase_at(p)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_pointer = _to_canvas(event.position)
		_mouse = event.position
		if _mode == "pieces":
			if not _grab.is_empty():
				_turn_grabbed(_pointer)
			queue_redraw()
		elif _drawing and _pointer.distance_to(_stroke[_stroke.size() - 1]) >= 1.5:
			_stroke.append(_pointer)
			queue_redraw()


func _process(delta: float) -> void:
	if visible and _settle_time > 0.0:
		_settle_time -= delta
		queue_redraw()


func _remember() -> void:
	_history.append(_marks.duplicate(true))
	if _history.size() > 60:
		_history.pop_front()


func _undo() -> void:
	if _history.is_empty():
		_status = "Nothing to undo."
	else:
		_marks = _history.pop_back()
		_status = "Undone."
	_reread()
	if _mode == "pieces":
		_adopt_recipe()


## Reads the stroke that was just drawn and adds it to the drawing.
func _finish_stroke() -> void:
	var mark := InkReader.classify(_stroke)
	_settling = _stroke.duplicate()
	_settle_time = 0.7
	_stroke = []
	if mark.is_empty():
		queue_redraw()
		return
	_add_mark(mark)


## Chains another slot's seal into this one, where the mouse is.
func _stamp_token(slot: int) -> void:
	if slot == _slot:
		_status = "A seal cannot hold itself. Chain one of the other slots."
		queue_redraw()
		return
	var at := _pointer
	if not _on_canvas(at):
		at = Vector2(InkReader.CANVAS / 2.0, InkReader.CANVAS * 0.68)
	_add_mark(InkReader.token(slot, at))


func _add_mark(mark: Dictionary) -> void:
	_remember()
	_marks.append(mark)
	_reread()
	# Say what the mark became, in terms of what it now means in the seal.
	match _reading["roles"][mark["id"]]:
		"ring":
			_status = "The loop closes into the seal's circle."
		"ward":
			_status = "A ring inside the circle: the spell will wait on the ground."
		"eye":
			_status = "A small loop, an eye: the spell will seek the nearest creature."
		"essence":
			var recipe: Dictionary = _reading["recipe"]
			var element := Seal.element_of(recipe)
			var parts := Elements.parts_of(element)
			if parts.is_empty():
				_status = "%s: %s." % [mark["rune"].capitalize(), Elements.INFO[element]["note"]]
			else:
				_status = "%s and %s blend into %s: %s." % [parts[0].capitalize(), parts[1], Elements.INFO[element]["name"].to_lower(), Elements.INFO[element]["note"]]
		"arrow":
			_status = "A line out of the circle: the spell will fly that way."
		"row":
			_status = "A line right through the circle: the spell spreads into a row along it."
		"dot":
			_status = "A dot: one more pulse."
		"token":
			_status = "Slot %d's seal is chained in: it goes off from wherever this one does." % (mark["slot"] + 1)
		"head":
			_status = "That's the arrow's head."
		"smudge":
			_status = "That stroke doesn't look like anything. Right-click it to erase."
		_:
			_status = "That mark has no meaning where it is yet."


## The mark nearest to `p` (canvas units) if one is close enough, else -1.
func _mark_near(p: Vector2) -> int:
	var best := -1
	var best_distance := 14.0
	for i in _marks.size():
		var mark: Dictionary = _marks[i]
		var d := INF
		match mark["k"]:
			"loop":
				d = absf(p.distance_to(mark["c"]) - mark["r"])
			"glyph":
				d = maxf(0.0, p.distance_to(mark["c"]) - mark["s"] / 2.0)
			"dot":
				d = maxf(0.0, p.distance_to(mark["c"]) - 4.0)
			"token":
				d = maxf(0.0, p.distance_to(mark["c"]) - SealArt.TOKEN_SIZE / 2.0)
			"line":
				d = Geometry2D.get_closest_point_to_segment(p, mark["a"], mark["b"]).distance_to(p)
			"smudge":
				for q in mark["pts"]:
					d = minf(d, p.distance_to(q))
		if d < best_distance:
			best_distance = d
			best = i
	return best


## Erases the mark nearest to `p` (canvas units), if one is close enough.
func _erase_at(p: Vector2) -> void:
	var best := _mark_near(p)
	if best < 0:
		_status = "Nothing to erase there. Right-click right on a mark."
		queue_redraw()
		return
	_remember()
	_marks.remove_at(best)
	_status = "Erased."
	_reread()


# --- Drawing the board ----------------------------------------------------------------

func _draw() -> void:
	var side := _board_side()
	var layout := _layout_origin()
	var origin := _board_origin()
	var unit := side / InkReader.CANVAS
	var full_width := LEFT_WIDTH + GAP + side + GAP + RIGHT_WIDTH

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.07, 0.86))
	if _lesson >= 0:
		var lesson: Dictionary = Tutorial.LESSONS[_lesson]
		_text(layout + Vector2(0, -44), "Slot %d   Lesson %d of %d: %s" % [_slot + 1, _lesson + 1, Tutorial.LESSONS.size(), lesson["title"]], 20, GOOD)
		_text(layout + Vector2(0, -27), ("Done. Press Enter to seal it, then cast it.   " + lesson["why"]) if _lesson_passed() else lesson["place" if _mode == "pieces" else "do"], 14, INK if not _lesson_passed() else GOOD, full_width)
	else:
		_text(layout + Vector2(0, -38), "Inscription: slot %d" % (_slot + 1), 24, INK)
	_text(layout + Vector2(0, -8), ("Click or drag: add a piece    Right click: take one out    Tab: draw by hand instead" if _mode == "pieces"
		else "Left mouse: draw    Right click: erase a mark    1-5: chain a slot    Tab: use pieces instead") + "    Z: undo    X: clear    E: examples    - = 0: mana    Enter or Q: seal    Esc: cancel", 13, MUTED)

	_draw_essences(layout)

	draw_rect(Rect2(origin, Vector2(side, side)), PANEL)
	draw_rect(Rect2(origin, Vector2(side, side)), EDGE, false, 1.5)
	SealArt.draw(self, _marks, _reading, origin, unit, 1.0, _book.slots)
	if _stroke.size() >= 2:
		draw_polyline(PackedVector2Array(_stroke.map(_to_screen)), Color(INK, 0.8), 3.0, true)
	if _settle_time > 0.0 and _settling.size() >= 2:
		draw_polyline(PackedVector2Array(_settling.map(_to_screen)), Color(INK, 0.6 * _settle_time / 0.7), 3.0, true)
	if _mode == "pieces":
		if Seal.essence_count(_recipe) == 0 and _recipe["tokens"].is_empty():
			_text(origin + Vector2(side / 2.0 - 118.0, side - 14.0), "Click an essence on the left to begin", 14, MUTED)
		if not _carry.is_empty():   # the piece in hand follows the mouse
			if _carry["kind"] == "essence":
				SealArt.glyph(self, _carry["value"], _mouse, 30.0, Color(Seal.COLORS[_carry["value"]], 0.8), 2.6)
			else:
				draw_circle(_mouse, 7.0, Color(Seal.COLORS.get(_carry["kind"], INK), 0.8))
	elif _marks.is_empty() and _stroke.is_empty():
		if _lesson >= 0:
			_text(origin + Vector2(side / 2.0 - 92.0, side - 14.0), "Trace the faint seal, circle first", 14, MUTED)
		else:
			_text(origin + Vector2(side / 2.0 - 78.0, side / 2.0), "Draw a circle to begin", 16, MUTED)
	_text(origin + Vector2(side / 2.0 - 56.0, 17.0), "up = where you look", 12, Color(MUTED, 0.7))

	var right := origin + Vector2(side + GAP, 0)
	_draw_map(Rect2(right, Vector2(RIGHT_WIDTH, 196.0)))
	_draw_behaviours(right + Vector2(0, 222.0))
	_draw_reading(layout + Vector2(0, maxf(side, 500.0) + 34.0), full_width)


## Left of the board: the six essences.
func _draw_essences(at: Vector2) -> void:
	_text(at + Vector2(0, 16), "Inside: what it is made of", 16, INK)
	var y := 30.0
	var hover := _palette_at(_mouse)
	for essence in Seal.ESSENCE_ORDER:
		if _mode == "pieces":
			var box := _essence_box(at, Seal.ESSENCE_ORDER.find(essence))
			draw_rect(box, Color(1, 1, 1, 0.1 if hover.get("value") == essence else 0.04))
			if _recipe.get(essence, 0) > 0:
				draw_rect(box, Color(Seal.COLORS[essence], 0.7), false, 1.5)
				_text(box.position + Vector2(box.size.x - 30.0, 26.0), "x%d" % _recipe[essence], 15, Seal.COLORS[essence])
		SealArt.glyph(self, essence, at + Vector2(18, y + 20), 26.0, Seal.COLORS[essence], 2.4)
		_text(at + Vector2(46, y + 17), essence.capitalize(), 15, Seal.COLORS[essence])
		_text(at + Vector2(46, y + 33), Elements.INFO[essence]["note"], 12, MUTED)
		if not _book.knows(essence):
			_draw_locked(_essence_box(at, Seal.ESSENCE_ORDER.find(essence)))
		y += 43.0
	y += 16.0
	_text(at + Vector2(0, y), "More marks: bigger (up to 4).", 12, MUTED)
	_text(at + Vector2(0, y + 16), "Two different essences blend", 12, MUTED)
	_text(at + Vector2(0, y + 32), "into a new element.", 12, MUTED)
	y += 56.0
	# What this seal is made of right now.
	var recipe = _reading["recipe"]
	var element: String = Seal.element_of(recipe) if recipe != null else ""
	if element != "":
		var info: Dictionary = Elements.INFO[element]
		var parts := Elements.parts_of(element)
		_text(at + Vector2(0, y), "This seal: " + info["name"], 15, info["color"])
		if not parts.is_empty():
			_text(at + Vector2(0, y + 16), "%s + %s" % [parts[0], parts[1]], 12, MUTED)
		draw_multiline_string(_font, at + Vector2(0, y + (32 if not parts.is_empty() else 16)), info["note"], HORIZONTAL_ALIGNMENT_LEFT, LEFT_WIDTH - 8.0, 12, 2, INK)
	y += 66.0
	var found: Array = _book.notes["found"]
	_text(at + Vector2(0, y), "Blends found: %d of %d" % [found.size(), Elements.BLENDS.size()], 13, INK)
	if not found.is_empty():
		var names := ", ".join(found.map(func(blend): return Elements.INFO[blend]["name"].to_lower()))
		draw_multiline_string(_font, at + Vector2(0, y + 15), names, HORIZONTAL_ALIGNMENT_LEFT, LEFT_WIDTH - 8.0, 11, 4, MUTED)


## Right of the board, under the map: the marks that change how a seal behaves.
## Greys out something the mage has no scroll for yet (wave runs only).
func _draw_locked(box: Rect2) -> void:
	draw_rect(box, Color(0.04, 0.05, 0.08, 0.78))
	_text(box.position + Vector2(box.size.x - 118.0, box.size.y / 2.0 + 5.0), "scroll not found", 12, Color(0.85, 0.7, 0.45))


func _draw_behaviours(at: Vector2) -> void:
	_text(at + Vector2(0, 4), "Around it: how it behaves", 16, INK)
	var y := 14.0
	var hover := _palette_at(_mouse)
	for i in BEHAVIOURS.size():
		var example: Dictionary = _examples[i]
		if _mode == "pieces":
			var kind: String = PIECES[i][0]
			var have := 0
			match kind:
				"arrow": have = _recipe["arrows"].size()
				"row": have = _recipe["rows"].size()
				"dot": have = _recipe["dots"]
				"ward", "eye": have = 1 if _recipe[kind] else 0
			var box := _piece_box(at, i)
			if kind != "token":
				draw_rect(box, Color(1, 1, 1, 0.1 if hover.get("kind") == kind else 0.04))
				if have > 0:
					draw_rect(box, Color(GOOD, 0.7), false, 1.5)
					_text(box.position + Vector2(box.size.x - 34.0, 23.0), "on" if kind in ["ward", "eye"] else "x%d" % have, 14, GOOD)
			else:
				for slot in Spellbook.SLOT_COUNT:
					var slot_box := _token_box(at, i, slot)
					var mine := slot == _slot
					var held: int = _recipe["tokens"].count(slot)
					draw_rect(slot_box, Color(1, 1, 1, 0.03 if mine else 0.16 if hover == {"kind": "token", "value": slot} else 0.07))
					draw_rect(slot_box, Color(GOOD, 0.8) if held > 0 else Color(EDGE, 0.5 if mine else 1.0), false, 1.5)
					_text(slot_box.position + Vector2(10.0, 20.0), str(slot + 1), 14, Color(MUTED, 0.4) if mine else INK)
		SealArt.draw(self, example["marks"], example["reading"], at + Vector2(0, y - 2), 36.0 / InkReader.CANVAS, 0.55, _book.slots)
		_text(at + Vector2(46, y + 14), PIECES[i][1] if _mode == "pieces" else BEHAVIOURS[i][1], 14, INK)
		_text(at + Vector2(46, y + 29), PIECES[i][2] if _mode == "pieces" else BEHAVIOURS[i][2], 12, MUTED)
		if not _book.knows(PIECES[i][0]):
			_draw_locked(_piece_box(at, i))
		y += 36.0
	# The stamped marks: a row of buttons. What the one under the mouse does is written beneath them.
	var names: Array = Seal.TRAITS.keys()
	var hovered := _stamp_at(_mouse)
	var recipe = _reading["recipe"]
	for i in names.size():
		var box := _stamp_box(at, i)
		var on: bool = recipe != null and recipe[names[i]]
		draw_rect(box, Color(1, 1, 1, 0.12 if hovered == names[i] else 0.05))
		draw_rect(box, Color(Seal.COLORS["stamp"], 0.9) if on else EDGE, false, 1.5)
		SealArt.stamp(self, names[i], box.position + Vector2(15.0, 16.0), 17.0, Seal.COLORS["stamp"] if on else MUTED, 1.8)
		_text(box.position + Vector2(29.0, 21.0), Seal.TRAITS[names[i]]["title"], 13, INK if on else MUTED)
		if not _book.knows(names[i]):
			draw_rect(box, Color(0.04, 0.05, 0.08, 0.8))
	var beneath := at + Vector2(0, STAMP_TOP + 46.0)
	if hovered != "":
		_text(beneath, ("No scroll for this yet. " if not _book.knows(hovered) else "") + Seal.TRAITS[hovered]["text"], 12, INK, RIGHT_WIDTH)
	else:
		_text(beneath, "Five more marks: click one to stamp it on. No line out: it happens where you stand.", 12, MUTED, RIGHT_WIDTH)


## Under everything: what the seal will do, in words, its cost, and what is still missing.
func _draw_reading(at: Vector2, width: float) -> void:
	var recipe = _reading["recipe"]
	var y := 0.0
	if Seal.is_complete(recipe):
		var text := Seal.describe(recipe)
		draw_multiline_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, 16, 3, INK)
		y += 21.0 * minf(ceilf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / width), 3.0)
		var cost := Seal.cost(recipe, _recipes(), _slot)
		var affordable: bool = _book.unlimited or cost <= _book.mana_max
		var holding := "unlimited mana" if _book.unlimited else "you can hold %d; press = for more" % int(_book.mana_max)
		_text(at + Vector2(0, y), "Costs %d mana (%s)." % [cost, holding], 13, GOOD if affordable else BAD, width)
		y += 19.0
	else:
		_text(at, "This seal does nothing yet.", 16, MUTED)
		y += 21.0
	for line in _reading["notes"].slice(0, 2):
		_text(at + Vector2(0, y), "- " + line, 13, WARN, width)
		y += 18.0
	if _status != "":
		_text(at + Vector2(0, y), _status, 13, MUTED)


# --- The map: the spell seen from above ---------------------------------------------------

func _draw_map(box: Rect2) -> void:
	draw_rect(box, PANEL)
	draw_rect(box, EDGE, false, 1.5)
	_text(box.position + Vector2(10, 19), "What it will do, from above", 13, MUTED)
	var you := box.position + Vector2(box.size.x / 2.0, box.size.y - 28.0)
	var recipe = _reading["recipe"]
	if Seal.is_complete(recipe):
		_map_spell(recipe, you, Vector2.UP, MAP_LOOK_DISTANCE, [_slot])
	draw_colored_polygon(PackedVector2Array([you + Vector2(0, -9), you + Vector2(7, 7), you + Vector2(-7, 7)]), Color("f07ba3"))
	draw_arc(you + Vector2.UP * MAP_LOOK_DISTANCE * MAP_SCALE, 4.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.4, true)
	# Key, in the corner so it never sits under the spell.
	var key := box.position + Vector2(box.size.x - 118.0, 18.0)
	draw_colored_polygon(PackedVector2Array([key + Vector2(0, -8), key + Vector2(5, 2), key + Vector2(-5, 2)]), Color("f07ba3"))
	_text(key + Vector2(10, 1), "you", 11, MUTED)
	draw_arc(key + Vector2(0, 13), 4.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.4, true)
	_text(key + Vector2(10, 17), "where you look", 11, MUTED)


## Draws one seal's effect on the map, starting at `from` and facing `facing`.
## `reach` is how far a line out carries it. Chained seals are drawn from wherever this one goes off.
func _map_spell(recipe: Dictionary, from: Vector2, facing: Vector2, reach: float, chain: Array) -> void:
	var stops: Array = []   # [where it goes off, which way it was heading]
	for angle in recipe["arrows"]:
		var heading := facing.rotated(deg_to_rad(angle))
		stops.append([from + heading * reach * MAP_SCALE, heading])
	if stops.is_empty():
		stops.append([from, facing])
	for stop in stops:
		var where: Vector2 = stop[0]
		var heading: Vector2 = stop[1]
		if where != from:
			SealArt.arrow(self, from + heading * 11.0, where, Seal.COLORS["arrow"], 1.5)
		if recipe["eye"]:
			draw_arc(where, 6.0, 0.0, TAU, 16, Seal.COLORS["eye"], 1.5, true)
			draw_circle(where, 2.0, Seal.COLORS["eye"])
		if recipe["ward"]:
			var watch: float = Runes.R[Seal.WARD_AREA]["reach"] * MAP_SCALE
			draw_circle(where, watch, Color(Seal.COLORS["ward"], 0.14))
			draw_arc(where, watch, 0.0, TAU, 48, Seal.COLORS["ward"], 2.0, true)
			draw_arc(where, watch * 0.86, 0.0, TAU, 48, Seal.COLORS["ward"], 1.2, true)
		if Seal.essence_count(recipe) > 0:
			var gap := Seal.burst_radius(recipe) * 1.5 * MAP_SCALE
			var centers: Array = [where]
			if not recipe["rows"].is_empty():
				centers.clear()
				for angle in recipe["rows"]:
					var along := heading.rotated(deg_to_rad(angle))
					for i in Seal.ROW_LENGTH:
						centers.append(where + along * gap * (i - (Seal.ROW_LENGTH - 1) / 2.0))
			for center in centers:
				_map_burst(center, recipe, recipe["ward"])
			if recipe["dots"] > 0:
				_text(where + Vector2(8, -8), "x%d" % (recipe["dots"] + 1), 12, INK)
		for slot in recipe["tokens"]:
			var other = _recipes()[slot] if slot < _book.slots.size() else null
			if slot in chain or chain.size() >= Seal.MAX_CHAIN_DEPTH or not Seal.is_complete(other):
				_text(where + Vector2(8, 12), "slot %d fizzles" % (slot + 1), 11, WARN)
			else:
				_map_spell(other, where, heading, MAP_CHAIN_REACH, chain + [slot])


## One burst on the map, in its element's colour and as wide as that element reaches.
## Dashed for a ward, since it only happens if something steps in.
func _map_burst(center: Vector2, recipe: Dictionary, dashed: bool) -> void:
	var element := Seal.element_of(recipe)
	var radius := Elements.reach_of(element, Seal.burst_radius(recipe)) * MAP_SCALE
	var color: Color = Elements.INFO[element]["color"]
	if dashed:
		SealArt.dashed_circle(self, center, radius, color, 1.5)
	else:
		draw_circle(center, radius, Color(color, 0.16))
		draw_arc(center, radius, 0.0, TAU, 40, color, 1.6, true)


func _text(at: Vector2, text: String, font_size: int, color: Color, max_width := -1.0) -> void:
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, max_width, font_size, color)
