class_name HudKeys
extends RefCounted
## The HUD's key sheet, split out of ui/hud.gd (loop run 185): hidden until K is pressed,
## with a small "K keys" hint top left in its place; open, it lists every key over everything
## else. The HUD keeps whether it is open (`showing_keys`) and calls draw() last, passing
## itself for fonts and text.

const KEY := KEY_K     ## shows and hides the key sheet
const HINT := "keys"   ## the word beside the K key cap, top left, while the sheet is shut
const HINT_AT := Vector2(12.0, 10.0)   ## top left corner of the hint's backing
const HINT_SIZE := 15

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
	["Knight: left click", "swing the sword (three make a combo)", ["cast"]],
	["Knight: right click", "hold the shield up (surge: H)", ["block"]],
	["Knight: shield up + click", "shield bash: stuns what is in front", ["block"]],
	["Knight: E", "charge the sword with the chosen seal", ["charge"]],
	["Knight: tap Shift", "dash, shield first, bowling them over", []],
	["", "", []],
	["While casting, on a gem:", "", []],
	["click again", "perfect: mana back, faster, bigger", []],
	["Z X C V B N", "add fire, frost, water, wind, lightning, earth", ["beat_fire", "beat_frost", "beat_water", "beat_wind", "beat_lightning", "beat_earth"]],
	["E   R   G", "more bolts, bigger, on yourself", ["beat_more", "beat_bigger", "beat_self"]],
	["", "", []],
	["Gamepad sticks", "move (click left: run), look", []],   # run 271: player/pad_input.gd
	["Gamepad RT / LT", "cast / with a full surge, cast free", ["pad_cast", "pad_surge"]],
	["Gamepad A B X Y", "choose seal 1 to 4", []],
	["Gamepad Start", "pause; on the cards, d-pad and A choose", []],   # run 278
	["", "", []],
	["-  =  0", "less / more mana, unlimited (sandbox)", ["mana_down", "mana_up", "mana_unlimited"]],
	["T", "lessons on / off", ["lessons"]],
	["F2", "forest / training yard", ["switch_level"]],
	["F1", "back to the menu (there: S settings, G grimoire, C hero, A place)", ["menu"]],
	["M", "sound on / off", ["mute"]],
	["F11", "full screen", ["fullscreen"]],
	["K", "hide this sheet", []],
]
## Run 234: the sheet shows only the keys of the hero you play. These rows are the Mage's only;
## rows starting KNIGHT are the Knight's only; the rest are for both.
const MAGE_ONLY := ["Left click or F", "Right click or H", "While casting, on a gem:", "click again", "Z X C V B N", "E   R   G"]
const KNIGHT := "Knight: "


## The sheet's rows for the hero you play (Settings.hero), with no two blank lines in a row.
static func rows(hero: String = Settings.hero) -> Array:
	var shown: Array = []
	for row in SHEET:
		var knight_row: bool = row[0].begins_with(KNIGHT)
		if (hero == "knight" and row[0] in MAGE_ONLY) or (hero != "knight" and knight_row):
			continue
		if row[0] == "" and (shown.is_empty() or shown[-1][0] == ""):
			continue
		var keys: String = row[0].trim_prefix(KNIGHT)
		shown.append([keys.left(1).to_upper() + keys.substr(1), row[1], row[2]])
	return shown


const KEYS_WIDTH := 170.0   ## width of the keys column on the sheet
const ROW := 19.0           ## line height on the sheet
const HEADING := Color(0.6, 0.9, 0.6)   ## a heading line on the sheet ("While casting, on a gem:"), the lessons' green


## Top left: a small hint, or the key sheet over everything else while it is open.
static func draw(hud: Control, showing: bool) -> void:
	if not showing:
		var hint := hint_rect(hud._font)
		hud._box(hint)
		hud._part("keys hint", hint)
		var cap := key_cap_rect()
		hud.draw_rect(cap, Color(1, 1, 1, 0.12))
		hud.draw_rect(cap, Color(Look.INK, 0.85), false, 1.5)
		var k_width: float = hud._font.get_string_size("K", HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE - 1).x
		hud.draw_string(hud._font, Vector2(cap.get_center().x - k_width / 2.0, cap.end.y - 5.0), "K", HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE - 1, Look.INK)
		hud._text(Vector2(cap.end.x + 8.0, cap.end.y - 5.0), HINT, HINT_SIZE, Look.INK)
		return
	var box := sheet_rect(hud._font)
	Look.panel(hud, box)   # the game's one look (ui/look.gd), as the title's cards
	hud._part("key sheet", box)
	var at := box.position + Vector2(14.0, 26.0)
	hud._text(at, "Keys", 17, Look.GOLD)
	at.y += 8.0
	for row in rows():
		at.y += ROW if row[0] != "" else ROW * 0.45
		var heading: bool = row[1] == "" and row[0] != ""
		hud._text(at, row[0], 13, HEADING if heading else Look.GOLD)
		hud._text(at + Vector2(KEYS_WIDTH, 0.0), row[1], 13, Look.INK)


## Where the key sheet sits on the screen (tests check it fits at the smallest size).
static func sheet_rect(font: Font) -> Rect2:
	var height := 44.0
	var widest := 0.0
	for row in rows():
		height += ROW if row[0] != "" else ROW * 0.45
		widest = maxf(widest, font.get_string_size(row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	return Rect2(12.0, 10.0, KEYS_WIDTH + widest + 32.0, height)


## The K hint's backing, top left.
static func hint_rect(font: Font) -> Rect2:
	var word := font.get_string_size(HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE).x
	return Rect2(HINT_AT, Vector2(10.0 + 22.0 + 8.0 + word + 12.0, 34.0))


## The little key cap with K on it, inside the hint.
static func key_cap_rect() -> Rect2:
	return Rect2(HINT_AT + Vector2(10.0, 6.0), Vector2(22.0, 22.0))
