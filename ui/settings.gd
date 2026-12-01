class_name Settings
extends RefCounted
## The settings: how loud the game is, sound on or off (also M in play), how fast the
## mouse turns the camera, and full screen. Opened from the title screen (the Settings button, or S); the overlay
## (ui/overlay.gd) shows the panel and passes it clicks and keys, this file holds the
## values, lays the panel out and draws it.
##
## The values live in their own small file, user://settings.cfg, not in the spellbook's
## save: a wave run never writes the spellbook, and settings must hold there too. Old
## spellbook saves are untouched, except that sound off used to be a spellbook note: the
## first time there is no settings file with it, that old note is read once (_old_mute). Full screen is not kept: a browser only allows it
## straight after a click, so it is whatever the window is now.

const PATH := "user://settings.cfg"

const VOLUME_DEFAULT := 1.0   ## sound volume, 0 (silent) to 1 (the sounds as made)
const VOLUME_STEP := 0.1      ## one press of Left or Right
const LOOK_DEFAULT := 1.0     ## mouse look speed, times the mage's own (mouse_sensitivity in player/player.gd)
const LOOK_MIN := 0.25
const LOOK_MAX := 3.0
const LOOK_STEP := 0.25
const SHAKE_DEFAULT := 1.0    ## screen shake, times the shakes in player/camera_shake.gd (0 = none)
const SHAKE_STEP := 0.25
const FLASHES_DEFAULT := 1.0  ## bright flashes (hit flashes, burst and casting light), times as made
const FLASHES_MIN := 0.25     ## never quite none: a hit still has to show
const FLASHES_STEP := 0.25
const HUD_DEFAULT := 1.0      ## the HUD's size (its text, bars and slots), times as made (run 206)
const HUD_MIN := 0.9
const HUD_MAX := 1.25
const HUD_STEP := 0.05

const ROWS := ["volume", "sound", "look", "shake", "flashes", "hud", "fullscreen", "back"]
const LABELS := {"volume": "Volume", "sound": "Sound", "look": "Mouse look speed", "shake": "Screen shake", "flashes": "Bright flashes", "hud": "HUD size", "fullscreen": "Full screen", "back": "Back"}
const BARS := ["volume", "look", "shake", "flashes", "hud"]   ## rows that are a bar to drag
const KEYS := {"sound": "M"}               ## a key that does the same in play, shown small after the label
const SWITCHES := ["sound", "fullscreen"]  ## rows that are an on/off switch, not a bar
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

static var volume := VOLUME_DEFAULT
static var look := LOOK_DEFAULT
static var shake := SHAKE_DEFAULT
static var flashes := FLASHES_DEFAULT
static var hud := HUD_DEFAULT
static var hero := "mage"   ## who you play: "mage" or "knight" (C on the title screen; player/knight.gd)
static var arena := "forest"   ## where you play: a world/biomes.gd place, "forest" or "frozen_ruins" (A on the title screen)
static var sound := true
static var seen: Array = []   ## one-time things already shown (e.g. "waves_intro"), kept with the settings   ## false: every sound is off (M in play, or the Sound row)
static var _loaded := false


## Reads the settings file once per session and puts the volume into effect.
static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	if Spellbook.use_saves:   # tests turn saves off, for settings too
		var cfg := ConfigFile.new()
		if cfg.load(PATH) == OK:
			volume = clampf(float(cfg.get_value("settings", "volume", VOLUME_DEFAULT)), 0.0, 1.0)
			look = clampf(float(cfg.get_value("settings", "look", LOOK_DEFAULT)), LOOK_MIN, LOOK_MAX)
			shake = clampf(float(cfg.get_value("settings", "shake", SHAKE_DEFAULT)), 0.0, 1.0)
			flashes = clampf(float(cfg.get_value("settings", "flashes", FLASHES_DEFAULT)), FLASHES_MIN, 1.0)
			hud = clampf(float(cfg.get_value("settings", "hud", HUD_DEFAULT)), HUD_MIN, HUD_MAX)
			hero = "knight" if cfg.get_value("settings", "hero", "mage") == "knight" else "mage"
			var place = cfg.get_value("settings", "arena", "forest")
			arena = place if place is String and Biomes.ALL.has(place) else "forest"
			var kept = cfg.get_value("settings", "seen", [])
			seen = kept.filter(func(x): return x is String) if kept is Array else []
		if cfg.has_section_key("settings", "sound"):
			sound = bool(cfg.get_value("settings", "sound", true))
		else:
			sound = not _old_mute()
			save()   # from now on the choice lives here
	apply_volume()
	Biomes.current = arena   # the level is built as the chosen place


## Sound off used to be the spellbook's note "muted". True if an old save says so.
static func _old_mute() -> bool:
	if not FileAccess.file_exists(Spellbook.SAVE_PATH):
		return false
	var file := FileAccess.open(Spellbook.SAVE_PATH, FileAccess.READ)
	var saved = file.get_var() if file != null else null
	if not saved is Dictionary or not saved.get("notes") is Dictionary:
		return false
	return saved["notes"].get("muted") == true


static func save() -> void:
	if not Spellbook.use_saves:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "look", look)
	cfg.set_value("settings", "shake", shake)
	cfg.set_value("settings", "flashes", flashes)
	cfg.set_value("settings", "hud", hud)
	cfg.set_value("settings", "hero", hero)
	cfg.set_value("settings", "arena", arena)
	cfg.set_value("settings", "seen", seen)
	cfg.set_value("settings", "sound", sound)
	cfg.save(PATH)


## True the first time `what` is asked about; after that (and in later sessions) false.
static func first_time(what: String) -> bool:
	load_once()
	if what in seen:
		return false
	seen.append(what)
	save()
	return true


## Puts the volume and sound on/off into effect.
static func apply_volume() -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, not sound)


## Sound on or off, saved. Returns the new state.
static func toggle_sound() -> bool:
	sound = not sound
	apply_volume()
	save()
	return sound


## Sets a value (clamped to its range), saves and puts it into effect.
static func set_value(id: String, value: float) -> void:
	match id:
		"volume":
			volume = clampf(snappedf(value, 0.01), 0.0, 1.0)
			apply_volume()
		"look":
			look = clampf(snappedf(value, 0.05), LOOK_MIN, LOOK_MAX)
		"shake":
			shake = clampf(snappedf(value, 0.05), 0.0, 1.0)
		"flashes":
			flashes = clampf(snappedf(value, 0.05), FLASHES_MIN, 1.0)
		"hud":
			hud = clampf(snappedf(value, 0.05), HUD_MIN, HUD_MAX)
	save()


## Left (-1) or Right (+1) on a row. Returns true if anything changed.
static func step(tree: SceneTree, id: String, direction: int) -> bool:
	match id:
		"volume":
			var before := volume
			set_value(id, volume + direction * VOLUME_STEP)
			return volume != before
		"look":
			var before := look
			set_value(id, look + direction * LOOK_STEP)
			return look != before
		"shake":
			var before := shake
			set_value(id, shake + direction * SHAKE_STEP)
			return shake != before
		"flashes":
			var before := flashes
			set_value(id, flashes + direction * FLASHES_STEP)
			return flashes != before
		"hud":
			var before := hud
			set_value(id, hud + direction * HUD_STEP)
			return hud != before
		"sound":
			toggle_sound()
			return true
		"fullscreen":
			toggle_fullscreen(tree)
			return true
	return false


## Whether a row is shown dimmed because it does nothing just now (volume, while the sound is off).
static func dimmed(id: String) -> bool:
	return id == "volume" and not sound


## Whether a switch row is on.
static func is_on(tree: SceneTree, id: String) -> bool:
	return sound if id == "sound" else is_fullscreen(tree)


static func is_fullscreen(tree: SceneTree) -> bool:
	return tree.root.mode == Window.MODE_FULLSCREEN or tree.root.mode == Window.MODE_EXCLUSIVE_FULLSCREEN


static func toggle_fullscreen(tree: SceneTree) -> void:
	tree.root.mode = Window.MODE_WINDOWED if is_fullscreen(tree) else Window.MODE_FULLSCREEN


## How far along its bar a row's value is, 0 to 1.
static func fraction(id: String) -> float:
	match id:
		"volume":
			return volume
		"look":
			return inverse_lerp(LOOK_MIN, LOOK_MAX, look)
		"shake":
			return shake
		"flashes":
			return flashes
		"hud":
			return inverse_lerp(HUD_MIN, HUD_MAX, hud)
	return 0.0


## The value a click at `x` on a row's bar asks for.
static func value_at(id: String, x: float) -> float:
	var bar := bar_rect(ROWS.find(id))
	var t := clampf((x - bar.position.x) / bar.size.x, 0.0, 1.0)
	return lerpf(LOOK_MIN, LOOK_MAX, t) if id == "look" else lerpf(HUD_MIN, HUD_MAX, t) if id == "hud" else t


static func value_text(tree: SceneTree, id: String) -> String:
	match id:
		"volume":
			return "%d%%" % roundi(volume * 100.0)
		"look":
			return "%.2fx" % look
		"shake":
			return "Off" if shake <= 0.0 else "%d%%" % roundi(shake * 100.0)
		"flashes":
			return "%d%%" % roundi(flashes * 100.0)
		"hud":
			return "%d%%" % roundi(hud * 100.0)
		"sound", "fullscreen":
			return "On" if is_on(tree, id) else "Off"
	return ""


# --- Layout --------------------------------------------------------------------------

## The whole row, for hovering and clicking.
static func row_rect(i: int) -> Rect2:
	if ROWS[i] == "back":
		return Rect2(PANEL.position + Vector2(LABEL_X, PANEL.size.y - 66.0), Vector2(150.0, 44.0))
	return Rect2(PANEL.position.x + 12.0, PANEL.position.y + ROW_TOP + i * ROW_HEIGHT, PANEL.size.x - 24.0, ROW_HEIGHT - 6.0)


## The bar (volume, look) or the switch (sound, full screen) on a row.
static func bar_rect(i: int) -> Rect2:
	var row := row_rect(i)
	var y := row.position.y + row.size.y / 2.0
	if ROWS[i] in SWITCHES:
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
	for i in ROWS.size():
		var id: String = ROWS[i]
		var row := row_rect(i)
		var lit := i == selected or row.has_point(mouse)
		var text_y := row.position.y + row.size.y / 2.0 + LABEL_SIZE * 0.36
		parts.append([id + " row", row])
		if id == "back":
			Look.button(c, row, lit)
			var w := font.get_string_size(LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
			c.draw_string(font, Vector2(row.get_center().x - w / 2.0, text_y), LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, GOLD if lit else INK)
			parts.append([id + " label", Title.text_box(Vector2(row.get_center().x - w / 2.0, text_y), LABELS[id], LABEL_SIZE)])
			continue
		if lit:
			c.draw_rect(row, Color(1, 1, 1, 0.05))
			c.draw_rect(Rect2(row.position, Vector2(3.0, row.size.y)), GOLD)
		c.draw_string(font, Vector2(PANEL.position.x + LABEL_X, text_y), LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, GOLD if lit else INK)
		parts.append([id + " label", Title.text_box(Vector2(PANEL.position.x + LABEL_X, text_y), LABELS[id], LABEL_SIZE)])
		var quiet := dimmed(id)
		if KEYS.has(id):
			var after := font.get_string_size(LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
			c.draw_string(font, Vector2(PANEL.position.x + LABEL_X + after + 12.0, text_y), KEYS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE - 3, MUTED)
			parts.append([id + " key", Title.text_box(Vector2(PANEL.position.x + LABEL_X + after + 12.0, text_y), KEYS[id], LABEL_SIZE - 3)])
		var bar := bar_rect(i)
		var value := value_text(tree, id)
		parts.append([id + " control", bar])
		if id in SWITCHES:
			var on := is_on(tree, id)
			c.draw_rect(bar, GOLD if on else TRACK)
			var knob := Vector2(bar.end.x - 14.0 if on else bar.position.x + 14.0, bar.get_center().y)
			c.draw_circle(knob, 10.0, INK if on else MUTED)
		else:
			var t := fraction(id)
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


## A brightness (a flash's strength, a light's energy) as the Bright flashes setting has it.
static func flash(amount: float) -> float:
	return amount * flashes
