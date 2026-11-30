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
## Right column: the map's height, and where the behaviours start below its top.
const MAP_HEIGHT := 132.0   ## the "from above" map; shorter than the board so the stamps get three rows
const BEHAVIOURS_TOP := MAP_HEIGHT + 26.0
const LOCKED := Color(0.85, 0.7, 0.45)   ## the note that dimmed pieces are scrolls to find
## The board's two smallest text sizes. The site's frame (960x540) shows the board at 0.75,
## so 13 comes out near 10 px there; nothing on the board is smaller than SMALL - 1.
const SMALL := 13

## How much one seal may hold (MAX_MARKS, MAX_ARROWS...) is in sigil/seal_pieces.gd.
## The side columns (essences left, behaviours right) are drawn by sigil/board_columns.gd; the
## stamped marks sit in a row of buttons under the behaviours (sigil/stamp_row.gd).
const AIM_STEP := 15.0    ## dragged lines snap to this many degrees
const READING_GAP := 30.0  ## from the board's bottom to the reading under it
const CIRCLE_RADIUS := 118.0   ## the tidy circle pieces sit in, in canvas units (as InkReader.ink_for lays it)
const READING_LINES := 3   ## a description longer than this under the board goes full width, lower down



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
var clipped: Array = []         ## text cut off in the last frame drawn (see _text); should stay empty
var reading_bottom := 0.0       ## where the reading under the board ended in the last frame drawn (tests keep it on screen)
var left_bottom := 0.0          ## where the left column's text ended in the last frame drawn (the reading starts below it)


func _ready() -> void:
	add_to_group("inscription")
	_font = ThemeDB.fallback_font
	for behaviour in BoardColumns.BEHAVIOURS:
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
		_status = "You have not found the scroll for %s yet. Take it out, or press Esc." % " or ".join(missing.map(func(word): return SealPieces.word_name(word)))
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
## True (and says why, with a buzz) if the mage has not found the scroll for `word` yet.
func _refuse_unknown(word: String) -> bool:
	if _book.knows(word):
		return false
	_status = "You have not found the scroll for %s yet." % SealPieces.word_name(word)
	Sound.ui(self, "ui_error", -8.0)
	queue_redraw()
	return true


## Which stamp button is under the mouse ("" if none). The buttons work in both modes.
func _stamp_at(screen: Vector2) -> String:
	return StampRow.at(_board_origin() + Vector2(_board_side() + GAP, BEHAVIOURS_TOP), screen, RIGHT_WIDTH)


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
## How far below the top of the layout the reading starts: under the board, and under
## the stamp buttons and their line in the right column.
func reading_top() -> float:
	return maxf(maxf(_board_side(), 500.0) + 34.0, BEHAVIOURS_TOP + StampRow.beneath(Vector2.ZERO).y + 13.0 * 2.6 + 12.0)


## Where the reading goes, as a Rect2 (its top left and width; the height is not used): just
## under the board (and under the left column's text, when that runs longer), as wide as the left column and the board, when the seal's description
## fits in READING_LINES there; otherwise the full width, below the right column too.
func reading_place(layout: Vector2, full_width: float) -> Rect2:
	var narrow := LEFT_WIDTH + GAP + _board_side()
	var recipe = _reading["recipe"]
	if Seal.is_complete(recipe):
		var lines := _font.get_multiline_string_size(SealWords.describe(recipe), HORIZONTAL_ALIGNMENT_LEFT, narrow, 16).y / _font.get_height(16)
		if lines > READING_LINES + 0.5:
			return Rect2(layout + Vector2(0, reading_top()), Vector2(full_width, 0))
	var top := maxf(layout.y + _board_side() + READING_GAP, left_bottom + READING_GAP)   # below the board and the left column's text
	return Rect2(Vector2(layout.x, top), Vector2(narrow, 0))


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
		elif key in [KEY_ESCAPE, KEY_BACKSPACE]:   # Backspace too: in some browsers Esc also ends full screen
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
				BoardMouse.add_piece(self, "token", key - KEY_1)
			else:
				BoardInk.stamp_token(self, key - KEY_1)
		elif key in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_EQUAL, KEY_KP_ADD]:
			_book.step_mana_max(1 if key in [KEY_EQUAL, KEY_KP_ADD] else -1)
			queue_redraw()
		elif key == KEY_0:
			_book.toggle_unlimited()
			queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and _mode == "pieces":
		BoardMouse.pieces_mouse(self, event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		BoardInk.mouse(self, event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_pointer = _to_canvas(event.position)
		_mouse = event.position
		if _mode == "pieces":
			if not _grab.is_empty():
				BoardMouse.turn_grabbed(self, _pointer)
			queue_redraw()
		else:
			BoardInk.follow(self, _pointer)


func _process(delta: float) -> void:
	if visible and _settle_time > 0.0:
		_settle_time -= delta
		queue_redraw()
	elif visible and _mode == "pieces" and _lesson >= 0 and not _lesson_passed():
		queue_redraw()   # the pieces the lesson wants pulse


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


# --- Drawing the board ----------------------------------------------------------------

func _draw() -> void:
	var side := _board_side()
	var layout := _layout_origin()
	var origin := _board_origin()
	var unit := side / InkReader.CANVAS
	var full_width := LEFT_WIDTH + GAP + side + GAP + RIGHT_WIDTH

	clipped.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.07, 0.86))
	BoardColumns.draw_header(self, layout, full_width)

	BoardColumns.draw_essences(self, layout)

	draw_rect(Rect2(origin, Vector2(side, side)), PANEL)
	draw_rect(Rect2(origin, Vector2(side, side)), EDGE, false, 1.5)
	SealArt.draw(self, _marks, _reading, origin, unit, 1.0, _book.slots)
	if _stroke.size() >= 2:
		draw_polyline(PackedVector2Array(_stroke.map(_to_screen)), Color(INK, 0.8), 3.0, true)
	if _settle_time > 0.0 and _settling.size() >= 2:
		draw_polyline(PackedVector2Array(_settling.map(_to_screen)), Color(INK, 0.6 * _settle_time / 0.7), 3.0, true)
	var hint := BoardColumns.empty_hint(self)
	if hint != "":
		_text(origin + Vector2(side / 2.0 - _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0, side - 14.0), hint, 14, MUTED)
	if _mode == "pieces" and not _carry.is_empty():   # carrying a piece: the circle glows where to drop it
		var middle: Vector2 = _to_screen(_seal_center())
		var reach := CIRCLE_RADIUS * unit
		var over := _on_canvas(_to_canvas(_mouse))   # let go anywhere on the board and it goes in
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0)
		draw_arc(middle, reach, 0.0, TAU, 64, Color(Title.GOLD, (0.55 if over else 0.25) + 0.2 * pulse), 6.0 if over else 3.0, true)
		if over:
			draw_circle(middle, reach, Color(Title.GOLD, 0.06))
	if _mode == "pieces" and not _carry.is_empty():   # the piece in hand follows the mouse
		if _carry["kind"] == "essence":
			SealArt.glyph(self, _carry["value"], _mouse, 30.0, Color(Seal.COLORS[_carry["value"]], 0.8), 2.6)
		else:
			draw_circle(_mouse, 7.0, Color(Seal.COLORS.get(_carry["kind"], INK), 0.8))
	_text(origin + Vector2(side / 2.0 - 60.0, 17.0), "up = where you look", SMALL, Color(MUTED, 0.7))

	var right := origin + Vector2(side + GAP, 0)
	SealMap.draw(self, _font, Rect2(right, Vector2(RIGHT_WIDTH, MAP_HEIGHT)), _reading["recipe"], _slot, _recipes())
	BoardColumns.draw_behaviours(self, right + Vector2(0, BEHAVIOURS_TOP))
	var place := reading_place(layout, full_width)
	BoardColumns.draw_reading(self, place.position, place.size.x)


## One line of text. With a width, text that would not fit is noted in `clipped`
## (tests/test_board_layout.gd fails on it), so nothing on the board is cut off unseen.
func _text(at: Vector2, text: String, font_size: int, color: Color, max_width := -1.0) -> void:
	if max_width > 0.0 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		clipped.append(text)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, max_width, font_size, color)


## Text wrapped to `width`, at most `lines` lines; anything past them is noted in `clipped`.
func _para(at: Vector2, text: String, font_size: int, color: Color, width: float, lines: int) -> void:
	var all := _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y
	if all > _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, lines).y + 1.0:
		clipped.append(text)
	draw_multiline_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, lines, color)
