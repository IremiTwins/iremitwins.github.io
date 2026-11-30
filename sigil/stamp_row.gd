class_name StampRow
extends RefCounted
## The stamped behaviour marks (Seal.TRAITS) on the board: rows of buttons (ROWS) under the
## six behaviours, each a small picture and its name; what the one under the mouse does
## is written beneath. The board (sigil/inscription.gd) asks it where the buttons are and
## has it draw them with the board's own text helpers. A new stamp in Seal.TRAITS gets a
## button here by itself; the buttons narrow to fit the column.

const TOP := 232.0           ## the first row's top, measured from the top of the behaviours column
const ROWS := 3              ## rows of stamp buttons; the buttons are as wide as the rows allow
const HEIGHT := 26.0         ## one button
const GAP := 4.0             ## between buttons, across and down
const ICON_SIZE := 15.0
const ICON_X := 13.0         ## the picture's middle, from the button's left
const TITLE_X := 25.0        ## where the name starts
const TITLE_SIZE := 13
const HINT := "More marks to stamp on: click one. With no line out, a seal goes off where you stand."


## Button `i`, for a column whose top left is `right` and is `column` wide. The buttons fill
## the first row, then the second.
static func box(right: Vector2, i: int, column: float) -> Rect2:
	var across := ceili(Seal.TRAITS.size() / float(ROWS))
	var width := (column + 4.0 - GAP * (across - 1)) / across
	return Rect2(right + Vector2(-4.0 + (i % across) * (width + GAP), TOP + (i / across) * (HEIGHT + GAP)), Vector2(width, HEIGHT))


## How wide a button's name may be.
static func title_room(b: Rect2) -> float:
	return b.size.x - TITLE_X - 3.0


## Which stamp's button is at `screen` ("" if none).
static func at(right: Vector2, screen: Vector2, column: float) -> String:
	var names: Array = Seal.TRAITS.keys()
	for i in names.size():
		if box(right, i, column).has_point(screen):
			return names[i]
	return ""


## Where the line about the stamps starts.
static func beneath(right: Vector2) -> Vector2:
	return right + Vector2(0, TOP + ROWS * (HEIGHT + GAP) + 12.0)


## The row and the line beneath it. `board` is the board: its colours and text helpers.
## The line is the board's one place for help: the stamp under the mouse, else `help` (an
## essence or behaviour under it), else HINT.
static func draw(board: Control, right: Vector2, column: float, recipe, mouse: Vector2, book: Spellbook, help := "") -> void:
	var names: Array = Seal.TRAITS.keys()
	var hovered := at(right, mouse, column)
	for i in names.size():
		var b := box(right, i, column)
		var on: bool = recipe != null and recipe[names[i]]
		var colour: Color = Seal.COLORS["stamp"] if on else board.MUTED
		board.draw_rect(b, Color(1, 1, 1, 0.12 if hovered == names[i] else 0.05))
		board.draw_rect(b, Color(Seal.COLORS["stamp"], 0.9) if on else board.EDGE, false, 1.5)
		SealArt.stamp(board, names[i], b.position + Vector2(ICON_X, b.size.y / 2.0), ICON_SIZE, colour, 1.8)
		var title: String = Seal.TRAITS[names[i]]["title"]
		board._text(b.position + Vector2(TITLE_X, b.size.y / 2.0 + TITLE_SIZE * 0.36), title, TITLE_SIZE, board.INK if on else board.MUTED, title_room(b))
		if not book.knows(names[i]):
			board.draw_rect(b, Color(0.04, 0.05, 0.08, 0.8))
	if hovered != "":
		board._para(beneath(right), ("No scroll for this yet. " if not book.knows(hovered) else "") + Seal.TRAITS[hovered]["text"], board.SMALL, board.INK, column, 2)
	elif help != "":   # an essence or behaviour under the mouse (BoardColumns.help_at, run 153)
		board._para(beneath(right), help, board.SMALL, board.INK, column, 2)
	else:
		board._para(beneath(right), HINT, board.SMALL, board.MUTED, column, 2)
