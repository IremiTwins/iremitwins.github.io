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

const BEST_AS := "Best as the %s: wave %d."   ## the end screen's record line: the hero, their furthest wave (run 213)
const PAUSED_ON := "Paused on wave %d."          ## the pause screen's headline in a wave run (run 216)
const FELLED_BY := "Felled by %s on wave %d."   ## the end screen's headline when the last hit came from a skeleton (run 248)
const FELLED_NAMES := {"minion": "skeleton", "training": "skeleton"}   ## kinds named otherwise in it
const BEST_EVER := "Best ever: wave %d."         ## ...before any hero has a record of their own
const INK := Look.INK
const MUTED := Look.MUTED
const GOLD := Look.GOLD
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


## The best line names the hero you played (run 213, as the title's Waves card does): their
## furthest wave, and "a new best" is theirs. With no hero records yet, the best of all.
func show_fallen(wave: int, best: int, lines: Array = [], by := "") -> void:
	var mine := Records.best_for(Settings.hero)
	var ever := maxi(mine if mine > 0 else maxi(Records.best(), best), wave)   # no hero record yet: the session's best counts too
	var headline := (FELLED_BY % [felled_name(by), wave] if felled_name(by) != "" else "You fell on wave %d." % wave) + ("  A new best!" if wave >= ever and wave > 1 else "")
	var record := (BEST_AS % [Title.HERO_NAMES.get(Settings.hero, "Mage"), ever]) if mine > 0 else BEST_EVER % ever
	_show("fallen", [{"id": "again", "title": "Again", "text": "Start a new run from wave 1. (Enter)"}, {"id": "menu", "title": "Menu", "text": "Back to choosing waves or sandbox."}],
		headline, "Furthest this session: wave %d.   %s     1 or 2, Enter, or click." % [best, record])
	_lines = lines


## How the end screen names the kind of skeleton that felled you (run 248): "an ember", "the
## Bone King"; "" when it is not known (the headline then just says you fell).
static func felled_name(kind: String) -> String:
	if kind == "" or not SkeletonKinds.KINDS.has(kind):
		return ""
	if SkeletonKinds.KINDS[kind].has("boss_name"):   # "The Bone King" -> "the Bone King"
		var title: String = SkeletonKinds.KINDS[kind]["boss_name"]
		return title.left(1).to_lower() + title.substr(1)
	var word: String = FELLED_NAMES.get(kind, kind)
	return ("an " if word[0] in "aeiou" else "a ") + word


## Stops the fight and offers to go on, change settings, or go back to the menu.
## In a wave run it also says the run so far (run 216): the wave in the headline, and the same
## lines as the end screen under it (skeletons felled, seals cast, blends, the biggest hit).
func pause() -> void:
	var waves := get_tree().get_first_node_in_group("waves") if is_inside_tree() else null
	var running: bool = waves != null and Game.mode == "waves" and waves.state in ["break", "fighting", "choosing"] and waves.wave >= 1   # not before the first wave
	_show("paused", _pause_choices(), PAUSED_ON % waves.wave if running else "Paused", "Esc or 1 to go on.     1, 2 or 3, or click.")
	if running:
		_lines = waves.tally_lines()


## A label as it reads inside a sentence: "Mouse look speed" to "mouse look speed", but a
## word in capitals stays ("HUD size", run 250).
static func _in_line(label: String) -> String:
	var first := label.get_slice(" ", 0)
	return label if first.length() > 1 and first == first.to_upper() else label.substr(0, 1).to_lower() + label.substr(1)


## The pause screen's cards, the Settings card naming what is in the settings, so it stays true.
func _pause_choices() -> Array:
	var choices: Array = PAUSE_CHOICES.duplicate(true)
	var names: Array = Settings.ROWS.filter(func(id): return not id in Settings.BUTTONS).map(func(id): return _in_line(Settings.LABELS[id]))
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
		Title.start_flare()   # a new best since the title last showed: the Waves card flares (run 221)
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
	if screen == "menu" and Title.flare() >= 0.0:
		queue_redraw()   # the Waves card's flare is moving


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
	elif screen == "menu" and (_clicked(event, SettingsPanel.button_rect()) or _pressed(event, KEY_S)):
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
			if id in Settings.BARS and SettingsPanel.bar_hit(i).has_point(event.position):
				_row = i
				_dragging = id
				Settings.set_value(id, Settings.value_at(id, event.position.x))
			elif SettingsPanel.row_rect(i).has_point(event.position):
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
		"reset":
			if not Settings.at_defaults():
				Settings.reset()
				Sound.ui(self, "ui_click", -6.0)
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
		SettingsPanel.draw_panel(self, get_tree(), _mouse, _row, parts)
		return
	OverlayCards.draw(self)   # the cards, the end of a run, the pause screen (ui/overlay_cards.gd)
