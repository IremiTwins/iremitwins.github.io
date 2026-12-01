class_name SettingsPanel
extends RefCounted
## The settings panel's layout and drawing (run 215, out of ui/settings.gd, which keeps the
## values and what each row does): where the panel, its rows, bars, switches and Back button
## are, the Settings button under the title's cards, and drawing them all. The overlay
## (ui/overlay.gd) shows it and passes it clicks and keys.

const HINT := "Up and Down choose, Left and Right change, Esc goes back. Or use the mouse."

# Layout, in the 1280x720 canvas (the site's 960x540 frame shows it at 0.75).
const PANEL := Rect2(64.0, 190.0, 624.0, 452.0)   ## where the two mode cards are on the title screen, taller (seven rows and Back)
const ROW_TOP := 74.0          ## first row's top, from the panel's top
const ROW_HEIGHT := 44.0      ## seven rows and the Back button fit the panel
const LABEL_X := 28.0
const CONTROL_X := 270.0       ## left edge of the bars and the switch, from the panel's left
const BAR_WIDTH := 240.0
const BAR_HEIGHT := 10.0
const HEADING_SIZE := Look.HEADING_SIZE
const LABEL_SIZE := 20
const HINT_SIZE := 17

# Colours (the title screen's).
const INK := Title.INK
const MUTED := Title.MUTED
const GOLD := Title.GOLD
const EDGE := Title.EDGE
const CARD := Title.CARD
const TRACK := Color(0.22, 0.25, 0.34)
const QUIET := 0.4   ## how bright the volume row is while the sound is off (it does nothing then)
const BUTTON_HEIGHT := 44.0
const BUTTON_GAP := 16.0     ## between Back and Reset to defaults
const BUTTON_PAD := 22.0     ## each side of a button's words
const BUTTON_MIN := 150.0    ## Back's width
const BUTTON_ORDER := ["back", "reset"]   ## left to right (the keys reach Reset first, from the rows above)


# --- Layout --------------------------------------------------------------------------

## The whole row, for hovering and clicking.
static func row_rect(i: int) -> Rect2:
	var id: String = Settings.ROWS[i]
	if id in Settings.BUTTONS:   # side by side on the bottom line: Back, then Reset to defaults
		var x := PANEL.position.x + LABEL_X
		for other in BUTTON_ORDER.slice(0, BUTTON_ORDER.find(id)):
			x += button_width(other) + BUTTON_GAP
		return Rect2(Vector2(x, PANEL.end.y - 66.0), Vector2(button_width(id), BUTTON_HEIGHT))
	return Rect2(PANEL.position.x + 12.0, PANEL.position.y + ROW_TOP + i * ROW_HEIGHT, PANEL.size.x - 24.0, ROW_HEIGHT - 6.0)


## A bottom button's width: its words and some room, never narrower than Back.
static func button_width(id: String) -> float:
	var w := ThemeDB.fallback_font.get_string_size(Settings.LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
	return maxf(BUTTON_MIN, ceilf(w + BUTTON_PAD * 2.0))


## The bar (volume, look) or the switch (sound, full screen) on a row.
static func bar_rect(i: int) -> Rect2:
	var row := row_rect(i)
	var y := row.position.y + row.size.y / 2.0
	if Settings.ROWS[i] in Settings.SWITCHES:
		return Rect2(PANEL.position.x + CONTROL_X, y - 14.0, 64.0, 28.0)
	return Rect2(PANEL.position.x + CONTROL_X, y - BAR_HEIGHT / 2.0, BAR_WIDTH, BAR_HEIGHT)


## Where a click on a bar is caught: the bar, taller, so it is easy to hit.
static func bar_hit(i: int) -> Rect2:
	return bar_rect(i).grow_individual(10.0, 16.0, 10.0, 16.0)


## The title screen's way in.
static func button_rect() -> Rect2:
	return Rect2(Title.LEFT, Title.footer_y() + 30.0, 170.0, 44.0)


static func hint_y() -> float:
	return PANEL.end.y + 44.0


# --- Drawing -------------------------------------------------------------------------

## The Settings button under the title screen's cards.
static func draw_button(c: CanvasItem, mouse: Vector2, parts := []) -> void:
	var box := button_rect()
	parts.append(["settings button", box])
	var hover := box.has_point(mouse)
	c.draw_rect(box, Color(CARD, 0.85))
	c.draw_rect(box, GOLD if hover else EDGE, false, 3.0 if hover else 1.5)
	var font := ThemeDB.fallback_font
	_gear(c, box.position + Vector2(24.0, box.size.y / 2.0), GOLD if hover else INK)
	c.draw_string(font, box.position + Vector2(46.0, 29.0), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, GOLD if hover else INK)
	c.draw_string(font, box.position + Vector2(box.size.x - 26.0, 29.0), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE - 3, MUTED)


## The panel, where the title screen's cards were. `parts` gets what it draws, as Title.draw.
static func draw_panel(c: CanvasItem, tree: SceneTree, mouse: Vector2, selected: int, parts := []) -> void:
	var font := ThemeDB.fallback_font
	Look.panel(c, PANEL)
	c.draw_string(font, PANEL.position + Vector2(LABEL_X, 48.0), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, HEADING_SIZE, GOLD)
	parts.append(["settings panel", PANEL])
	parts.append(["settings heading", Title.text_box(PANEL.position + Vector2(LABEL_X, 48.0), "Settings", HEADING_SIZE)])
	for i in Settings.ROWS.size():
		var id: String = Settings.ROWS[i]
		var row := row_rect(i)
		var lit := i == selected or row.has_point(mouse)
		var text_y := row.position.y + row.size.y / 2.0 + LABEL_SIZE * 0.36
		parts.append([id + " row", row])
		if id in Settings.BUTTONS:
			var idle := id == "reset" and Settings.at_defaults()   # nothing to put back: dimmed
			var shade := QUIET if idle else 1.0
			Look.button(c, row, lit and not idle)
			var w := font.get_string_size(Settings.LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
			c.draw_string(font, Vector2(row.get_center().x - w / 2.0, text_y), Settings.LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, Color(GOLD if lit and not idle else INK, shade))
			parts.append([id + " label", Title.text_box(Vector2(row.get_center().x - w / 2.0, text_y), Settings.LABELS[id], LABEL_SIZE)])
			continue
		if lit:
			c.draw_rect(row, Color(1, 1, 1, 0.05))
			c.draw_rect(Rect2(row.position, Vector2(3.0, row.size.y)), GOLD)
		c.draw_string(font, Vector2(PANEL.position.x + LABEL_X, text_y), Settings.LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, GOLD if lit else INK)
		parts.append([id + " label", Title.text_box(Vector2(PANEL.position.x + LABEL_X, text_y), Settings.LABELS[id], LABEL_SIZE)])
		var quiet := Settings.dimmed(id)
		if Settings.KEYS.has(id):
			var after := font.get_string_size(Settings.LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
			c.draw_string(font, Vector2(PANEL.position.x + LABEL_X + after + 12.0, text_y), Settings.KEYS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE - 3, MUTED)
			parts.append([id + " key", Title.text_box(Vector2(PANEL.position.x + LABEL_X + after + 12.0, text_y), Settings.KEYS[id], LABEL_SIZE - 3)])
		var bar := bar_rect(i)
		var value := Settings.value_text(tree, id)
		parts.append([id + " control", bar])
		if id in Settings.SWITCHES:
			var on := Settings.is_on(tree, id)
			c.draw_rect(bar, GOLD if on else TRACK)
			var knob := Vector2(bar.end.x - 14.0 if on else bar.position.x + 14.0, bar.get_center().y)
			c.draw_circle(knob, 10.0, INK if on else MUTED)
		else:
			var t := Settings.fraction(id)
			var fade := QUIET if quiet else 1.0
			c.draw_rect(bar, Color(TRACK, fade))
			c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * t, bar.size.y)), Color(GOLD if lit else EDGE, fade))
			var knob := Vector2(bar.position.x + bar.size.x * t, bar.get_center().y)
			c.draw_circle(knob, 11.0 if lit else 9.0, Color(INK, fade))
		c.draw_string(font, Vector2(bar.end.x + 22.0, text_y), "muted" if quiet else value, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, MUTED if quiet else INK if lit else MUTED)
		parts.append([id + " value", Title.text_box(Vector2(bar.end.x + 22.0, text_y), "muted" if quiet else value, LABEL_SIZE)])
	c.draw_string(font, Vector2(Title.LEFT + 2.0, hint_y()), HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, MUTED)
	parts.append(["settings hint", Title.text_box(Vector2(Title.LEFT + 2.0, hint_y()), HINT, HINT_SIZE)])


## A small cog: a ring with six teeth.
static func _gear(c: CanvasItem, at: Vector2, color: Color) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		c.draw_line(at + Vector2.from_angle(a) * 6.0, at + Vector2.from_angle(a) * 10.5, color, 3.5)
	c.draw_arc(at, 6.5, 0.0, TAU, 20, color, 3.0, true)
