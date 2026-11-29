class_name Grimoire
extends RefCounted
## The grimoire: the fifteen blends as a page that fills in. Opened from the title screen
## (the Grimoire button, or G); the overlay (ui/overlay.gd) shows it and passes it the
## mouse. Each blend is a tile with its recipe drawn as the board's own essence marks, so
## the page says what to put in a seal; a blend ever cast in a wave run (Records.blends)
## shows its name on its colour, the rest a "?". The tile under the mouse says more on the
## line under the grid.

const BUTTON_SIZE := Vector2(170.0, 44.0)   ## the button beside Settings on the title screen
const BUTTON_GAP := 16.0                    ## between the two buttons
const KEY := KEY_G
const HEADING := "Grimoire"
const FOUND_FORMAT := "found in wave runs: %d of %d"
const HINT := "G or Esc goes back. Two different essences in one seal blend into something new."
const UNFOUND_NOTE := "Not found yet: cast %s and %s in one seal in a wave run."

# Layout, in the 1280x720 canvas: the panel is where the title's cards are, as Settings.
const COLUMNS := 5
const GRID_TOP := 74.0       ## from the panel's top
const GRID_SIDE := 24.0      ## the grid's margin left and right
const TILE_GAP := 10.0
const TILE_HEIGHT := 76.0
const GLYPH_SIZE := 22.0     ## the essence marks on a tile
const NAME_SIZE := 15
const NOTE_Y := 348.0        ## the hovered tile's line (its baseline), from the panel's top
const NOTE_SIZE := 15
const FOUND_FILL := 0.2      ## how strongly a found blend's tile takes its colour
const UNFOUND_DIM := 0.4     ## how bright an unfound blend's marks are


## The blends in the order the page shows them (Elements.BLENDS's own order).
static func blends() -> Array:
	return Elements.BLENDS.values()


## The two essences that make `blend`, in the order the recipe names them.
static func recipe(blend: String) -> Array:
	return Elements.parts_of(blend)


static func button_rect() -> Rect2:
	var settings := Settings.button_rect()
	return Rect2(Vector2(settings.end.x + BUTTON_GAP, settings.position.y), BUTTON_SIZE)


static func tile_rect(i: int) -> Rect2:
	var panel := Settings.PANEL
	var width := (panel.size.x - GRID_SIDE * 2.0 - TILE_GAP * (COLUMNS - 1)) / COLUMNS
	return Rect2(panel.position.x + GRID_SIDE + (i % COLUMNS) * (width + TILE_GAP), panel.position.y + GRID_TOP + (i / COLUMNS) * (TILE_HEIGHT + TILE_GAP), width, TILE_HEIGHT)


static func back_rect() -> Rect2:
	return Settings.row_rect(Settings.ROWS.find("back"))


## The line under the grid for the tile under the mouse ("" when none is).
static func note(i: int) -> String:
	if i < 0 or i >= blends().size():
		return ""
	var blend: String = blends()[i]
	if blend in Records.blends:
		return "%s: %s" % [Elements.INFO[blend]["name"], Elements.INFO[blend]["note"]]
	var parts := recipe(blend)
	return UNFOUND_NOTE % [parts[0], parts[1]]


## The tile under `mouse`, or -1.
static func tile_at(mouse: Vector2) -> int:
	for i in blends().size():
		if tile_rect(i).has_point(mouse):
			return i
	return -1


# --- Drawing -------------------------------------------------------------------------

## The Grimoire button beside Settings under the title screen's cards.
static func draw_button(c: CanvasItem, mouse: Vector2, parts := []) -> void:
	var box := button_rect()
	var hover := box.has_point(mouse)
	parts.append(["grimoire button", box])
	c.draw_rect(box, Color(Title.CARD, 0.85))
	c.draw_rect(box, Title.GOLD if hover else Title.EDGE, false, 3.0 if hover else 1.5)
	_book(c, box.position + Vector2(24.0, box.size.y / 2.0), Title.GOLD if hover else Title.INK)
	var font := ThemeDB.fallback_font
	c.draw_string(font, box.position + Vector2(46.0, 29.0), HEADING, HORIZONTAL_ALIGNMENT_LEFT, -1, Settings.LABEL_SIZE, Title.GOLD if hover else Title.INK)
	c.draw_string(font, box.position + Vector2(box.size.x - 26.0, 29.0), "G", HORIZONTAL_ALIGNMENT_LEFT, -1, Settings.LABEL_SIZE - 3, Title.MUTED)


## The page, where the title screen's cards were. `parts` and `clipped` as Title.draw.
static func draw_panel(c: CanvasItem, mouse: Vector2, parts := [], clipped := []) -> void:
	Records.load_once()
	var font := ThemeDB.fallback_font
	var panel := Settings.PANEL
	c.draw_rect(Rect2(panel.position + Vector2(0, 8), panel.size), Color(0, 0, 0, 0.35))   # shadow
	c.draw_rect(panel, Title.CARD)
	c.draw_rect(panel, Title.EDGE, false, 1.5)
	parts.append(["grimoire panel", panel])
	var heading_at := panel.position + Vector2(Settings.LABEL_X, 48.0)
	c.draw_string(font, heading_at, HEADING, HORIZONTAL_ALIGNMENT_LEFT, -1, Settings.HEADING_SIZE, Title.GOLD)
	parts.append(["grimoire heading", Title.text_box(heading_at, HEADING, Settings.HEADING_SIZE)])
	var found := FOUND_FORMAT % [blends().filter(func(b): return b in Records.blends).size(), blends().size()]
	var found_w := font.get_string_size(found, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SIZE).x
	var found_at := Vector2(panel.end.x - GRID_SIDE - found_w, heading_at.y)
	c.draw_string(font, found_at, found, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SIZE, Title.MUTED)
	parts.append(["blends found", Title.text_box(found_at, found, NOTE_SIZE)])
	var hovered := tile_at(mouse)
	for i in blends().size():
		_tile(c, i, i == hovered, parts, clipped)
	var line := note(hovered)
	if line != "":
		var note_at := panel.position + Vector2(GRID_SIDE, NOTE_Y)
		c.draw_string(font, note_at, line, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - GRID_SIDE * 2.0, NOTE_SIZE, Title.INK)
		parts.append(["grimoire note", Title.text_box(note_at, line, NOTE_SIZE)])
		if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SIZE).x > panel.size.x - GRID_SIDE * 2.0:
			clipped.append(line)
	var back := back_rect()
	var lit := back.has_point(mouse)
	c.draw_rect(back, Color(0.12, 0.14, 0.21) if lit else Color(0.09, 0.1, 0.16))
	c.draw_rect(back, Title.GOLD if lit else Title.EDGE, false, 3.0 if lit else 1.5)
	var back_w := font.get_string_size("Back", HORIZONTAL_ALIGNMENT_LEFT, -1, Settings.LABEL_SIZE).x
	c.draw_string(font, Vector2(back.get_center().x - back_w / 2.0, back.get_center().y + Settings.LABEL_SIZE * 0.36), "Back", HORIZONTAL_ALIGNMENT_LEFT, -1, Settings.LABEL_SIZE, Title.GOLD if lit else Title.INK)
	parts.append(["back row", back])
	var hint_at := Vector2(Title.LEFT + 2.0, Settings.hint_y())
	c.draw_string(font, hint_at, HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, Settings.HINT_SIZE, Title.MUTED)
	parts.append(["grimoire hint", Title.text_box(hint_at, HINT, Settings.HINT_SIZE)])


## One blend's tile: its recipe as two essence marks, and its name once found.
static func _tile(c: CanvasItem, i: int, hover: bool, parts: Array, clipped: Array) -> void:
	var font := ThemeDB.fallback_font
	var blend: String = blends()[i]
	var box := tile_rect(i)
	var found: bool = blend in Records.blends
	var colour: Color = Elements.INFO[blend]["color"]
	c.draw_rect(box, Color(colour, FOUND_FILL) if found else Color(0.05, 0.06, 0.1, 0.9))
	c.draw_rect(box, Title.GOLD if hover else (Color(colour, 0.8) if found else Color(Title.EDGE, 0.45)), false, 2.0 if hover or found else 1.0)
	parts.append([blend + " tile", box])
	var parts_of := recipe(blend)
	var mid := Vector2(box.get_center().x, box.position.y + 26.0)
	var dim := 1.0 if found else UNFOUND_DIM + (0.3 if hover else 0.0)
	for k in 2:
		var essence: String = parts_of[k]
		SealArt.glyph(c, essence, mid + Vector2(-22.0 if k == 0 else 22.0, 0.0), GLYPH_SIZE, Color(Seal.COLORS[essence], dim), 2.2)
	var plus_w := font.get_string_size("+", HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	c.draw_string(font, mid + Vector2(-plus_w / 2.0, 5.0), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, Color(Title.MUTED, dim))
	var title: String = Elements.INFO[blend]["name"] if found else "?"
	var title_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var title_at := Vector2(box.get_center().x - title_w / 2.0, box.end.y - 13.0)
	c.draw_string(font, title_at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, Title.INK if found else Title.MUTED)
	if title_w > box.size.x - 8.0:
		clipped.append(title)


## A small closed book: two covers and the pages' edge.
static func _book(c: CanvasItem, at: Vector2, color: Color) -> void:
	c.draw_rect(Rect2(at + Vector2(-9.0, -10.0), Vector2(18.0, 20.0)), color, false, 2.5)
	c.draw_line(at + Vector2(-4.0, -10.0), at + Vector2(-4.0, 10.0), color, 2.0)
	c.draw_line(at + Vector2(0.0, -4.0), at + Vector2(6.0, -4.0), color, 1.5)
