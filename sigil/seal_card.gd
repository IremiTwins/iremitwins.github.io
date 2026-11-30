class_name SealCard
extends RefCounted
## The seal's card, top right of the board (loop/BOARD_PLAN.md slice A; Nika, 2026-11-29: what
## the spell is and does is the most important thing on the board, and it was bottom left):
## its name in its element's colour, what it is made of, its numbers (damage, effects and how
## long, the patch it leaves, reach: sigil/seal_numbers.gd) and its cost. The map of what it
## will do sits beside it; the seal's words stay under the board.

const NAME_SIZE := 20
const SMALL_SIZE := 13
const NUMBER_LINES := 3
const PAD := 10.0
const PANEL := Color(0.07, 0.08, 0.12, 0.96)


static func draw(board: Control, box: Rect2) -> void:
	board.draw_rect(box, PANEL)
	board.draw_rect(box, Color(Title.GOLD, 0.45), false, 1.5)
	var at := box.position + Vector2(PAD, PAD + NAME_SIZE - 2.0)
	var width := box.size.x - PAD * 2.0
	var recipe = board._reading["recipe"]
	if not Seal.is_complete(recipe) or Seal.essence_count(recipe) == 0:
		board._text(at, "No seal yet", NAME_SIZE, board.MUTED, width)
		board._para(at + Vector2(0, 22.0), "Put an essence in the circle, or press E for an example.", SMALL_SIZE, board.MUTED, width, 3)
		return
	var element := Seal.element_of(recipe)
	var info: Dictionary = Elements.INFO[element]
	board._text(at, SealWords.short_name(recipe), NAME_SIZE, info["color"], width)
	var y := 20.0
	var parts := Elements.parts_of(element)
	var made: String = ("%s + %s: " % [parts[0], parts[1]] if not parts.is_empty() else "") + info["note"]
	board._para(at + Vector2(0, y), made, SMALL_SIZE, board.MUTED, width, 2)
	y += board._font.get_multiline_string_size(made, HORIZONTAL_ALIGNMENT_LEFT, width, SMALL_SIZE, 2).y + 1.0
	var numbers := SealNumbers.line(recipe)
	board._para(at + Vector2(0, y), numbers, SMALL_SIZE, SealNumbers.COLOR, width, NUMBER_LINES)
	y += board._font.get_multiline_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, width, SMALL_SIZE, NUMBER_LINES).y + 2.0
	var cost = Seal.cost(recipe, board._recipes(), board._slot)
	var affordable: bool = board._book.unlimited or cost <= board._book.mana_max
	board._text(at + Vector2(0, y), "%d mana" % cost, 15, board.GOOD if affordable else board.BAD, width)
