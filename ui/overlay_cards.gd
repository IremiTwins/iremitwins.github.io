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
