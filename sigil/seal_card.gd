class_name SealCard
extends RefCounted
## The seal's card, top right of the board (loop/BOARD_PLAN.md slice A; Nika, 2026-11-29: what
## the spell is and does is the most important thing on the board, and it was bottom left):
## its name in its element's colour, what it is made of, its numbers (damage, effects and how
## long, the patch it leaves, reach: sigil/seal_numbers.gd) and its cost. The map of what it
## will do sits beside it; the seal's words stay under the board.
## Run 152: the cost sits at the top right, on the name's line, like a card's cost: below the
## numbers it ran out of the card when both the note and the numbers took their full lines.

const NAME_SIZE := 20
const NAME_SMALLEST := 15   ## a long name beside the cost is drawn smaller, down to this
const COST_SIZE := 15
const COST_GAP := 8.0       ## between the name and the cost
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
	var cost = Seal.cost(recipe, board._recipes(), board._slot)
	var affordable: bool = board._book.unlimited or cost <= board._book.mana_max
	var price := "%d mana" % cost
	var price_width: float = board._font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, COST_SIZE).x
	board._text(Vector2(box.end.x - PAD - price_width, at.y), price, COST_SIZE, board.GOOD if affordable else board.BAD)
	var name := SealWords.short_name(recipe)
	var name_room: float = width - price_width - COST_GAP
	var name_size := NAME_SIZE
	while name_size > NAME_SMALLEST and board._font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > name_room:
		name_size -= 1
	board._text(at, name, name_size, info["color"], name_room)
	var y := 20.0
	var parts := Elements.parts_of(element)
	var made: String = ("%s + %s: " % [parts[0], parts[1]] if not parts.is_empty() else "") + info["note"]
	board._para(at + Vector2(0, y), made, SMALL_SIZE, board.MUTED, width, 2)
	y += board._font.get_multiline_string_size(made, HORIZONTAL_ALIGNMENT_LEFT, width, SMALL_SIZE, 2).y + 1.0
	var numbers := SealNumbers.line(recipe)
	board._para(at + Vector2(0, y), numbers, SMALL_SIZE, SealNumbers.COLOR, width, NUMBER_LINES)
	y += board._font.get_multiline_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, width, SMALL_SIZE, NUMBER_LINES).y
	if at.y + y - SMALL_SIZE > box.end.y - 2.0:   # the layout test reads `clipped`: nothing may run out of the card
		board.clipped.append("the seal's card: " + numbers)
