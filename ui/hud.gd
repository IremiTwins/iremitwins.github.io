extends Control
## The heads-up display: crosshair, mana bar, the spell slots (shown as their
## drawn seals), creatures' health bars, the current lesson and the latest message. It only reads the player's state; it
## changes nothing. The one thing it owns is the key sheet: hidden until K is pressed, with a small hint in its place.

const INK := Color(0.93, 0.94, 0.97)
const MUTED := Color(0.75, 0.78, 0.84)
const MANA := Color(0.42, 0.65, 0.95)
const ICON := 64.0              ## a seal slot's box, bottom left
const SLOT_GAP := 8.0
const SLOT_SWITCH_TIME := 0.35  ## seconds the newly chosen slot flares after 1 to 5 or the wheel
const SEALED_TIME := 0.9        ## seconds a slot glows gold, with two rings spreading, after a seal is written into it
const EMPTY_CAPTION := "Empty: Q draws a seal here"   ## under the slots while the chosen slot holds nothing
const EMPTY_RING := 0.3   ## how solid the dashed circle in an empty slot is (a seal waiting to be drawn)
const SHORT := Color(0.98, 0.52, 0.45)   ## a slot's cost while there is not enough mana for it
const SHEET_KEY := KEY_K   ## shows and hides the key sheet
const SHEET_HINT := "keys"   ## the word beside the K key cap, top left, while the sheet is shut
const HINT_AT := Vector2(12.0, 10.0)   ## top left corner of the hint's backing
const HINT_SIZE := 15
## Text over the world: every HUD string gets a dark outline this thick, and this solid.
const OUTLINE_SIZE := 5
const OUTLINE_ALPHA := 0.75
## Dark rounded backings behind text that sits over bright sky and ground (the K hint and
## the mage's spoken lines, like subtitles). How dark they are, and how much room round the text.
const BACKING := Color(0.03, 0.04, 0.07, 0.6)
const BACKING_PAD := Vector2(14.0, 7.0)
const LABEL_PAD := Vector2(7.0, 3.0)   ## the smaller backing behind a bar's label and the wave counter
const BANNER_SIZE := 24                ## the wave counter, top right
const INTRO_SIZE := 20                 ## the first wave run's three lines
const INTRO_GAP := 40.0
const MESSAGE_SIZE := 18
const MESSAGE_AT := 0.75   ## how far down the screen a spoken line sits (below the casting ring's key lines, above the slots)
## The HUD's labels (mana, health) are this size; slot numbers, surge, the lesson panel's
## last line are one smaller. The site's frame shows
## the HUD at 0.75, so 14 comes out near 10.5 px there.
const LABEL_SIZE := 14
const FRAGMENT_SWITCH := "walk in to take it, or 1 to 5 for another slot"   ## under a near fragment's line
const MESSAGE_COLOR := Color(1.0, 0.9, 0.6)
const HEALTH := Color(0.85, 0.25, 0.25)           ## the mage's health bar
const HEALTH_LOST := Color(1.0, 0.85, 0.75, 0.8)  ## what a hit just took, draining away after it
const HEALTH_DRAIN := 3.0   ## points a second the pale stretch drains at, once it starts
const HEALTH_HOLD := 0.35   ## seconds it holds before it drains
const BOSS_NAME := "The Bone King"
const BOSS_NAME_SIZE := 17
## The key sheet, one row per line: the keys, what they do, and the input actions the row covers
## (a test checks every action the game sets up is on the sheet, so it stays true).
const SHEET := [
	["WASD or arrows", "move", ["move_forward", "move_back", "move_left", "move_right"]],
	["Shift", "run (tap: dodge)", ["run"]],
	["Space", "jump", ["jump"]],
	["Mouse", "look (click the game first; Esc pauses)", []],
	["Left click or F", "cast the chosen seal at the crosshair", ["cast"]],
	["1 to 5, mouse wheel", "choose a seal", ["slot_1", "slot_2", "slot_3", "slot_4", "slot_5"]],
	["Q", "open the board and change the seal", ["inscribe"]],
	["Right click or H", "with a full surge: cast it free", ["surge_cast"]],
	["", "", []],
	["While casting, on a gem:", "", []],
	["click again", "perfect: mana back, faster, bigger", []],
	["Z X C V B N", "add fire, frost, water, wind, lightning, earth", ["beat_fire", "beat_frost", "beat_water", "beat_wind", "beat_lightning", "beat_earth"]],
	["E   R   G", "more bolts, bigger, on yourself", ["beat_more", "beat_bigger", "beat_self"]],
	["", "", []],
	["-  =  0", "less / more mana, unlimited (sandbox)", ["mana_down", "mana_up", "mana_unlimited"]],
	["T", "lessons on / off", ["lessons"]],
	["F2", "forest / training yard", ["switch_level"]],
	["F1", "back to the menu (there: S settings, G grimoire)", ["menu"]],
	["M", "sound on / off", ["mute"]],
	["F11", "full screen", ["fullscreen"]],
	["K", "hide this sheet", []],
]
const SHEET_KEYS_WIDTH := 170.0   ## width of the keys column on the sheet
const SHEET_ROW := 19.0           ## line height on the sheet

var showing_keys := false   ## the key sheet is open
var _player: Node
var _ring := HudRing.new()   ## the casting ring round the crosshair (ui/hud_ring.gd)
var _shown_slot := -1                     ## the slot chosen last frame
var _switch_age := SLOT_SWITCH_TIME       ## seconds since the chosen slot changed
var _sealed_age := SEALED_TIME            ## seconds since a seal was written into _sealed_slot
var _sealed_slot := 0
var _health_shown := 0.0   ## the health the bar's pale stretch reaches to (drains down to the real health)
var _health_hold := 0.0    ## seconds before it starts draining
var clipped: Array = []      ## text the last frame drew that did not fit its box (tests/test_hud.gd keeps it empty)
var parts: Array = []        ## what the last frame drew, [name, Rect2], so tests/test_screens.gd can check nothing overlaps
var _lesson := HudLesson.new()   ## the lesson panel (ui/hud_lesson.gd)
var _font: Font
var _backing := StyleBoxFlat.new()


func _ready() -> void:
	Settings.load_once()   # every level has a HUD, so the saved volume is in effect from the start
	_font = ThemeDB.fallback_font
	_backing.bg_color = BACKING
	_backing.set_corner_radius_all(8)
	_backing.anti_aliasing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == SHEET_KEY:
		showing_keys = not showing_keys


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if _player != null:
		_ring.update(_player.cast_view(), delta)
		_switch_age += delta
		_sealed_age += delta
		_drain_health(delta)
		_lesson.update(get_tree().get_first_node_in_group("tutorial") as Tutorial, delta)
		if _player.spellbook.active != _shown_slot:
			_switch_age = 0.0 if _shown_slot >= 0 else SLOT_SWITCH_TIME
			_shown_slot = _player.spellbook.active
	queue_redraw()


func _draw() -> void:
	clipped.clear()
	parts.clear()
	if _player == null:
		return
	var book: Spellbook = _player.spellbook

	_draw_health_bars()
	_lesson.draw(self, get_tree().get_first_node_in_group("tutorial") as Tutorial)
	_ring.draw(self, _player.cast_view())
	_draw_surge(book)
	_draw_run()

	# Crosshair: where the mage is looking.
	var center := size / 2.0
	draw_arc(center, 5.0, 0.0, TAU, 24, Color(1, 1, 1, 0.85), 1.5, true)
	draw_circle(center, 1.2, Color(1, 1, 1, 0.9))

	# Mana bar, bottom left.
	var bar := Rect2(20.0, size.y - 42.0, 240.0, 14.0)
	draw_rect(bar, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * book.mana / book.mana_max, bar.size.y)), MANA)
	draw_rect(bar, Color(1, 1, 1, 0.5), false, 1.0)
	_part("mana bar", bar)
	var mana_text := "Mana: unlimited" if book.unlimited else "Mana %d / %d" % [int(book.mana), int(book.mana_max)]
	backed_text(Vector2(bar.end.x + 10.0, bar.end.y - 3.0), mana_text, LABEL_SIZE, INK)   # 3 px up: its backing clears the surge label's

	var y := slots_top()
	_draw_slots(book)
	var chosen := book.chosen()
	var caption: String = EMPTY_CAPTION if chosen["marks"].is_empty() else chosen["name"]
	if chosen["tree"] != null:
		caption += "  (%d mana)" % chosen["cost"]
		if not book.unlimited:
			# A tick on the mana bar at the chosen seal's cost.
			var tick_x: float = bar.position.x + bar.size.x * minf(chosen["cost"] / book.mana_max, 1.0)
			draw_line(Vector2(tick_x, bar.position.y - 3.0), Vector2(tick_x, bar.end.y + 3.0), Color(1, 1, 1, 0.9), 2.0)
	_text(Vector2(20.0, y + ICON + 16.0), caption, 15, INK)
	_part("slot caption", text_rect(Vector2(20.0, y + ICON + 16.0), caption, 15))
	_draw_fragment_hint(book, slot_box(book.active), Vector2(slot_box(book.slots.size() - 1).end.x + 16.0, y + ICON / 2.0))

	# The latest message, fading out.
	if _player.message_time > 0.0:
		var alpha: float = clampf(_player.message_time, 0.0, 1.0)
		var line := message_rect(_player.message)
		_box(line, alpha)
		_part("spoken line", line)
		_text(line.position + Vector2(BACKING_PAD.x, BACKING_PAD.y + MESSAGE_SIZE * 0.95), _player.message, MESSAGE_SIZE, Color(MESSAGE_COLOR, alpha))

	_draw_keys()


## Top left: a small hint, or the key sheet over everything else while it is open.
func _draw_keys() -> void:
	if not showing_keys:
		var hint := hint_rect()
		_box(hint)
		_part("keys hint", hint)
		var cap := key_cap_rect()
		draw_rect(cap, Color(1, 1, 1, 0.12))
		draw_rect(cap, Color(INK, 0.85), false, 1.5)
		var k_width := _font.get_string_size("K", HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE - 1).x
		draw_string(_font, Vector2(cap.get_center().x - k_width / 2.0, cap.end.y - 5.0), "K", HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE - 1, INK)
		_text(Vector2(cap.end.x + 8.0, cap.end.y - 5.0), SHEET_HINT, HINT_SIZE, INK)
		return
	var box := sheet_rect()
	draw_rect(box, Color(0.04, 0.05, 0.09, 0.86))
	draw_rect(box, Color(0.87, 0.64, 0.23, 0.7), false, 1.5)
	_part("key sheet", box)
	var at := box.position + Vector2(14.0, 26.0)
	_text(at, "Keys", 17, Color(1.0, 0.85, 0.45))
	at.y += 8.0
	for row in SHEET:
		at.y += SHEET_ROW if row[0] != "" else SHEET_ROW * 0.45
		var heading: bool = row[1] == "" and row[0] != ""
		_text(at, row[0], 13, Color(0.6, 0.9, 0.6) if heading else Color(1.0, 0.85, 0.45))
		_text(at + Vector2(SHEET_KEYS_WIDTH, 0.0), row[1], 13, INK)


## Where the key sheet sits on the screen (tests check it fits at the smallest size).
func sheet_rect() -> Rect2:
	var height := 44.0
	var widest := 0.0
	for row in SHEET:
		height += SHEET_ROW if row[0] != "" else SHEET_ROW * 0.45
		widest = maxf(widest, _font.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	return Rect2(12.0, 10.0, SHEET_KEYS_WIDTH + widest + 32.0, height)


## A bar over every hurt creature. Drawn here, flat on the screen, so it
## empties from right to left whichever way the camera faces.
func _draw_health_bars() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for creature in get_tree().get_nodes_in_group("creature"):
		if not creature.has_method("health_fraction"):
			continue
		var fraction: float = creature.health_fraction()
		var over: Vector3 = creature.bar_position()
		if fraction >= 1.0 or camera.is_position_behind(over):
			continue
		# Smaller when further away, within limits.
		var width := clampf(520.0 / camera.global_position.distance_to(over), 26.0, 90.0)
		var bar := Rect2(camera.unproject_position(over) - Vector2(width / 2.0, 4.0), Vector2(width, 7.0))
		draw_rect(bar.grow(1.5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(bar.position, Vector2(width * fraction, bar.size.y)), creature.bar_color() if creature.has_method("bar_color") else Color(0.88, 0.22, 0.2))


## The surge bar, under the mana bar, and the big words a good beat earns.
func _draw_surge(book: Spellbook) -> void:
	var bar := Rect2(20.0, size.y - 17.0, 240.0, 8.0)
	var full: bool = book.surge >= 1.0
	var glow := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 130.0) if full else 1.0
	draw_rect(bar, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * book.surge, bar.size.y)), Color(1.0, 0.78, 0.25, glow))
	draw_rect(bar, Color(1, 1, 1, 0.4), false, 1.0)
	_part("surge bar", bar)
	backed_text(Vector2(bar.end.x + 10.0, bar.end.y + 1.0), "Surge full: right click casts the chosen seal free" if full else "Surge %d%%" % int(book.surge * 100.0), LABEL_SIZE - 1, Color(1.0, 0.85, 0.4) if full else MUTED)
	var pop: Dictionary = _player.beat_pop
	if pop["time"] > 0.0:
		# It jumps up a little and fades.
		var age: float = 1.0 - pop["time"]
		var font_size := int(34.0 + 10.0 * maxf(0.25 - age, 0.0) * 4.0)
		var width := _font.get_string_size(pop["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var pop_at := Vector2(size.x / 2.0 - width / 2.0, size.y * 0.5 - 96.0 - age * 26.0)
		_text(pop_at, pop["text"], font_size, Color(pop["color"], clampf(pop["time"] * 2.5, 0.0, 1.0)))
		_part("beat words", text_rect(pop_at, pop["text"], font_size))


## A seal was just written into `slot` (the board was sealed): it glows gold for a moment.
func seal_flare(slot: int) -> void:
	_sealed_slot = slot
	_sealed_age = 0.0


## The pale stretch on the health bar: it jumps up with a heal, holds a moment after a hit,
## then drains down to the real health.
func _drain_health(delta: float) -> void:
	var real := float(_player.health)
	if real >= _health_shown:
		_health_shown = real
		_health_hold = HEALTH_HOLD
	elif _health_hold > 0.0:
		_health_hold -= delta
	else:
		_health_shown = maxf(_health_shown - HEALTH_DRAIN * delta, real)


## The top of the row of seal slots (above the mana bar), and slot `i`'s box.
func slots_top() -> float:
	return size.y - 58.0 - ICON - 18.0


func slot_box(i: int) -> Rect2:
	return Rect2(20.0 + i * (ICON + SLOT_GAP), slots_top(), ICON, ICON)


## The seal slots: each seal as it was drawn, its number, its cost (red while there is not
## enough mana, and the seal dimmed), and a flare round the chosen one just after a change.
func _draw_slots(book: Spellbook) -> void:
	for i in book.slots.size():
		var slot: Dictionary = book.slots[i]
		var active: bool = i == book.active
		var box := slot_box(i)
		var short: bool = slot["tree"] != null and not book.unlimited and slot["cost"] > book.mana
		draw_rect(box, Color(0.05, 0.06, 0.1, 0.75 if active else 0.45))
		if slot["marks"].is_empty():   # nothing drawn yet: a faint dashed circle where a seal will go
			SealArt.dashed_circle(self, box.get_center() + Vector2(0, 3.0), ICON * 0.3, Color(MUTED, EMPTY_RING * (1.6 if active else 1.0)), 1.5)
		else:
			SealArt.draw(self, slot["marks"], slot["reading"], box.position, ICON / InkReader.CANVAS, 0.3 if short else 0.55, book.slots)
		draw_rect(box, Color(1, 1, 1, 0.95 if active else 0.3), false, 2.0 if active else 1.0)
		_text(box.position + Vector2(5.0, 15.0), str(i + 1), LABEL_SIZE - 1, INK if active else MUTED)
		if slot["tree"] != null:
			var cost := str(slot["cost"])
			var width := _font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE - 1).x
			_text(box.end - Vector2(width + 5.0, 5.0), cost, LABEL_SIZE - 1, SHORT if short else INK if active else MUTED)
	if _switch_age < SLOT_SWITCH_TIME:
		var t := _switch_age / SLOT_SWITCH_TIME
		draw_rect(slot_box(book.active).grow(2.0 + 7.0 * t), Color(1.0, 0.95, 0.75, 1.0 - t), false, 2.5)
	if _sealed_age < SEALED_TIME and _sealed_slot < book.slots.size():   # a seal just written: its slot glows gold
		var t := _sealed_age / SEALED_TIME
		var box := slot_box(_sealed_slot)
		draw_rect(box, Color(Title.GOLD, 0.35 * (1.0 - t)))
		for ring in 2:
			var grow := (t * 1.4 - ring * 0.25)
			if grow > 0.0 and grow < 1.0:
				draw_rect(box.grow(3.0 + 14.0 * grow), Color(Title.GOLD, 0.9 * (1.0 - grow)), false, 3.0 - grow * 2.0)
	_part("seal slots", slot_box(0).merge(slot_box(book.slots.size() - 1)))


## With a seal fragment near (wave runs): the chosen slot glows in its colour, and a line
## beside the slots (left middle at `beside`) says what that slot would become, and that
## 1 to 5 picks another (FRAGMENT_SWITCH), so taking it is a choice.
func _draw_fragment_hint(book: Spellbook, chosen_box: Rect2, beside: Vector2) -> void:
	var piece := Fragment.nearest(get_tree(), _player.global_position)
	if piece == null:
		return
	var colour: Color = Seal.COLORS[piece.essence]
	var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 160.0)
	draw_rect(chosen_box.grow(4.0), Color(0, 0, 0, 0.55), false, 5.0)
	draw_rect(chosen_box.grow(4.0), Color(colour, pulse), false, 3.0)
	var line := piece.preview(book)
	var width := maxf(_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x, _font.get_string_size(FRAGMENT_SWITCH, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE - 1).x)
	_box(Rect2(beside + Vector2(0.0, -22.0), Vector2(width + LABEL_PAD.x * 2.0, 44.0)))
	_part("fragment note", Rect2(beside + Vector2(0.0, -22.0), Vector2(width + LABEL_PAD.x * 2.0, 44.0)))
	_text(beside + Vector2(LABEL_PAD.x, -4.0), line, LABEL_SIZE, colour.lightened(0.45))
	_text(beside + Vector2(LABEL_PAD.x, 15.0), FRAGMENT_SWITCH, LABEL_SIZE - 1, MUTED)


## In a wave run: the mage's health, the wave, and red at the edges when hit.
func _draw_run() -> void:
	if not _player.spellbook.in_run():
		return
	if _player.hurt_flash > 0.0:
		var strength: float = _player.hurt_flash / 0.45
		for edge in [Rect2(0, 0, size.x, 70), Rect2(0, size.y - 70, size.x, 70), Rect2(0, 0, 70, size.y), Rect2(size.x - 70, 0, 70, size.y)]:
			draw_rect(edge, Color(0.9, 0.1, 0.1, 0.4 * strength))
	var bar := Rect2(20.0, slots_top() - 30.0, 240.0, 14.0)
	var most := float(_player.max_health)
	draw_rect(bar, Color(0, 0, 0, 0.45))
	# What was just lost stays a moment as a pale stretch that drains away after the hit.
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(_health_shown / most, 0.0, 1.0), bar.size.y)), HEALTH_LOST)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _player.health / most, bar.size.y)), HEALTH)
	for point in range(1, _player.max_health):   # a notch for every point of health
		var x := bar.position.x + bar.size.x * point / most
		draw_line(Vector2(x, bar.position.y + 2.0), Vector2(x, bar.end.y - 2.0), Color(0, 0, 0, 0.5), 1.0)
	var hit: float = clampf(_player.hurt_flash / 0.45, 0.0, 1.0)
	draw_rect(bar.grow(hit * 2.0), Color(1, 1, 1, 0.5 + 0.5 * hit), false, 1.0 + hit * 2.0)   # it flashes when hit
	_part("health bar", bar)
	backed_text(Vector2(bar.end.x + 10.0, bar.end.y - 1.0), "Health %d / %d" % [_player.health, _player.max_health], LABEL_SIZE, INK)
	var waves := get_tree().get_first_node_in_group("waves")
	if waves != null:
		if waves.intro_left > 0.0:
			_draw_intro(waves.INTRO, clampf(waves.intro_left, 0.0, 1.0))
		var banner: String = waves.banner()
		backed_text(Vector2(size.x - _font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, BANNER_SIZE).x - 24.0, 40.0), banner, BANNER_SIZE, INK)
		# The Bone King's health, across the top.
		if is_instance_valid(waves.boss) and waves.boss.health_fraction() > 0.0:
			_draw_boss_bar(waves.boss.health_fraction())


## The Bone King's health across the top, on a panel like the title's: a dark backing with a
## gold edge, its name in gold, a notch every tenth.
func _draw_boss_bar(fraction: float) -> void:
	var long := Rect2(size.x / 2.0 - 230.0, 122.0, 460.0, 16.0)
	var name_at := Vector2(long.position.x, long.position.y - 8.0)
	var panel := long.merge(text_rect(name_at, BOSS_NAME, BOSS_NAME_SIZE)).grow_individual(12.0, 8.0, 12.0, 8.0)
	_box(panel)
	draw_rect(panel, Color(Title.GOLD, 0.55), false, 1.5)
	draw_rect(long, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(long.position, Vector2(long.size.x * fraction, long.size.y)), Color(0.95, 0.75, 0.25))
	for tenth in range(1, 10):
		var x := long.position.x + long.size.x * tenth / 10.0
		draw_line(Vector2(x, long.position.y + 3.0), Vector2(x, long.end.y - 3.0), Color(0, 0, 0, 0.45), 1.0)
	draw_rect(long, Color(Title.GOLD, 0.8), false, 1.0)
	_text(name_at, BOSS_NAME, BOSS_NAME_SIZE, Title.GOLD)
	_part("boss bar", panel)


## The first wave run's three lines, in the middle of the upper screen, fading at the end.
func _draw_intro(lines: Array, alpha: float) -> void:
	for n in lines.size():
		var at := Vector2(0.0, size.y * 0.22 + n * INTRO_GAP)
		var width := _font.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, INTRO_SIZE).x
		at.x = (size.x - width) / 2.0
		backed_text(at, lines[n], INTRO_SIZE, Color(INK, alpha))


## The K hint's backing, top left.
func hint_rect() -> Rect2:
	var word := _font.get_string_size(SHEET_HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE).x
	return Rect2(HINT_AT, Vector2(10.0 + 22.0 + 8.0 + word + 12.0, 34.0))


## The little key cap with K on it, inside the hint.
func key_cap_rect() -> Rect2:
	return Rect2(HINT_AT + Vector2(10.0, 6.0), Vector2(22.0, 22.0))


## The backing of a spoken line, centred, MESSAGE_AT of the way down.
func message_rect(message: String) -> Rect2:
	var width := _font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, MESSAGE_SIZE).x
	var box_size := Vector2(width, MESSAGE_SIZE * 1.25) + BACKING_PAD * 2.0
	return Rect2(Vector2((size.x - box_size.x) / 2.0, size.y * MESSAGE_AT - MESSAGE_SIZE - BACKING_PAD.y), box_size)


## Where the backing of a line of text drawn at `at` (its baseline, left) lies.
func label_rect(at: Vector2, text: String, font_size: int) -> Rect2:
	return text_rect(at, text, font_size).grow_individual(LABEL_PAD.x, LABEL_PAD.y, LABEL_PAD.x, LABEL_PAD.y)


## Where a line of text drawn at `at` (its baseline, left) lies, with no backing.
func text_rect(at: Vector2, text: String, font_size: int) -> Rect2:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return Rect2(at + Vector2(0.0, -font_size * 0.95), Vector2(width, font_size * 1.25))


## Notes a part of the HUD drawn this frame (tests/test_screens.gd checks no two overlap).
func _part(name: String, box: Rect2) -> void:
	parts.append([name, box])


## Text on a small dark backing, for words over the bright world (bar labels, the wave counter).
func backed_text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	_box(label_rect(at, text, font_size), color.a)
	_part(text, label_rect(at, text, font_size))
	_text(at, text, font_size, color)


## A soft dark rounded backing, fading with `alpha`.
func _box(box: Rect2, alpha := 1.0) -> void:
	_backing.bg_color = Color(BACKING, BACKING.a * alpha)
	draw_style_box(_backing, box)


## Text with a soft dark outline so it stays readable over the 3D world.
## Outlined text. With a width, text that would not fit is noted in `clipped`.
func _text(at: Vector2, text: String, font_size: int, color: Color, max_width := -1.0) -> void:
	if max_width > 0.0 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		clipped.append(text)
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, OUTLINE_SIZE, Color(0, 0, 0, OUTLINE_ALPHA * color.a))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
