class_name Grimoire
extends RefCounted
## The grimoire: two pages that fill in. Opened from the title screen (the Grimoire button,
## or G); the overlay (ui/overlay.gd) shows it, keeps which page is up and passes it the
## mouse. Page 0, blends: each blend is a tile with its recipe drawn as the board's own
## essence marks, so the page says what to put in a seal; one ever cast in a wave run
## (Records.blends) shows its name on its colour, the rest a "?". Page 1, reactions: each
## way a spell turns one patch into another (Patches.reactions()), as the two patches'
## colours with an arrow; one seen in a wave run (Records.reactions) is named. The tile
## under the mouse says more on the line under the grid. Tab, or the tabs, switch pages.

const BUTTON_SIZE := Vector2(170.0, 44.0)   ## the button beside Settings on the title screen
const BUTTON_GAP := 16.0                    ## between the two buttons
const KEY := KEY_G
const HEADING := "Grimoire"
const PAGE_KEY := KEY_TAB
const TABS := ["Blends %d/%d", "Reactions %d/%d"]   ## the two tabs, with found / all
const HINT := "Found in wave runs. Tab switches page; G or Esc goes back."
const UNFOUND_NOTE := "Not found yet: cast %s and %s in one seal in a wave run."
const REACTION_NOTE := "%s on %s turns it to %s."
const REACTION_UNFOUND := "Not found yet: in a wave run, try %s on %s."
## The patches' names as the page says them (world/zone.gd's kinds).
const PATCH_NAMES := {"puddle": "a puddle", "ice": "ice", "flames": "flames", "steam": "steam", "magma": "magma",
	"rain": "rain", "stormpool": "a storm pool", "mud": "mud", "blizzard": "a blizzard"}

# Layout, in the 1280x720 canvas: the panel is where the title's cards are, as Settings.
const COLUMNS := [5, 4]     ## tiles across, per page
const TAB_X := 200.0         ## the first tab's left edge, from the panel's left
const TAB_SIZE := Vector2(168.0, 34.0)
const TAB_GAP := 8.0
const SWATCH := 13.0         ## a patch's colour disc on a reaction tile, its radius
const GRID_TOP := 74.0       ## from the panel's top
const GRID_SIDE := 24.0      ## the grid's margin left and right
const TILE_GAP := 10.0
const TILE_HEIGHT := 76.0
const GLYPH_SIZE := 22.0     ## the essence marks on a tile
const NAME_SIZE := 15
const NOTE_Y := 348.0        ## the hovered tile's line (its baseline), from the panel's top
const NOTE_SIZE := 15
const COUNT_SIZE := 11       ## a found blend's cast count, in its tile's top right corner, above the marks (run 259)
const COUNT_FORMAT := "x%d"
const FOUND_FILL := 0.2      ## how strongly a found blend's tile takes its colour
const UNFOUND_DIM := 0.4     ## how bright an unfound blend's marks are


## The blends in the order the page shows them (Elements.BLENDS's own order).
static func blends() -> Array:
	return Elements.BLENDS.values()


## The reactions in the order the page shows them.
static func reactions() -> Array:
	return Patches.reactions()


## How many tiles page `page` has, and how many of them are found.
static func total(page: int) -> int:
	return blends().size() if page == 0 else reactions().size()


static func found(page: int) -> int:
	if page == 0:
		return blends().filter(func(b): return b in Records.blends).size()
	return reactions().filter(func(r): return Records.key(r["from"], r["to"]) in Records.reactions).size()


static func tab_rect(page: int) -> Rect2:
	return Rect2(SettingsPanel.PANEL.position + Vector2(TAB_X + page * (TAB_SIZE.x + TAB_GAP), 22.0), TAB_SIZE)


## The two essences that make `blend`, in the order the recipe names them.
static func recipe(blend: String) -> Array:
	return Elements.parts_of(blend)


static func button_rect() -> Rect2:
	var settings := SettingsPanel.button_rect()
	return Rect2(Vector2(settings.end.x + BUTTON_GAP, settings.position.y), BUTTON_SIZE)


static func tile_rect(i: int, page := 0) -> Rect2:
	var panel := SettingsPanel.PANEL
	var across: int = COLUMNS[page]
	var width := (panel.size.x - GRID_SIDE * 2.0 - TILE_GAP * (across - 1)) / across
	return Rect2(panel.position.x + GRID_SIDE + (i % across) * (width + TILE_GAP), panel.position.y + GRID_TOP + (i / across) * (TILE_HEIGHT + TILE_GAP), width, TILE_HEIGHT)


static func back_rect() -> Rect2:
	return SettingsPanel.row_rect(Settings.ROWS.find("back"))


## The line under the grid for the tile under the mouse ("" when none is).
static func note(i: int, page := 0) -> String:
	if i < 0 or i >= total(page):
		return ""
	if page == 1:
		var r: Dictionary = reactions()[i]
		if Records.key(r["from"], r["to"]) in Records.reactions:
			var spells: Array = r["by"].map(func(e): return Elements.INFO[e]["name"].to_lower())
			var who: String = spells[0] if spells.size() == 1 else ", ".join(spells.slice(0, -1)) + " or " + spells[-1]
			var times := Records.times_seen(Records.key(r["from"], r["to"]))
			return (REACTION_NOTE % [who.substr(0, 1).to_upper() + who.substr(1), PATCH_NAMES[r["from"]], PATCH_NAMES[r["to"]].trim_prefix("a ")]) + " Seen %d %s." % [times, "time" if times == 1 else "times"]
		return REACTION_UNFOUND % [Elements.INFO[r["by"][0]]["name"].to_lower(), PATCH_NAMES[r["from"]]]
	var blend: String = blends()[i]
	if blend in Records.blends:
		var times := Records.casts_of(blend)
		return "%s: %s. Cast %d %s." % [Elements.INFO[blend]["name"], Elements.INFO[blend]["note"].trim_suffix("."), times, "time" if times == 1 else "times"]
	var parts := recipe(blend)
	return UNFOUND_NOTE % [parts[0], parts[1]]


## The tile under `mouse`, or -1.
static func tile_at(mouse: Vector2, page := 0) -> int:
	for i in total(page):
		if tile_rect(i, page).has_point(mouse):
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
	c.draw_string(font, box.position + Vector2(46.0, 29.0), HEADING, HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE, Title.GOLD if hover else Title.INK)
	c.draw_string(font, box.position + Vector2(box.size.x - 26.0, 29.0), "G", HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE - 3, Title.MUTED)


## The page, where the title screen's cards were. `parts` and `clipped` as Title.draw.
static func draw_panel(c: CanvasItem, mouse: Vector2, parts := [], clipped := [], page := 0) -> void:
	Records.load_once()
	var font := ThemeDB.fallback_font
	var panel := SettingsPanel.PANEL
	Look.panel(c, panel)
	parts.append(["grimoire panel", panel])
	var heading_at := panel.position + Vector2(SettingsPanel.LABEL_X, 48.0)
	c.draw_string(font, heading_at, HEADING, HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.HEADING_SIZE, Title.GOLD)
	parts.append(["grimoire heading", Title.text_box(heading_at, HEADING, SettingsPanel.HEADING_SIZE)])
	for p in TABS.size():
		_tab(c, p, p == page, tab_rect(p).has_point(mouse), parts)
	var hovered := tile_at(mouse, page)
	for i in total(page):
		if page == 0:
			_tile(c, i, i == hovered, parts, clipped)
		else:
			_reaction_tile(c, i, i == hovered, parts, clipped)
	var line := note(hovered, page)
	if line != "":
		var note_at := panel.position + Vector2(GRID_SIDE, NOTE_Y)
		c.draw_string(font, note_at, line, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - GRID_SIDE * 2.0, NOTE_SIZE, Title.INK)
		parts.append(["grimoire note", Title.text_box(note_at, line, NOTE_SIZE)])
		if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SIZE).x > panel.size.x - GRID_SIDE * 2.0:
			clipped.append(line)
	var back := back_rect()
	var lit := back.has_point(mouse)
	Look.button(c, back, lit)
	var back_w := font.get_string_size("Back", HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE).x
	c.draw_string(font, Vector2(back.get_center().x - back_w / 2.0, back.get_center().y + SettingsPanel.LABEL_SIZE * 0.36), "Back", HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE, Title.GOLD if lit else Title.INK)
	parts.append(["back row", back])
	var hint_at := Vector2(Title.LEFT + 2.0, SettingsPanel.hint_y())
	c.draw_string(font, hint_at, HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.HINT_SIZE, Title.MUTED)
	parts.append(["grimoire hint", Title.text_box(hint_at, HINT, SettingsPanel.HINT_SIZE)])


## One blend's tile: its recipe as two essence marks, and its name once found.
static func _tile(c: CanvasItem, i: int, hover: bool, parts: Array, clipped: Array) -> void:
	var font := ThemeDB.fallback_font
	var blend: String = blends()[i]
	var box := tile_rect(i)
	var found: bool = blend in Records.blends
	var colour: Color = Elements.INFO[blend]["color"]
	c.draw_rect(box, Color(colour, FOUND_FILL) if found else Color(Look.SHADE, 0.9))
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
	if found:   # how many wave-run casts have held it (Records.casts_of)
		var count: String = COUNT_FORMAT % Records.casts_of(blend)
		var count_w := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE).x
		var count_at := Vector2(box.end.x - count_w - 4.0, box.position.y + COUNT_SIZE + 1.0)
		c.draw_string(font, count_at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE, Title.MUTED)
		parts.append([blend + " count", Rect2(count_at - Vector2(0, COUNT_SIZE * 0.95), Vector2(count_w, COUNT_SIZE * 1.25))])


## A page's tab beside the heading: its name and how many of its tiles are found.
static func _tab(c: CanvasItem, page: int, up: bool, hover: bool, parts: Array) -> void:
	var font := ThemeDB.fallback_font
	var box := tab_rect(page)
	c.draw_rect(box, Color(0.16, 0.19, 0.28) if up else Color(Look.CARD, 1.0))
	c.draw_rect(box, Title.GOLD if up or hover else Color(Title.EDGE, 0.6), false, 2.0 if up else 1.0)
	var text: String = TABS[page] % [found(page), total(page)]
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SIZE).x
	c.draw_string(font, Vector2(box.get_center().x - w / 2.0, box.get_center().y + NOTE_SIZE * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SIZE, Title.GOLD if up else Title.MUTED)
	parts.append(["tab %d" % page, box])


## One reaction's tile: the patch before and after as colour discs with an arrow, named once found.
static func _reaction_tile(c: CanvasItem, i: int, hover: bool, parts: Array, clipped: Array) -> void:
	var font := ThemeDB.fallback_font
	var r: Dictionary = reactions()[i]
	var box := tile_rect(i, 1)
	var seen: bool = Records.key(r["from"], r["to"]) in Records.reactions
	var after: Color = Zone.KINDS[r["to"]]["color"]
	c.draw_rect(box, Color(after.r, after.g, after.b, FOUND_FILL) if seen else Color(Look.SHADE, 0.9))
	c.draw_rect(box, Title.GOLD if hover else (Color(after.r, after.g, after.b, 0.8) if seen else Color(Title.EDGE, 0.45)), false, 2.0 if hover or seen else 1.0)
	parts.append(["%s>%s tile" % [r["from"], r["to"]], box])
	var mid := Vector2(box.get_center().x, box.position.y + 26.0)
	var dim := 1.0 if seen else UNFOUND_DIM + (0.3 if hover else 0.0)
	for k in 2:
		var kind: String = r["from"] if k == 0 else r["to"]
		var colour: Color = Zone.KINDS[kind]["color"]
		var at := mid + Vector2(-30.0 if k == 0 else 30.0, 0.0)
		c.draw_circle(at, SWATCH, Color(colour.r, colour.g, colour.b, dim))
		c.draw_arc(at, SWATCH, 0.0, TAU, 24, Color(0, 0, 0, 0.6 * dim), 1.5, true)
	SealArt.arrow(c, mid + Vector2(-12.0, 0.0), mid + Vector2(12.0, 0.0), Color(Title.MUTED, dim), 2.0)
	var title: String = "%s to %s" % [PATCH_NAMES[r["from"]].trim_prefix("a "), PATCH_NAMES[r["to"]].trim_prefix("a ")] if seen else "?"
	var title_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var title_at := Vector2(box.get_center().x - title_w / 2.0, box.end.y - 13.0)
	c.draw_string(font, title_at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, Title.INK if seen else Title.MUTED)
	if title_w > box.size.x - 8.0:
		clipped.append(title)
	if seen:   # how many times it has happened in wave runs (run 281), as a blend tile counts its casts
		var count: String = COUNT_FORMAT % Records.times_seen(Records.key(r["from"], r["to"]))
		var count_w := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE).x
		var count_at := Vector2(box.end.x - count_w - 4.0, box.position.y + COUNT_SIZE + 1.0)
		c.draw_string(font, count_at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, COUNT_SIZE, Title.MUTED)
		parts.append(["%s>%s count" % [r["from"], r["to"]], Rect2(count_at - Vector2(0, COUNT_SIZE * 0.95), Vector2(count_w, COUNT_SIZE * 1.25))])


## A small closed book: two covers and the pages' edge.
static func _book(c: CanvasItem, at: Vector2, color: Color) -> void:
	c.draw_rect(Rect2(at + Vector2(-9.0, -10.0), Vector2(18.0, 20.0)), color, false, 2.5)
	c.draw_line(at + Vector2(-4.0, -10.0), at + Vector2(-4.0, 10.0), color, 2.0)
	c.draw_line(at + Vector2(0.0, -4.0), at + Vector2(6.0, -4.0), color, 1.5)
