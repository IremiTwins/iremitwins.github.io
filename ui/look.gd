class_name Look
extends RefCounted
## One look for every panel (loop/BOARD_PLAN.md slice F): the title screen's dark cards,
## edged in blue and lit gold under the mouse, with gold headings. The title, settings,
## grimoire, the cards after a wave, the end of a run, the pause screen and the seal board
## all take their colours and their panels from here, so they read as one game.
## The essences' own colours stay in Seal.COLORS.

# Colours.
const INK := Color(0.95, 0.95, 0.97)       ## body text
const MUTED := Color(0.78, 0.8, 0.86)      ## quieter text: hints, kinds, tallies
const GOLD := Color(1.0, 0.82, 0.4)        ## headings, and whatever the mouse is on
const EDGE := Color(0.55, 0.75, 1.0, 0.7)  ## a panel's edge at rest
const CARD := Color(0.07, 0.08, 0.13, 0.92)   ## a panel's fill
const CARD_LIT := Color(0.12, 0.14, 0.21, 0.97)   ## a card's or button's fill under the mouse
const BUTTON := Color(0.09, 0.1, 0.16)     ## a button's fill on a panel (Back)
const SHADE := Color(0.02, 0.03, 0.06)     ## the darkest colour, for discs and backdrops
const DIM := Color(0.03, 0.04, 0.07, 0.8)  ## over the world behind a screen that stops the game

# Panels.
const EDGE_WIDTH := 1.5       ## a panel's edge at rest
const EDGE_LIT_WIDTH := 3.0   ## under the mouse
const SHADOW_DROP := 8.0      ## how far below a panel its shadow falls
const SHADOW := Color(0, 0, 0, 0.35)
const HEADING_SIZE := 30      ## a screen's heading (Settings, Grimoire, Paused...)
const DISC_RADIUS := 15.0     ## the disc a card's key sits in
const DISC_TEXT_SIZE := 18


## A panel: its shadow, its fill and its edge (gold and thicker when `lit`). `edge` is
## the resting edge (a scroll's card rests gold); `shadow` off for panels on panels.
static func panel(c: CanvasItem, box: Rect2, lit := false, edge := EDGE, shadow := true) -> void:
	for r in panel_rects(box, lit, edge, shadow):
		c.draw_rect(r[0], r[1], r[2], r[3])


## What a panel is made of, in drawing order: [rect, colour, filled, edge width].
static func panel_rects(box: Rect2, lit := false, edge := EDGE, shadow := true) -> Array:
	var rects: Array = []
	if shadow:
		rects.append([Rect2(box.position + Vector2(0, SHADOW_DROP), box.size), SHADOW, true, -1.0])
	rects.append([box, CARD_LIT if lit else CARD, true, -1.0])
	rects.append([box, GOLD if lit else edge, false, EDGE_LIT_WIDTH if lit else EDGE_WIDTH])
	return rects


## A button on a panel (Back): a little lighter than the panel, no shadow.
static func button(c: CanvasItem, box: Rect2, lit := false) -> void:
	c.draw_rect(box, CARD_LIT if lit else BUTTON)
	c.draw_rect(box, GOLD if lit else EDGE, false, EDGE_LIT_WIDTH if lit else EDGE_WIDTH)


## A key to press, in a dark disc with a gold ring (the title's cards, the cards after a wave).
static func key_disc(c: CanvasItem, middle: Vector2, key: String, lit := false) -> void:
	var font := ThemeDB.fallback_font
	c.draw_circle(middle, DISC_RADIUS, Color(SHADE, 0.85))
	c.draw_arc(middle, DISC_RADIUS, 0.0, TAU, 32, GOLD, EDGE_LIT_WIDTH if lit else 2.0, true)
	var w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, DISC_TEXT_SIZE).x
	c.draw_string(font, middle + Vector2(-w / 2.0, DISC_TEXT_SIZE * 0.36), key, HORIZONTAL_ALIGNMENT_LEFT, -1, DISC_TEXT_SIZE, GOLD if lit else INK)
