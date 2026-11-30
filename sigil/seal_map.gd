class_name SealMap
extends RefCounted
## The inscription board's map: what a seal will do, seen from above, with you at the
## bottom looking up. Chained seals are drawn from wherever the one before goes off.
## Split out of sigil/inscription.gd (loop run 3); the board calls draw() once a frame.

const SCALE := 8.5            ## map pixels per metre in the world
const LOOK_DISTANCE := 5.0    ## how far a line out carries a seal on the map, in metres
const GROW_ARROW := 9.0      ## a Grow seal's burst: how far its little outward arrows reach past the circle, in pixels
const CHAIN_REACH := 6.0      ## how far a chained seal's line out carries it, in metres
const YOU := Color("f07ba3")  ## the little triangle that is the mage
const PANEL := Color(0.07, 0.08, 0.12, 0.96)
const WIDE := 220.0           ## narrower than this, the map has a short title and a one-word key
const EDGE := Color(0.3, 0.33, 0.42)
const INK := Color(0.9, 0.91, 0.94)
const MUTED := Color(0.62, 0.65, 0.72)
const WARN := Color(0.9, 0.72, 0.32)


## Draws the map into `box` on `item`.
##   recipe   the seal on the board (null if it is not a seal yet)
##   slot     which slot is being edited (a chain back to it fizzles)
##   recipes  every slot's recipe, with this slot's replaced by `recipe`
static func draw(item: CanvasItem, font: Font, box: Rect2, recipe, slot: int, recipes: Array) -> void:
	item.draw_rect(box, PANEL)
	item.draw_rect(box, EDGE, false, 1.5)
	var you := box.position + Vector2(box.size.x / 2.0, box.size.y - 28.0)
	if Seal.is_complete(recipe):
		_spell(item, font, recipe, you, Vector2.UP, LOOK_DISTANCE, [slot], recipes)
	item.draw_colored_polygon(PackedVector2Array([you + Vector2(0, -9), you + Vector2(7, 7), you + Vector2(-7, 7)]), YOU)
	item.draw_arc(you + Vector2.UP * LOOK_DISTANCE * SCALE, 4.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.4, true)
	# The title and the key go on top, so a big spell never hides them. Beside the seal's card
	# (run 148) the map is narrow: a short title, and the key as one small line at the bottom.
	if box.size.x < WIDE:
		item.draw_rect(Rect2(box.position + Vector2(4, 4), Vector2(box.size.x - 8.0, 18)), Color(PANEL, 0.85))
		_text(item, font, box.position + Vector2(8, 17), "From above", 12, MUTED)
		item.draw_colored_polygon(PackedVector2Array([box.position + Vector2(10, box.size.y - 14), box.position + Vector2(14, box.size.y - 6), box.position + Vector2(6, box.size.y - 6)]), YOU)
		_text(item, font, box.position + Vector2(18, box.size.y - 5), "you", 12, MUTED)
		return
	item.draw_rect(Rect2(box.position + Vector2(4, 4), Vector2(180, 20)), Color(PANEL, 0.85))
	_text(item, font, box.position + Vector2(10, 19), "What it will do, from above", 13, MUTED)
	# Key, in the corner so it never sits under the spell.
	var key := box.position + Vector2(box.size.x - 118.0, 18.0)
	item.draw_colored_polygon(PackedVector2Array([key + Vector2(0, -8), key + Vector2(5, 2), key + Vector2(-5, 2)]), YOU)
	_text(item, font, key + Vector2(10, 1), "you", 12, MUTED)
	item.draw_arc(key + Vector2(0, 13), 4.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.4, true)
	_text(item, font, key + Vector2(10, 17), "where you look", 12, MUTED)


## One seal's effect, starting at `from` and facing `facing`. `reach` is how far a line
## out carries it. `chain` is the slots already on the way here.
static func _spell(item: CanvasItem, font: Font, recipe: Dictionary, from: Vector2, facing: Vector2,
		reach: float, chain: Array, recipes: Array) -> void:
	var stops: Array = []   # [where it goes off, which way it was heading]
	for angle in recipe["arrows"]:
		var heading := facing.rotated(deg_to_rad(angle))
		stops.append([from + heading * reach * SCALE, heading])
	if stops.is_empty():
		stops.append([from, facing])
	for stop in stops:
		var where: Vector2 = stop[0]
		var heading: Vector2 = stop[1]
		if where != from:
			SealArt.arrow(item, from + heading * 11.0, where, Seal.COLORS["arrow"], 1.5)
		if recipe["eye"]:
			item.draw_arc(where, 6.0, 0.0, TAU, 16, Seal.COLORS["eye"], 1.5, true)
			item.draw_circle(where, 2.0, Seal.COLORS["eye"])
		if recipe["ward"]:
			var watch: float = Runes.R[Seal.WARD_AREA]["reach"] * SCALE
			item.draw_circle(where, watch, Color(Seal.COLORS["ward"], 0.14))
			item.draw_arc(where, watch, 0.0, TAU, 48, Seal.COLORS["ward"], 2.0, true)
			item.draw_arc(where, watch * 0.86, 0.0, TAU, 48, Seal.COLORS["ward"], 1.2, true)
		if Seal.essence_count(recipe) > 0:
			var gap := Seal.burst_radius(recipe) * 1.5 * SCALE
			var centers: Array = [where]
			if not recipe["rows"].is_empty():
				centers.clear()
				for angle in recipe["rows"]:
					var along := heading.rotated(deg_to_rad(angle))
					for i in Seal.ROW_LENGTH:
						centers.append(where + along * gap * (i - (Seal.ROW_LENGTH - 1) / 2.0))
			for center in centers:
				_burst(item, center, recipe, recipe["ward"])
			if recipe["dots"] > 0:
				_text(item, font, where + Vector2(8, -8), "x%d" % (recipe["dots"] + 1), 12, INK)
		for slot in recipe["tokens"]:
			var other = recipes[slot] if slot < recipes.size() else null
			if slot in chain or chain.size() >= Seal.MAX_CHAIN_DEPTH or not Seal.is_complete(other):
				_text(item, font, where + Vector2(8, 12), "slot %d fizzles" % (slot + 1), 12, WARN)
			else:
				_spell(item, font, other, where, heading, CHAIN_REACH, chain + [slot], recipes)


## One burst, in its element's colour and as wide as that element reaches.
## Dashed for a ward, since it only happens if something steps in.
static func _burst(item: CanvasItem, center: Vector2, recipe: Dictionary, dashed: bool) -> void:
	var element := Seal.element_of(recipe)
	var radius := Elements.reach_of(element, Seal.burst_radius(recipe)) * SCALE
	var color: Color = Elements.INFO[element]["color"]
	if dashed:
		SealArt.dashed_circle(item, center, radius, color, 1.5)
	else:
		item.draw_circle(center, radius, Color(color, 0.16))
		item.draw_arc(center, radius, 0.0, TAU, 40, color, 1.6, true)
	# Grow: four small arrows pointing out from the burst, since it lands bigger the further it flies.
	if recipe["grow"] and not recipe["arrows"].is_empty() and not recipe["ward"]:
		for k in 4:
			var out := Vector2.from_angle(TAU * k / 4.0 + PI / 4.0)
			var tip := center + out * (radius + GROW_ARROW)
			item.draw_line(center + out * (radius + 2.0), tip, color, 1.4, true)
			item.draw_line(tip, tip - out.rotated(0.6) * 4.0, color, 1.4, true)
			item.draw_line(tip, tip - out.rotated(-0.6) * 4.0, color, 1.4, true)


static func _text(item: CanvasItem, font: Font, at: Vector2, text: String, font_size: int, color: Color) -> void:
	item.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
