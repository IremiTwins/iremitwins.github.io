class_name StampRow
extends RefCounted
## The stamped behaviour marks (Seal.TRAITS) on the board: rows of buttons (ROWS) under the
## six behaviours, each a small picture and its name; what the one under the mouse does
## is written beneath. The board (sigil/inscription.gd) asks it where the buttons are and
## has it draw them with the board's own text helpers. A new stamp in Seal.TRAITS gets a
## button here by itself (after the groups, until it is put in one); the buttons narrow to fit.
## Run 156 (loop/BOARD_PLAN.md slice C): the stamps go in GROUPS, by what they do, in that
## order; each button has its group's colour down its left edge, and the line beneath says
## which colour is which (and, over a stamp, its group).

const TOP := 232.0           ## the first row's top, measured from the top of the behaviours column
const ROWS := 4              ## rows of stamp buttons; the buttons are as wide as the rows allow (4 since run 218: sixteen stamps, four across, so their names fit)
const HEIGHT := 22.0         ## one button (26 until run 218; four rows now fit where three did)
const GAP := 2.0             ## between buttons, across and down
const ICON_SIZE := 15.0
const ICON_X := 13.0         ## the picture's middle, from the button's left
const TITLE_X := 25.0        ## where the name starts
const TITLE_SIZE := 13
const HINT := "Click a stamp to add it to the seal."
## The groups the stamps are shown in, in order: a name, a colour, the stamps (Seal.TRAITS keys).
const GROUPS := [
	["In flight", Color(0.45, 0.72, 1.0), ["fork", "bounce", "trail", "return", "grow", "scatter", "comet", "sentry"]],
	["Where and when", Color(0.76, 0.56, 1.0), ["orbit", "mirror", "delay", "curse", "pull"]],
	["On a kill", Color(0.95, 0.47, 0.42), ["shatter", "siphon"]],
	["On you", Color(0.5, 0.85, 0.5), ["aura"]],
]
const PRICE := "Adds %d mana to this seal (%d to %d)."   ## the hovered stamp's price, under its words (run 252)
const PRICE_FREE := "Costs nothing more on this seal."
const PRICE_ON := "Already on this seal."
const PRICE_GAP := 4.0       ## between the stamp's words and its price
const NEW_CORNER := 9.0      ## a stamp learned this run and not used yet has a gold corner this big (run 231)
const EDGE_WIDTH := 3.0      ## the group's colour down a button's left edge
const SWATCH := 9.0          ## the little square before each group's name on the line beneath
const LEGEND_GAP := 14.0     ## between one group's name and the next swatch


## Every stamp in the order the buttons show them: the groups', then any not in a group yet.
static func order() -> Array:
	var names: Array = []
	for group in GROUPS:
		names.append_array(group[2])
	for stamp in Seal.TRAITS:
		if not stamp in names:
			names.append(stamp)
	return names


## The group a stamp is in (an entry of GROUPS), or [] if none.
static func group_of(stamp: String) -> Array:
	for group in GROUPS:
		if stamp in group[2]:
			return group
	return []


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
	return right + Vector2(0, TOP + ROWS * (HEIGHT + GAP) + 8.0)   # (12 until run 218)


## The row and the line beneath it. `board` is the board: its colours and text helpers.
## The line is the board's one place for help: the stamp under the mouse, else `help` (an
## essence or behaviour under it), else HINT.
static func draw(board: Control, right: Vector2, column: float, recipe, mouse: Vector2, book: Spellbook, help := "") -> void:
	var names: Array = order()
	var hovered := at(right, mouse, column)
	for i in names.size():
		var b := box(right, i, column)
		var on: bool = recipe != null and recipe[names[i]]
		var colour: Color = Seal.COLORS["stamp"] if on else board.MUTED
		board.draw_rect(b, Color(1, 1, 1, 0.12 if hovered == names[i] else 0.05))
		board.draw_rect(b, Color(Seal.COLORS["stamp"], 0.9) if on else board.EDGE, false, 1.5)
		var group := group_of(names[i])
		if not group.is_empty():
			board.draw_rect(Rect2(b.position, Vector2(EDGE_WIDTH, b.size.y)), group[1])
		SealArt.stamp(board, names[i], b.position + Vector2(ICON_X, b.size.y / 2.0), ICON_SIZE, colour, 1.8)
		var title: String = Seal.TRAITS[names[i]]["title"]
		board._text(b.position + Vector2(TITLE_X, b.size.y / 2.0 + TITLE_SIZE * 0.36), title, TITLE_SIZE, board.INK if on else board.MUTED, title_room(b))
		if not book.knows(names[i]):
			board.draw_rect(b, Color(0.04, 0.05, 0.08, 0.8))
		elif book.is_fresh(names[i]):   # learned this run, not used yet (run 231): a gold corner
			board.draw_colored_polygon(PackedVector2Array([b.position + Vector2(b.size.x - NEW_CORNER, 0), Vector2(b.end.x, b.position.y), b.position + Vector2(b.size.x, NEW_CORNER)]), Look.GOLD)
	if hovered != "":
		var group := group_of(hovered)
		var kind: String = "" if group.is_empty() else "%s, %s: " % [Seal.TRAITS[hovered]["title"], group[0].to_lower()]
		var text: String = Seal.TRAITS[hovered]["text"]
		if not book.knows(hovered):   # its first sentence only, so the note fits
			text = "No scroll for this yet. " + text.get_slice(". ", 0).get_slice(": ", 0).trim_suffix(".") + "."
		board._para(beneath(right), kind + text, board.SMALL, board.INK, column, 2)
		var said: float = board._font.get_multiline_string_size(kind + text, HORIZONTAL_ALIGNMENT_LEFT, column, board.SMALL, 2).y
		var cost := price(board, hovered)
		if cost != "":
			board._text(beneath(right) + Vector2(0, said + PRICE_GAP), cost, board.SMALL, Look.GOLD, column)
	elif help != "":   # an essence or behaviour under the mouse (BoardColumns.help_at, run 153)
		board._para(beneath(right), help, board.SMALL, board.INK, column, 2)
	else:
		_legend(board, beneath(right))
		board._text(beneath(right) + Vector2(0, board.SMALL + 5.0), HINT, board.SMALL, board.MUTED, column)


## What `stamp` would do to the price of the seal on the board, for the line under its words:
## "Adds 6 mana to this seal (8 to 14).", or that it is free or already on; "" when there is
## no whole seal yet, or no scroll for the stamp.
static func price(board: Control, stamp: String) -> String:
	var recipe = board._recipe
	if recipe == null or not Seal.is_complete(recipe) or not board._book.knows(stamp):
		return ""
	if recipe[stamp]:
		return PRICE_ON
	var now: int = Seal.cost(recipe, board._recipes(), board._slot)
	var tried: Dictionary = recipe.duplicate(true)
	SealPieces.add(tried, "stamp", stamp, null, board._slot)
	if tried == recipe or not Seal.is_complete(tried):
		return ""
	var then: int = Seal.cost(tried, board._recipes(), board._slot)
	return PRICE % [then - now, now, then] if then > now else PRICE_FREE


## The line beneath the stamps when nothing is under the mouse: each group's colour and name.
static func _legend(board: Control, at: Vector2) -> void:
	var x := 0.0
	for group in GROUPS:
		board.draw_rect(Rect2(at + Vector2(x, -SWATCH), Vector2(SWATCH, SWATCH)), group[1])
		x += SWATCH + 4.0
		board._text(at + Vector2(x, 0), group[0], board.SMALL, board.MUTED)
		x += board._font.get_string_size(group[0], HORIZONTAL_ALIGNMENT_LEFT, -1, board.SMALL).x + LEGEND_GAP
