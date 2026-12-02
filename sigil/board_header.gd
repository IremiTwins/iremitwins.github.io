class_name BoardHeader
extends RefCounted
## Above the board (run 270, out of sigil/board_columns.gd): the slot (and the lesson, if one is
## running), an example's name while one is loaded, and the key line; and what an empty board
## says to do first. `board` is the board (sigil/inscription.gd): its colours and text helpers.

## The key line above the board: the keys everyone needs, then the rest, quieter.
const KEYS_MAIN := {"pieces": "Click a piece: add it    Right click: take it out    Q: seal    Esc or Backspace: cancel",
	"ink": "Draw with the mouse    Right click: erase    Q: seal    Esc or Backspace: cancel"}
const KEYS_MORE := {"pieces": "Tab: draw by hand    Z: undo    X: clear    E: examples    1-5: chain    - = 0: mana",
	"ink": "Tab: use pieces    Z: undo    X: clear    E: examples    1-5: chain    - = 0: mana"}
const EXAMPLE_TAG := "Example: %s"   ## the header's right end while an example seal is on the board (run 239)
const EXAMPLE_TAG_SIZE := 18
const KEYS_SIZE := 14
const KEYS_GAP := 28.0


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
