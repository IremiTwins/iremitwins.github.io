class_name BoardLayout
extends RefCounted
## Where things are on the seal board (sigil/inscription.gd), split out of it (loop run 205): the
## drawing area's size and corner, the layout's corner, the reading's place, and turning a point
## between the screen and the board's canvas. Static: each takes the board (`b`).

## How far below the top of the layout the reading starts: under the board, and under
## the stamp buttons and their line in the right column.
static func reading_top(b) -> float:
	return maxf(maxf(side(b), 500.0) + 34.0, b.BEHAVIOURS_TOP + StampRow.beneath(Vector2.ZERO).y + 13.0 * 2.6 + 12.0)


## Where the reading goes, as a Rect2 (its top left and width; the height is not used): just
## under the board (and under the left column's text, when that runs longer), as wide as the left column and the board, when the seal's description
## fits in READING_LINES there; otherwise the full width, below the right column too.
static func reading_place(b, layout: Vector2, full_width: float) -> Rect2:
	var narrow: float = b.LEFT_WIDTH + b.GAP + side(b)
	var recipe = b._reading["recipe"]
	if Seal.is_complete(recipe):
		var lines: float = b._font.get_multiline_string_size(SealWords.describe(recipe), HORIZONTAL_ALIGNMENT_LEFT, narrow, 16).y / b._font.get_height(16)
		if lines > b.READING_LINES + 0.5:
			return Rect2(layout + Vector2(0, reading_top(b)), Vector2(full_width, 0))
	var top: float = maxf(layout.y + side(b) + b.READING_GAP, b.left_bottom + b.READING_GAP)   # below the board and the left column's text
	return Rect2(Vector2(layout.x, top), Vector2(narrow, 0))


## Side length of the square drawing area, in screen units.
static func side(b) -> float:
	return clampf(b.size.y - 250.0, 300.0, 440.0)


## Top-left corner of the whole layout (left column, board, right column).
static func layout_origin(b) -> Vector2:
	var total: float = b.LEFT_WIDTH + b.GAP + side(b) + b.GAP + b.RIGHT_WIDTH
	return Vector2(maxf((b.size.x - total) / 2.0, 12.0), 74.0)


static func origin(b) -> Vector2:
	return layout_origin(b) + Vector2(b.LEFT_WIDTH + b.GAP, 0)


static func to_screen(b, p: Vector2) -> Vector2:
	return origin(b) + p * (side(b) / InkReader.CANVAS)


static func to_canvas(b, p: Vector2) -> Vector2:
	return (p - origin(b)) * (InkReader.CANVAS / side(b))


static func on_canvas(p: Vector2) -> bool:
	return Rect2(0, 0, InkReader.CANVAS, InkReader.CANVAS).has_point(p)
