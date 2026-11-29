class_name SealPieces
extends RefCounted
## Pieces mode's rules: what one click adds to a seal's recipe or takes out of it, how
## much a seal may hold, and the one line the board says about it (in ink mode too,
## see ink_note). No drawing here.
## Split out of sigil/inscription.gd (loop run 5); the board calls add() and remove().

const MAX_MARKS := 4      ## essence marks in one seal: small, wide, huge, vast
const MAX_ARROWS := 12    ## lines out in one seal
const MAX_ROWS := 3       ## lines through in one seal
const MAX_DOTS := 6       ## dots (extra pulses) in one seal
const MAX_TOKENS := 3     ## other slots chained into one seal
## Where a new line out points when it was only clicked: straight ahead first, then fanning out.
const ARROW_ANGLES := [0.0, -30.0, 30.0, -60.0, 60.0, -90.0, 90.0, 180.0, -120.0, 120.0, -150.0, 150.0]
## Which way each new row is laid, in order.
const ROW_ANGLES := [90.0, 0.0, 45.0]


## Adds one piece of `kind` to `recipe` (changed in place) and returns what to tell the
## mage. If the piece did not fit, `recipe` is left as it was and the line says why.
##   value  the essence, stamp name or slot, for the kinds that have one
##   aim    for a line out dropped on the circle: the angle it was dropped at (else null)
##   slot   the slot being edited (a seal cannot chain itself)
static func add(recipe: Dictionary, kind: String, value, aim, slot: int) -> String:
	match kind:
		"essence":
			var kinds := Seal.essences_of(recipe)
			if not value in kinds and kinds.size() >= 2:
				return "A seal blends two essences at most. Right-click one in the circle to take it out."
			if Seal.essence_count(recipe) >= MAX_MARKS:
				return "%d marks is as much as one seal holds." % MAX_MARKS
			recipe[value] += 1
			return essence_note(recipe, value)
		"arrow":
			if recipe["arrows"].size() >= MAX_ARROWS:
				return "%d lines out is the most a seal takes." % MAX_ARROWS
			var angle: float = aim if aim != null else _free_angle(recipe["arrows"])
			recipe["arrows"].append(angle)
			return "A line out: the spell flies that way. Drag its tip to aim. Up is where you look."
		"row":
			if recipe["rows"].size() >= MAX_ROWS:
				return "%d rows is the most a seal takes." % MAX_ROWS
			recipe["rows"].append(ROW_ANGLES[recipe["rows"].size()])
			return "A line right through: five bursts in a row along it. Drag it to turn the row."
		"ward":
			recipe["ward"] = not recipe["ward"]
			return "A ring inside: the spell waits on the ground." if recipe["ward"] else "Ward taken out."
		"eye":
			recipe["eye"] = not recipe["eye"]
			return "An eye: the spell seeks the nearest creature." if recipe["eye"] else "Eye taken out."
		"stamp":
			recipe[value] = not recipe[value]
			return "%s: %s" % [Seal.TRAITS[value]["title"], Seal.TRAITS[value]["text"]] if recipe[value] else "%s taken out." % Seal.TRAITS[value]["title"]
		"dot":
			if recipe["dots"] >= MAX_DOTS:
				return "%d dots is the most a seal takes." % MAX_DOTS
			recipe["dots"] += 1
			return "A dot: one more pulse."
		"token":
			if value == slot:
				return "A seal cannot hold itself. Chain one of the other slots."
			if recipe["tokens"].size() >= MAX_TOKENS:
				return "Three chained seals is the most one seal takes."
			recipe["tokens"].append(value)
			return chain_note(value)
	return ""


## Takes one piece of `kind` out of `recipe` (changed in place): the one at `index` for
## lines, else the last one added. Returns false if there was none to take.
static func remove(recipe: Dictionary, kind: String, value = null, index := -1) -> bool:
	var before := recipe.duplicate(true)
	match kind:
		"essence":
			recipe[value] = maxi(recipe[value] - 1, 0)
		"arrow", "row":
			var list: Array = recipe["arrows" if kind == "arrow" else "rows"]
			if not list.is_empty():
				list.remove_at(index if index >= 0 and index < list.size() else list.size() - 1)
		"ward", "eye":
			recipe[kind] = false
		"stamp":
			recipe[value] = false
		"dot":
			recipe["dots"] = maxi(recipe["dots"] - 1, 0)
		"token":
			var tokens: Array = recipe["tokens"]
			if value != null and tokens.has(value):
				tokens.remove_at(tokens.rfind(value))
			elif value == null and not tokens.is_empty():
				tokens.pop_back()
	return recipe != before


## Which piece mark number `i` of `marks` is, given what read() said each mark is (`roles`):
## {"kind", "value", "index"} as BoardMouse.remove_piece takes them; kind "ring" for the circle,
## "" for a mark that means nothing.
static func piece_of(marks: Array, roles: Dictionary, i: int) -> Dictionary:
	var mark: Dictionary = marks[i]
	var role: String = roles.get(mark["id"], "")
	match role:
		"essence": return {"kind": "essence", "value": mark["rune"], "index": -1}
		"stamp": return {"kind": "stamp", "value": mark["name"], "index": -1}
		"token": return {"kind": "token", "value": mark["slot"], "index": -1}
		"arrow", "row": return {"kind": role, "value": null, "index": InkReader.line_index(marks, roles, i, role)}
		"ward", "eye", "dot", "ring": return {"kind": role, "value": null, "index": -1}
	return {"kind": "", "value": null, "index": -1}


## How the board names a word in "you have not found the scroll for ...".
static func word_name(word: String) -> String:
	return {"row": "a line through", "ward": "a ring inside", "dot": "dots", "eye": "the eye", "token": "chaining"}.get(word, word)


## What adding `rune` made of the seal: its element, or the blend it now makes.
## Both ways of working (pieces and ink) say this the same way.
static func essence_note(recipe: Dictionary, rune: String) -> String:
	var element := Seal.element_of(recipe)
	var parts := Elements.parts_of(element)
	if parts.is_empty():
		return "%s: %s." % [rune.capitalize(), Elements.INFO[element]["note"]]
	return "%s and %s blend into %s: %s." % [parts[0].capitalize(), parts[1], Elements.INFO[element]["name"].to_lower(), Elements.INFO[element]["note"]]


## Ink mode: what a stroke just drawn became, given its `role` in the seal now.
static func ink_note(role: String, mark: Dictionary, recipe) -> String:
	match role:
		"ring": return "The loop closes into the seal's circle."
		"ward": return "A ring inside the circle: the spell will wait on the ground."
		"eye": return "A small loop, an eye: the spell will seek the nearest creature."
		"essence": return essence_note(recipe, mark["rune"])
		"arrow": return "A line out of the circle: the spell will fly that way."
		"row": return "A line right through the circle: the spell spreads into a row along it."
		"dot": return "A dot: one more pulse."
		"token": return chain_note(mark["slot"])
		"head": return "That's the arrow's head."
		"smudge": return "That stroke doesn't look like anything. Right-click it to erase."
	return "That mark has no meaning where it is yet."


## What chaining slot `slot` (0-based) into a seal does.
static func chain_note(slot: int) -> String:
	return "Slot %d's seal is chained in: it goes off from wherever this one does." % (slot + 1)


## The first of ARROW_ANGLES that no line out in `arrows` points at yet.
static func _free_angle(arrows: Array) -> float:
	for candidate in ARROW_ANGLES:
		if not arrows.has(candidate):
			return candidate
	return 0.0
