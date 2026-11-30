extends Control
## The screens that stop the game and ask for a choice:
##   the menu      waves or sandbox, when the forest opens (laid out in ui/title.gd)
##   settings      volume, mouse look speed, full screen; from the menu (ui/settings.gd)
##   grimoire      the fifteen blends, found or not; from the menu (ui/grimoire.gd)
##   the cards     one of three, after each wave
##   the end       when the mage falls in a wave run
##   paused        resume, settings or the menu; when the mouse is let go in play (Esc, or
##                 a browser giving the pointer back), so the fight never runs on unseen
## While one is up the world is paused and the HUD is hidden (its spoken line would sit on
## the cards' hint). Pick with the mouse or the number keys.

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
const PAUSE_CHOICES := [
	{"id": "resume", "title": "Go on", "text": "Back to it. Click the game to look around again."},
	{"id": "settings", "title": "Settings", "text": ""},   # the text is the settings' own names (_pause_choices)
	{"id": "menu", "title": "Menu", "text": "Back to the title: waves or sandbox, the hero (C) and the place (A)."},
]

var screen := ""            ## "" | "menu" | "settings" | "grimoire" | "cards" | "fallen" | "paused"
var _choices: Array = []    ## the cards on show
var _headline := ""
var _detail := ""
var _lines: Array = []      ## lines under the headline (the end-of-run tally)
var _mouse := Vector2(-1, -1)
var _font: Font
var _row := 0               ## the settings row chosen with the keys
var _dragging := ""         ## the settings bar being dragged, if any
var _settings_from := "menu"   ## the screen settings goes back to
var grimoire_page := 0      ## the grimoire's page on show (ui/grimoire.gd: 0 blends, 1 reactions)
var _had_mouse := false     ## the game held the mouse last frame
var parts: Array = []       ## what the last frame drew on any screen (title, settings, cards, end, pause), [name, Rect2] (tests/test_screens.gd)
var clipped: Array = []     ## text on those screens too wide for its place


func _ready() -> void:
	add_to_group("overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font
	hide()
	if Game.mode == "":
		_show.call_deferred("menu", Title.CARDS, "", "")
		_warm_up.call_deferred()


## Once a visit, under the title: one of every effect, out of sight, so the browser builds
## their shaders now and not in the middle of a fight (world/warm_up.gd).
func _warm_up() -> void:
	var mage := get_tree().get_first_node_in_group("player") as Node3D
	if mage != null:
		WarmUp.start(mage.get_parent())


func offer_cards(cards: Array) -> void:
	_show("cards", cards, "Wave cleared. Choose one.", "1, 2 or 3, or click.")


func show_fallen(wave: int, best: int, lines: Array = []) -> void:
	var ever := maxi(Records.best(), best)
	var headline := "You fell on wave %d." % wave + ("  A new best!" if wave >= ever and wave > 1 else "")
	_show("fallen", [{"id": "again", "title": "Again", "text": "Start a new run from wave 1. (Enter)"}, {"id": "menu", "title": "Menu", "text": "Back to choosing waves or sandbox."}],
		headline, "Furthest this session: wave %d.   Best ever: wave %d.     1 or 2, Enter, or click." % [best, ever])
	_lines = lines


## Stops the fight and offers to go on, change settings, or go back to the menu.
func pause() -> void:
	_show("paused", _pause_choices(), "Paused", "Esc or 1 to go on.     1, 2 or 3, or click.")


## The pause screen's cards, the Settings card naming what is in the settings, so it stays true.
func _pause_choices() -> Array:
	var choices: Array = PAUSE_CHOICES.duplicate(true)
	var names: Array = Settings.ROWS.filter(func(id): return id != "back").map(func(id): return Settings.LABELS[id].to_lower())
	var line: String = ", ".join(names.slice(0, -1)) + " and " + names[-1] + "."
	choices[1]["text"] = line.substr(0, 1).to_upper() + line.substr(1)
	return choices


## Whether letting go of the mouse should pause: only when the game held it a moment ago,
## nothing else is up (a screen, the board), and the world is running.
static func should_pause(had_mouse: bool, has_mouse: bool, screen_up: bool, board_open: bool, paused: bool) -> bool:
	return had_mouse and not has_mouse and not screen_up and not board_open and not paused


func _show(which: String, choices: Array, headline: String, detail: String) -> void:
	screen = which
	_choices = choices
	_lines = []
	_headline = headline
	_detail = detail
	get_tree().paused = true
	get_tree().call_group("hud", "hide")   # as the board does; shown again on a pick
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if which == "menu":
		Title.stage(get_tree())
	show()
	queue_redraw()


func _process(_delta: float) -> void:
	var has_mouse := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var board := get_tree().get_first_node_in_group("inscription")
	if should_pause(_had_mouse, has_mouse, screen != "", board != null and board.visible, get_tree().paused):
		pause()
	_had_mouse = has_mouse
	# In a browser, grabbing the mouse is granted late (on the first click or key), so a grab asked
	# for before this screen came up can land after it. Keep the pointer free while a screen is up.
	if screen != "" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _box(i: int) -> Rect2:
	if screen == "menu":
		return Title.card(i)
	var width := 300.0
	var gap := 26.0
	var total := _choices.size() * width + (_choices.size() - 1) * gap
	return Rect2(size.x / 2.0 - total / 2.0 + i * (width + gap), size.y / 2.0 - 110.0, width, 230.0)


func _input(event: InputEvent) -> void:
	if screen == "":
		return
	get_viewport().set_input_as_handled()   # nothing behind the screen should react (done first: picking can reload the level)
	if screen == "settings":
		_settings_input(event)
		return
	if screen == "grimoire":
		if event is InputEventMouseMotion:
			_mouse = event.position
			queue_redraw()
		elif _pressed(event, KEY_ESCAPE) or _pressed(event, Grimoire.KEY) or _clicked(event, Grimoire.back_rect()):
			show_grimoire(false)
		elif _pressed(event, Grimoire.PAGE_KEY):
			grimoire_page = 1 - grimoire_page
			Sound.ui(self, "ui_click", -6.0)
			queue_redraw()
		else:
			for page in Grimoire.TABS.size():
				if _clicked(event, Grimoire.tab_rect(page)):
					grimoire_page = page
					Sound.ui(self, "ui_click", -6.0)
					queue_redraw()
		return
	if screen == "paused" and _pressed(event, KEY_ESCAPE):
		pick(0)
		return
	if screen == "fallen" and (_pressed(event, KEY_ENTER) or _pressed(event, KEY_KP_ENTER)):
		pick(0)   # again
		return
	if event is InputEventMouseMotion:
		_mouse = event.position
		queue_redraw()
	elif screen == "menu" and _pressed(event, Title.HERO_KEY):
		# C: the other hero. The forest is built again with them in it (player/knight.gd).
		Settings.hero = "knight" if Settings.hero == "mage" else "mage"
		Settings.save()
		get_tree().reload_current_scene()
	elif screen == "menu" and _pressed(event, Title.ARENA_KEY):
		# A: the other place (world/biomes.gd). The level is built again as it.
		Settings.arena = "frozen_ruins" if Settings.arena == "forest" else "forest"
		Biomes.current = Settings.arena
		Settings.save()
		get_tree().reload_current_scene()
	elif screen == "menu" and (_clicked(event, Settings.button_rect()) or _pressed(event, KEY_S)):
		open_settings()
	elif screen == "menu" and (_clicked(event, Grimoire.button_rect()) or _pressed(event, Grimoire.KEY)):
		show_grimoire(true)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _choices.size():
			if _box(i).has_point(event.position):
				pick(i)
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < _choices.size():
			pick(number)


func _clicked(event: InputEvent, box: Rect2) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and box.has_point(event.position)


func _pressed(event: InputEvent, key: Key) -> bool:
	return event is InputEventKey and event.pressed and event.physical_keycode == key


func open_settings() -> void:
	_settings_from = screen if screen != "settings" else _settings_from
	screen = "settings"
	_row = 0
	Sound.ui(self, "ui_open", -6.0)
	queue_redraw()


## Opens the grimoire from the menu, or goes back to the menu.
func show_grimoire(open: bool) -> void:
	screen = "grimoire" if open else "menu"
	Sound.ui(self, "ui_open" if open else "ui_click", -6.0)
	queue_redraw()


func close_settings() -> void:
	screen = _settings_from
	_dragging = ""
	Sound.ui(self, "ui_click", -6.0)
	queue_redraw()


func _settings_input(event: InputEvent) -> void:
	var rows := Settings.ROWS
	if event is InputEventMouseMotion:
		_mouse = event.position
		if _dragging != "":
			Settings.set_value(_dragging, Settings.value_at(_dragging, _mouse.x))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _dragging != "":
				Sound.ui(self, "ui_click", -6.0)   # so the new volume is heard
			_dragging = ""
			return
		for i in rows.size():
			var id: String = rows[i]
			if id in Settings.BARS and Settings.bar_hit(i).has_point(event.position):
				_row = i
				_dragging = id
				Settings.set_value(id, Settings.value_at(id, event.position.x))
			elif Settings.row_rect(i).has_point(event.position):
				_row = i
				_activate(id)
	elif event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_ESCAPE:
				close_settings()
			KEY_UP:
				_row = posmod(_row - 1, rows.size())
			KEY_DOWN:
				_row = posmod(_row + 1, rows.size())
			KEY_LEFT, KEY_RIGHT:
				if Settings.step(get_tree(), rows[_row], 1 if event.physical_keycode == KEY_RIGHT else -1):
					Sound.ui(self, "ui_click", -6.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate(rows[_row])
	queue_redraw()


## Enter, or a click on a row that has no bar.
func _activate(id: String) -> void:
	match id:
		"back":
			close_settings()
		"sound":
			Settings.toggle_sound()
			Sound.ui(self, "ui_click", -6.0)   # heard only when it comes back on
		"fullscreen":
			Settings.toggle_fullscreen(get_tree())
			Sound.ui(self, "ui_click", -6.0)


## Takes choice number `i` of whatever is on show.
func pick(i: int) -> void:
	var id: String = _choices[i]["id"]
	var was := screen
	if was == "paused" and id == "settings":   # stays paused; Back returns here
		open_settings()
		return
	screen = ""
	hide()
	get_tree().call_group("hud", "show")
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sound.ui(self, "ui_seal", -5.0)
	match was:
		"menu":
			Game.mode = id
			get_tree().reload_current_scene()   # the level sets itself up for the mode as it loads
		"cards":
			var waves := get_tree().get_first_node_in_group("waves")
			if waves != null:
				waves.chose(id)
		"fallen":
			Game.mode = "waves" if id == "again" else ""
			get_tree().reload_current_scene()
		"paused":
			if id == "menu":
				Game.mode = ""
				get_tree().change_scene_to_file("res://forest.tscn")


func _draw() -> void:
	parts.clear()
	clipped.clear()
	if screen == "":
		return
	if screen == "menu":
		Title.draw(self, size, _mouse, parts, clipped)
		return
	if screen == "grimoire":
		Title.draw_backdrop(self, size, parts)
		Grimoire.draw_panel(self, _mouse, parts, clipped, grimoire_page)
		return
	if screen == "settings":
		if _settings_from == "menu":
			Title.draw_backdrop(self, size, parts)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Look.DIM)
		Settings.draw_panel(self, get_tree(), _mouse, _row, parts)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Look.DIM)
	_centred(size.y / 2.0 - 160.0 - LINE_GAP * _lines.size(), _headline, Look.HEADING_SIZE, GOLD)
	for n in _lines.size():
		_centred(size.y / 2.0 - 150.0 - LINE_GAP * (_lines.size() - 1 - n), _lines[n], LINE_SIZE, MUTED)
	for i in _choices.size():
		var card: Dictionary = _choices[i]
		var hover := _box(i).has_point(_mouse)
		# Under the mouse a card rises a little, as on the title screen, and its edge and number light up.
		var box := _box(i)
		box.position.y -= Title.HOVER_LIFT if hover else 0.0
		var edge := GOLD if card.get("scroll", false) else BOON_EDGE
		Look.panel(self, box, hover, Color(edge, EDGE_RESTING))
		Look.key_disc(self, box.position + KEY_AT, str(i + 1), hover)
		parts.append(["card %d" % (i + 1), _box(i)])
		if screen == "cards":   # a picture of what it gives, in the top right corner
			var picture := box.position + Vector2(box.size.x - 40.0, PICTURE_Y)
			CardArt.draw(self, card["id"], picture, 1.0 if hover else 0.0)
			parts.append(["card %d picture" % (i + 1), CardArt.rect(picture)])
		var title_width := _font.get_string_size(card["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		if title_width > box.size.x - 36.0:
			clipped.append(card["title"])
		parts.append(["card %d title" % (i + 1), Rect2(box.position + Vector2(18, TITLE_Y - 24 * 0.95), Vector2(title_width, 24 * 1.25))])
		draw_string(_font, box.position + Vector2(18, TITLE_Y), card["title"], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 36.0, 24, edge)
		var kind := kind_of(card)
		if kind != "":
			draw_string(_font, box.position + Vector2(18, KIND_Y), kind, HORIZONTAL_ALIGNMENT_LEFT, -1, KIND_SIZE, MUTED)
		draw_multiline_string(_font, box.position + Vector2(18, 134), card["text"], HORIZONTAL_ALIGNMENT_LEFT, CARD_TEXT_WIDTH, CARD_TEXT_SIZE, CARD_TEXT_LINES, INK)
	_centred(size.y / 2.0 + 160.0, _detail, 15, MUTED)


## The line under a card's title: what kind of card it is ("" on the end-of-run screen).
func kind_of(card: Dictionary) -> String:
	if screen != "cards":
		return ""
	return KIND_SCROLL if card.get("scroll", false) else KIND_BOON


func _centred(y: float, text: String, font_size: int, color: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, Vector2(size.x / 2.0 - width / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if text != "":
		parts.append([text, Rect2(size.x / 2.0 - width / 2.0, y - font_size * 0.95, width, font_size * 1.25)])
