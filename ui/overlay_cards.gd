class_name OverlayCards
extends RefCounted
## Drawing the screens of cards in ui/overlay.gd, split out of it (loop run 200): the cards
## after a wave, the end of a run (its headline and tally) and the pause screen. The overlay
## keeps what is on show and what a choice does; this draws it, on the overlay (`ov`).

const INK := Look.INK
const MUTED := Look.MUTED
const GOLD := Look.GOLD
const BOON_EDGE := Color(0.55, 0.75, 1.0)   ## a boon's (and a plain choice's) title and resting edge; a scroll's is gold
const KEY_AT := Vector2(30.0, 30.0)         ## a card's key disc, from the card's top left
## The cards after a wave: what kind of card each is (a line under its title, so the three
## look alike) and the sizes of that line and of what it does.
const KIND_SCROLL := "a new word for your seals"
const KIND_BOON := "a boon for this run"
const KIND_SIZE := 15
const EDGE_RESTING := 0.65       ## how bright a card's edge is when the mouse is not on it (hovered: full)
const PICTURE_Y := 34.0         ## a card's picture, its middle this far below the card's top (top right corner)
const TITLE_Y := 82.0           ## a card's title (its baseline), below the picture so a long title runs clear of it
const KIND_Y := 104.0
const CARD_TEXT_SIZE := 16
const CARD_TEXT_LINES := 4
const CARD_TEXT_WIDTH := 264.0   ## the card's width less its margins
const LINE_SIZE := 17            ## the end-of-run tally under the headline
const LINE_GAP := 26.0
# The pause screen's row of the seals in hand (run 257), under the line at the bottom.
const HAND_ICON := 56.0         ## one slot's box
const HAND_GAP := 10.0          ## between slots
const HAND_BELOW := 200.0       ## the row's top, below the middle of the screen
const HAND_LABEL := "Seals in hand"
const HAND_CHOSEN := "%s, %d mana"   ## under the row, the chosen seal (run 272)
const HAND_EMPTY := "Slot %d is empty: Q opens the board"
# The end screen's row of waves (run 267), under the line at the bottom: a pip per wave reached
# this session; this run's filled, an earlier run's further ones hollow, the best ever gold.
const PIP_RADIUS := 7.0
const PIP_GAP := 7.0
const PIP_BELOW := 186.0       ## the row's middle, below the middle of the screen
const PIPS_MOST := 25          ## more waves than this: the row stops with "+N"


## Draws the screen of cards on show (`ov.screen`: "cards", "fallen" or "paused").
static func draw(ov: Control) -> void:
	ov.draw_rect(Rect2(Vector2.ZERO, ov.size), Look.DIM)
	centred(ov, ov.size.y / 2.0 - 160.0 - LINE_GAP * ov._lines.size(), ov._headline, Look.HEADING_SIZE, GOLD)
	for n in ov._lines.size():
		centred(ov, ov.size.y / 2.0 - 150.0 - LINE_GAP * (ov._lines.size() - 1 - n), ov._lines[n], LINE_SIZE, MUTED)
	for i in ov._choices.size():
		var card: Dictionary = ov._choices[i]
		var hover: bool = ov._box(i).has_point(ov._mouse)
		# Under the mouse a card rises a little, as on the title screen, and its edge and number light up.
		var box: Rect2 = ov._box(i)
		box.position.y -= Title.HOVER_LIFT if hover else 0.0
		var edge: Color = GOLD if card.get("scroll", false) else BOON_EDGE
		Look.panel(ov, box, hover, Color(edge, EDGE_RESTING))
		Look.key_disc(ov, box.position + KEY_AT, str(i + 1), hover)
		ov.parts.append(["card %d" % (i + 1), ov._box(i)])
		if ov.screen == "cards":   # a picture of what it gives, in the top right corner
			var picture: Vector2 = box.position + Vector2(box.size.x - 40.0, PICTURE_Y)
			CardArt.draw(ov, card["id"], picture, 1.0 if hover else 0.0)
			ov.parts.append(["card %d picture" % (i + 1), CardArt.rect(picture)])
		var title_width: float = ov._font.get_string_size(card["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		if title_width > box.size.x - 36.0:
			ov.clipped.append(card["title"])
		ov.parts.append(["card %d title" % (i + 1), Rect2(box.position + Vector2(18, TITLE_Y - 24 * 0.95), Vector2(title_width, 24 * 1.25))])
		ov.draw_string(ov._font, box.position + Vector2(18, TITLE_Y), card["title"], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 36.0, 24, edge)
		var kind: String = kind_of(ov.screen, card)
		if kind != "":
			ov.draw_string(ov._font, box.position + Vector2(18, KIND_Y), kind, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_SIZE, MUTED)
		ov.draw_multiline_string(ov._font, box.position + Vector2(18, 134), card["text"], HORIZONTAL_ALIGNMENT_LEFT, CARD_TEXT_WIDTH, CARD_TEXT_SIZE, CARD_TEXT_LINES, INK)
	centred(ov, ov.size.y / 2.0 + 160.0, ov._detail, 15, MUTED)
	if ov.screen == "fallen" and not ov.pips.is_empty():
		draw_pips(ov, ov.pips)
	if ov.screen == "paused":
		var mage := ov.get_tree().get_first_node_in_group("player")
		if mage != null and mage.get("spellbook") is Spellbook:
			draw_hand(ov, mage.spellbook)


## Where slot `i` of the pause screen's row goes (`count` slots, centred).
static func hand_box(ov: Control, i: int, count: int) -> Rect2:
	var width := count * HAND_ICON + (count - 1) * HAND_GAP
	var left := (ov.size.x - width) / 2.0
	return Rect2(left + i * (HAND_ICON + HAND_GAP), ov.size.y / 2.0 + HAND_BELOW, HAND_ICON, HAND_ICON)


## The pause screen's row: each slot's seal as drawn, its number and cost, the chosen one
## outlined, so a pause is a moment to plan (run 257). An empty slot shows a faint ring.
static func draw_hand(ov: Control, book: Spellbook) -> void:
	var count: int = book.slots.size()
	if count == 0:
		return
	var first := hand_box(ov, 0, count)
	centred(ov, first.position.y - 10.0, HAND_LABEL, 15, MUTED)
	for i in count:
		var slot: Dictionary = book.slots[i]
		var box := hand_box(ov, i, count)
		var chosen: bool = i == book.active
		ov.draw_rect(box, Color(0.05, 0.06, 0.1, 0.8 if chosen else 0.55))
		if slot["marks"].is_empty():
			SealArt.dashed_circle(ov, box.get_center() + Vector2(0, 2.0), HAND_ICON * 0.3, Color(MUTED, 0.4), 1.5)
		else:
			SealArt.draw(ov, slot["marks"], slot["reading"], box.position, HAND_ICON / InkReader.CANVAS, 0.55, book.slots)
		ov.draw_rect(box, Color(GOLD, 0.95) if chosen else Color(1, 1, 1, 0.3), false, 2.0 if chosen else 1.0)
		ov.draw_string(ov._font, box.position + Vector2(4.0, 14.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK if chosen else MUTED)
		if slot["tree"] != null:
			var cost := str(slot["cost"])
			var w: float = ov._font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			ov.draw_string(ov._font, box.end - Vector2(w + 4.0, 4.0), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK if chosen else MUTED)
		ov.parts.append(["hand slot %d" % (i + 1), box])
	centred(ov, first.position.y + HAND_ICON + 22.0, chosen_line(book), 15, INK)


## The line under the pause screen's row: the chosen seal's name and cost, or how to fill it.
static func chosen_line(book: Spellbook) -> String:
	var chosen: Dictionary = book.chosen()
	if chosen["tree"] == null:
		return HAND_EMPTY % (book.active + 1)
	return HAND_CHOSEN % [chosen["name"], chosen["cost"]]


## The line under a card's title on `screen`: what kind of card it is ("" off the cards screen).
static func kind_of(screen: String, card: Dictionary) -> String:
	if screen != "cards":
		return ""
	return KIND_SCROLL if card.get("scroll", false) else KIND_BOON


## A line of text centred across the overlay at height `y`, recorded in its parts.
static func centred(ov: Control, y: float, text: String, font_size: int, color: Color) -> void:
	var width: float = ov._font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	ov.draw_string(ov._font, Vector2(ov.size.x / 2.0 - width / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if text != "":
		ov.parts.append([text, Rect2(ov.size.x / 2.0 - width / 2.0, y - font_size * 0.95, width, font_size * 1.25)])


## The centre of pip `i` (0 = wave 1) of a row of `count`.
static func pip_center(ov: Control, i: int, count: int) -> Vector2:
	var shown := mini(count, PIPS_MOST)
	var width := shown * PIP_RADIUS * 2.0 + (shown - 1) * PIP_GAP
	return Vector2((ov.size.x - width) / 2.0 + PIP_RADIUS + i * (PIP_RADIUS * 2.0 + PIP_GAP), ov.size.y / 2.0 + PIP_BELOW)


## The end screen's row: a pip per wave reached this session (`pips`: run, session, record).
static func draw_pips(ov: Control, pips: Dictionary) -> void:
	var count: int = pips["session"]
	if count <= 0:
		return
	for i in mini(count, PIPS_MOST):
		var wave := i + 1
		var at := pip_center(ov, i, count)
		var best: bool = wave == pips["record"]
		var colour: Color = GOLD if best else INK
		if wave <= pips["run"]:
			ov.draw_circle(at, PIP_RADIUS, Color(colour, 0.95 if best else 0.7))
		else:
			ov.draw_arc(at, PIP_RADIUS - 1.0, 0.0, TAU, 16, Color(colour, 0.7), 1.5, true)
		if best:
			ov.draw_arc(at, PIP_RADIUS + 2.5, 0.0, TAU, 20, Color(GOLD, 0.8), 1.5, true)
		ov.parts.append(["wave pip %d" % wave, Rect2(at - Vector2.ONE * PIP_RADIUS, Vector2.ONE * PIP_RADIUS * 2.0)])
	if count > PIPS_MOST:
		var after := pip_center(ov, PIPS_MOST - 1, count) + Vector2(PIP_RADIUS + 6.0, 5.0)
		ov.draw_string(ov._font, after, "+%d" % (count - PIPS_MOST), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
