extends Control
## The screens that stop the game and ask for a choice:
##   the menu      waves or sandbox, when the forest opens
##   the cards     one of three, after each wave
##   the end       when the mage falls in a wave run
## While one is up the world is paused. Pick with the mouse or the number keys.

const INK := Color(0.93, 0.94, 0.97)
const MUTED := Color(0.75, 0.78, 0.84)
const GOLD := Color(1.0, 0.85, 0.45)
const MENU := [
	{"id": "waves", "title": "Waves", "text": "Skeletons attack in waves. You have health, two seals and few words. Each wave you clear lets you pick a scroll or a boon. See how far you get."},
	{"id": "sandbox", "title": "Sandbox", "text": "Nothing fights back and everything is unlocked. Skeletons stand around to be experimented on. Mana is yours to set. The lessons are here."},
]

var screen := ""            ## "" | "menu" | "cards" | "fallen"
var _choices: Array = []    ## the cards on show
var _headline := ""
var _detail := ""
var _mouse := Vector2(-1, -1)
var _font: Font


func _ready() -> void:
	add_to_group("overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = ThemeDB.fallback_font
	hide()
	if Game.mode == "":
		_show.call_deferred("menu", MENU, "How do you want to play?", "1 or 2, or click.   F1 brings this menu back at any time.")


func offer_cards(cards: Array) -> void:
	_show("cards", cards, "Wave cleared. Choose one.", "1, 2 or 3, or click.")


func show_fallen(wave: int, best: int) -> void:
	_show("fallen", [{"id": "again", "title": "Again", "text": "Start a new run from wave 1."}, {"id": "menu", "title": "Menu", "text": "Back to choosing waves or sandbox."}],
		"You fell on wave %d." % wave, "Furthest this session: wave %d.     1 or 2, or click." % best)


func _show(which: String, choices: Array, headline: String, detail: String) -> void:
	screen = which
	_choices = choices
	_headline = headline
	_detail = detail
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	queue_redraw()


func _process(_delta: float) -> void:
	# In a browser, grabbing the mouse is granted late (on the first click or key), so a grab asked
	# for before this screen came up can land after it. Keep the pointer free while a screen is up.
	if screen != "" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _box(i: int) -> Rect2:
	var width := 300.0
	var gap := 26.0
	var total := _choices.size() * width + (_choices.size() - 1) * gap
	return Rect2(size.x / 2.0 - total / 2.0 + i * (width + gap), size.y / 2.0 - 110.0, width, 230.0)


func _input(event: InputEvent) -> void:
	if screen == "":
		return
	get_viewport().set_input_as_handled()   # nothing behind the screen should react (done first: picking can reload the level)
	if event is InputEventMouseMotion:
		_mouse = event.position
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _choices.size():
			if _box(i).has_point(event.position):
				pick(i)
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < _choices.size():
			pick(number)


## Takes choice number `i` of whatever is on show.
func pick(i: int) -> void:
	var id: String = _choices[i]["id"]
	var was := screen
	screen = ""
	hide()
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


func _draw() -> void:
	if screen == "":
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.07, 0.8))
	_centred(size.y / 2.0 - 160.0, _headline, 30, INK)
	for i in _choices.size():
		var card: Dictionary = _choices[i]
		var box := _box(i)
		var hover := box.has_point(_mouse)
		var edge := GOLD if card.get("scroll", false) else Color(0.55, 0.75, 1.0)
		draw_rect(box, Color(0.1, 0.12, 0.18, 0.97) if not hover else Color(0.16, 0.19, 0.27, 0.97))
		draw_rect(box, edge, false, 3.0 if hover else 1.5)
		draw_string(_font, box.position + Vector2(18, 36), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, MUTED)
		draw_string(_font, box.position + Vector2(18, 78), card["title"], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 36.0, 24, edge)
		if card.get("scroll", false):
			draw_string(_font, box.position + Vector2(18, 100), "a new word for your seals", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)
		draw_multiline_string(_font, box.position + Vector2(18, 128), card["text"], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 36.0, 15, 6, INK)
	_centred(size.y / 2.0 + 160.0, _detail, 15, MUTED)


func _centred(y: float, text: String, font_size: int, color: Color) -> void:
	draw_string(_font, Vector2(size.x / 2.0 - _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
