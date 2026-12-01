class_name SealMap
extends RefCounted
## The inscription board's map: what a seal will do, seen from above, with you looking up.
## Chained seals are drawn from wherever the one before goes off. Split out of
## sigil/inscription.gd (loop run 3); the board calls draw() once a frame.
## Run 152 (loop/BOARD_PLAN.md slice E): the map shows the stamps too: Orbit's eight turns
## round you, Mirror's copy behind, Fork's three smaller bolts flying on, Scatter's ring of
## smaller bursts, Return's bolt coming back, and Comet's arc. The whole drawing is measured
## first (a Pen with no canvas) and then fitted into the map, so a big seal shrinks to fit
## instead of running off it.

const SCALE := 8.5            ## map pixels per metre in the world, at most (a big seal is drawn smaller)
const LOOK_DISTANCE := 5.0    ## how far a line out carries a seal on the map, in metres
const GROW_ARROW := 9.0      ## a Grow seal's burst: how far its little outward arrows reach past the circle, in pixels
const CHAIN_REACH := 6.0      ## how far a chained seal's line out carries it, in metres (spell_caster's chain_reach)
const FORK_REACH := 6.0       ## how far Fork's three smaller bolts fly on, in metres (they fly "ahead": chain_reach)
const FORK_FAN := [-35.0, 0.0, 35.0]   ## Fork's three bolts, in degrees from the way the first one flew (sigil/seal.gd)
const BESIDE := 3.5           ## a few steps out: Orbit's circle, Mirror's spots with no line out, Scatter's ring (spell_caster's orbit_reach)
const RETURN_SHORT := 3.0     ## how far in front of you a returning bolt stops and bursts (spell_caster's return_short)
const SENTRY_REACH := 4.0     ## Sentry's shots on the map: how far from the landing spot they fly (to "the nearest creature"), in metres
const SENTRY_TURN := 50.0     ## ...and how far off the bolt's way, in degrees (a creature to one side)
const COMET_BEND := 0.3       ## Comet's path on the map bends aside by this share of its length (from above, an arc)
const COPY_FADE := 0.45       ## Orbit's and Mirror's other copies are drawn this faint, so the first one leads
const MARGIN := 6.0           ## room kept clear inside the map's edge, in pixels
const TOP_ROOM := 24.0        ## room kept for the map's title at the top, in pixels
const BOTTOM_ROOM := 18.0     ## room kept for the key at the bottom (narrow map), in pixels
const YOU := Color("f07ba3")  ## the little triangle that is the mage
const PANEL := Look.CARD       ## behind the title, over the drawing
const WIDE := 220.0           ## narrower than this, the map has a short title and a one-word key
const INK := Color(0.9, 0.91, 0.94)
const MUTED := Color(0.62, 0.65, 0.72)
const WARN := Color(0.9, 0.72, 0.32)
## Run 164: the map plays the spell in miniature (sigil/seal_play.gd), from the steps the Pen records.
## Run 168: Trail's bursts along the way. The map's flight is short (LOOK_DISTANCE), shorter than
## the spell's first drop in the world (spell_caster's trail_clear past the burst's reach), so the
## map shows them evenly along the line instead: a sign, not a measure.
const TRAIL_DROPS := 2        ## bursts drawn along each flight
const TRAIL_FADE := 0.5       ## drawn this faint, so the burst where it lands still leads


## Draws onto a canvas in metres (ahead is up, you at 0, 0), or with no canvas only
## measures what would be drawn: its bounds and how many bursts and arcs.
class Pen:
	var item: CanvasItem      ## null: measure only
	var font: Font
	var at := Vector2.ZERO    ## where you are, in pixels
	var scale := 8.5          ## pixels per metre (SealMap.SCALE until fitted)
	var fade := 1.0           ## the copy being drawn: 1, or COPY_FADE
	var low := Vector2(INF, INF)    ## the bounds of everything drawn, in metres
	var high := Vector2(-INF, -INF)
	var bursts: Array = []    ## [centre, radius] of every burst, in metres
	var steps: Array = []     ## what the spell does, for playing it: ["fly", tail, tip, bend, drops, beat] or ["burst", centre, radius, colour, beat]
	var beat := 0             ## when the next step happens: steps on the same beat play together (run 169)
	var last := 0             ## the latest beat used
	var drops := 0            ## Trail's bursts drawn along the way (they play with the flight they fall from)
	var arcs := 0             ## Comet paths drawn

	func _init(canvas: CanvasItem, text_font: Font) -> void:
		item = canvas
		font = text_font

	func px(m: Vector2) -> Vector2:
		return at + m * scale

	## A length in pixels, in metres.
	func metres(pixels: float) -> float:
		return pixels / scale

	func tint(color: Color) -> Color:
		return Color(color, color.a * fade)

	func _on_beat() -> int:
		last = maxi(last, beat)
		return beat

	func _grow(m: Vector2, r: float) -> void:
		low = low.min(m - Vector2(r, r))
		high = high.max(m + Vector2(r, r))

	## A burst: a filled circle, or dashed for a ward (it only happens if something steps in).
	func disc(m: Vector2, r: float, color: Color, dashed: bool) -> void:
		_grow(m, r)
		bursts.append([m, r])
		steps.append(["burst", m, r, color, _on_beat()])
		if item == null:
			return
		if dashed:
			SealArt.dashed_circle(item, px(m), r * scale, tint(color), 1.5)
		else:
			item.draw_circle(px(m), r * scale, tint(Color(color, 0.16)))
			item.draw_arc(px(m), r * scale, 0.0, TAU, 40, tint(color), 1.6, true)

	func ring(m: Vector2, r: float, color: Color, width: float, fill := 0.0) -> void:
		_grow(m, r)
		if item == null:
			return
		if fill > 0.0:
			item.draw_circle(px(m), r * scale, tint(Color(color, fill)))
		item.draw_arc(px(m), r * scale, 0.0, TAU, 48, tint(color), width, true)

	## One of Trail's bursts, dropped along the flight just drawn: fainter, and played as the bolt passes.
	func drop(m: Vector2, r: float, color: Color) -> void:
		_grow(m, r)
		drops += 1
		if not steps.is_empty() and steps.back()[0] == "fly":
			var fly: Array = steps.back()
			var line: Vector2 = fly[2] - fly[1]
			fly[4].append([clampf((m - fly[1]).dot(line) / line.length_squared(), 0.0, 1.0), m, r, color])
		if item == null:
			return
		item.draw_circle(px(m), r * scale, tint(Color(color, 0.1 * SealMap.TRAIL_FADE * 2.0)))
		item.draw_arc(px(m), r * scale, 0.0, TAU, 32, tint(Color(color, SealMap.TRAIL_FADE)), 1.2, true)

	## A mark of a fixed size in pixels (the eye), wherever the seal is drawn.
	func dot(m: Vector2, radius_px: float, color: Color) -> void:
		_grow(m, metres(radius_px))
		if item != null:
			item.draw_arc(px(m), radius_px, 0.0, TAU, 16, tint(color), 1.5, true)
			item.draw_circle(px(m), 2.0, tint(color))

	func arrow(tail: Vector2, tip: Vector2, color: Color, width: float) -> void:
		_grow(tail, 0.0)
		_grow(tip, 0.0)
		if tail.distance_to(tip) > 0.01:
			steps.append(["fly", tail, tip, 0.0, [], _on_beat()])
		if item != null and tail.distance_to(tip) > 0.01:
			SealArt.arrow(item, px(tail), px(tip), tint(color), width)

	## A path bent aside (Comet's arc, seen from above), with an arrowhead.
	func curve(tail: Vector2, tip: Vector2, color: Color, width: float, bend: float) -> void:
		arcs += 1
		steps.append(["fly", tail, tip, bend, [], _on_beat()])
		var side := (tip - tail).orthogonal() * bend
		var points := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var m := tail.lerp(tip, t) + side * 4.0 * t * (1.0 - t)
			_grow(m, 0.0)
			points.append(px(m))
		if item == null:
			return
		item.draw_polyline(points, tint(color), width, true)
		var back := (points[11] - points[12]).normalized() * 7.0
		item.draw_polyline(PackedVector2Array([points[12] + back.rotated(0.5), points[12], points[12] + back.rotated(-0.5)]), tint(color), width, true)

	## A short line near a point, in pixels from it (Grow's little arrows).
	func line_px(m: Vector2, from_px: Vector2, to_px: Vector2, color: Color) -> void:
		if item != null:
			item.draw_line(px(m) + from_px, px(m) + to_px, tint(color), 1.4, true)

	func text(m: Vector2, offset: Vector2, words: String, color: Color) -> void:
		if item != null:
			item.draw_string(font, px(m) + offset, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint(color))


## Draws the map into `box` on `item`.
##   recipe   the seal on the board (null if it is not a seal yet)
##   slot     which slot is being edited (a chain back to it fizzles)
##   recipes  every slot's recipe, with this slot's replaced by `recipe`
static func draw(item: CanvasItem, font: Font, box: Rect2, recipe, slot: int, recipes: Array) -> void:
	Look.panel(item, box)
	var fit := fitted(box, recipe, slot, recipes)
	if Seal.is_complete(recipe):
		var pen := Pen.new(item, font)
		pen.at = fit.at
		pen.scale = fit.scale
		_seal(pen, recipe, slot, recipes)
		SealPlay.play(pen, Time.get_ticks_msec() / 1000.0)
	var you: Vector2 = fit.at
	item.draw_colored_polygon(PackedVector2Array([you + Vector2(0, -9), you + Vector2(7, 7), you + Vector2(-7, 7)]), YOU)
	item.draw_arc(you + Vector2.UP * LOOK_DISTANCE * fit.scale, 4.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.4, true)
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


## Where you go in `box` and how many pixels a metre is, so the whole seal fits (never
## larger than SCALE). Measured with a Pen that draws nothing. Returns that Pen, with what
## it measured (bounds in metres, bursts, arcs; the tests read them), `at` and `scale` set.
static func fitted(box: Rect2, recipe, slot: int, recipes: Array) -> Pen:
	var pen := Pen.new(null, null)
	if Seal.is_complete(recipe):
		_seal(pen, recipe, slot, recipes)
	# You, and where you look, are always on the map.
	var low := pen.low.min(Vector2(-0.8, -LOOK_DISTANCE - 0.6))
	var high := pen.high.max(Vector2(0.8, 1.0))
	var room := Rect2(box.position + Vector2(MARGIN, TOP_ROOM), box.size - Vector2(2.0 * MARGIN, TOP_ROOM + BOTTOM_ROOM))
	var size := high - low
	pen.scale = minf(SCALE, minf(room.size.x / size.x, room.size.y / size.y))
	pen.at = room.get_center() - (low + high) / 2.0 * pen.scale
	pen.low = low
	pen.high = high
	return pen


## The whole seal: once, or Mirror's two and Orbit's eight copies, each turned its way
## (the first drawn full, the others fainter).
static func _seal(pen: Pen, recipe: Dictionary, slot: int, recipes: Array) -> void:
	var facings := _facings(recipe)
	for i in facings.size():
		pen.fade = 1.0 if i == 0 else COPY_FADE
		# Mirror's copy goes off with the first; Orbit's turns come one after another.
		pen.beat = 0 if not recipe["orbit"] or i == 0 else pen.last + 1
		_spell(pen, recipe, Vector2.ZERO, facings[i], LOOK_DISTANCE, [slot], recipes)
	pen.fade = 1.0


## Which ways the whole seal is cast: ahead; with Mirror also straight behind; with Orbit
## every one of those turned round in Runes.ORBIT_STEPS steps (the same way twice counts once).
static func _facings(recipe: Dictionary) -> Array:
	var ways: Array = [Vector2.UP]
	if recipe["mirror"]:
		ways.append(Vector2.UP.rotated(deg_to_rad(Seal.MIRROR_TURN)))
	if recipe["orbit"]:
		var turned: Array = []
		for way: Vector2 in ways:
			for k in Runes.ORBIT_STEPS:
				var next := way.rotated(TAU * k / Runes.ORBIT_STEPS)
				if not turned.any(func(w): return w.distance_to(next) < 0.01):
					turned.append(next)
		ways = turned
	return ways


## One seal's effect, starting at `from` (metres) and facing `facing`. `reach` is how far
## a line out carries it. `chain` is the slots already on the way here.
static func _spell(pen: Pen, recipe: Dictionary, from: Vector2, facing: Vector2,
		reach: float, chain: Array, recipes: Array) -> void:
	var stops: Array = []   # [where it goes off, which way it was heading]
	for angle in recipe["arrows"]:
		var heading := facing.rotated(deg_to_rad(angle))
		stops.append([from + heading * reach, heading])
	if stops.is_empty():
		# No line out: where you stand, or (orbiting or mirrored) a few steps out your way.
		var out: Vector2 = from + facing * BESIDE if recipe["orbit"] or recipe["mirror"] else from
		stops.append([out, facing])
	var flies: bool = not recipe["arrows"].is_empty()
	var start := pen.beat   # every line out flies at once; their bursts go off together after
	for stop in stops:
		var where: Vector2 = stop[0]
		var heading: Vector2 = stop[1]
		pen.beat = start
		if flies:
			var tail := from + heading * pen.metres(11.0)
			if recipe["comet"]:
				pen.curve(tail, where, Seal.COLORS["arrow"], 1.5, COMET_BEND)
			else:
				pen.arrow(tail, where, Seal.COLORS["arrow"], 1.5)
				if recipe["trail"] and Seal.essence_count(recipe) > 0:
					_trail(pen, recipe, from, where)
		if recipe["eye"]:
			pen.dot(where, 6.0, Seal.COLORS["eye"])
		if recipe["ward"]:
			var watch: float = Runes.R[Seal.WARD_AREA]["reach"]
			pen.ring(where, watch, Seal.COLORS["ward"], 2.0, 0.14)
			pen.ring(where, watch * 0.86, Seal.COLORS["ward"], 1.2)
		pen.beat = start + (1 if flies else 0)
		if Seal.essence_count(recipe) > 0:
			var gap := Seal.burst_radius(recipe) * 1.5
			var centers: Array = [where]
			if not recipe["rows"].is_empty():
				centers.clear()
				for angle in recipe["rows"]:
					var along := heading.rotated(deg_to_rad(angle))
					for i in Seal.ROW_LENGTH:
						centers.append(where + along * gap * (i - (Seal.ROW_LENGTH - 1) / 2.0))
			for center in centers:
				_burst(pen, center, recipe, recipe["ward"])
			if recipe["dots"] > 0:
				pen.text(where, Vector2(8, -8), "x%d" % (recipe["dots"] + 1), INK)
			if flies and not recipe["ward"]:
				pen.beat = start + 2
				_landing(pen, recipe, from, where, heading)
		for slot in recipe["tokens"]:
			var other = recipes[slot] if slot < recipes.size() else null
			if slot in chain or chain.size() >= Seal.MAX_CHAIN_DEPTH or not Seal.is_complete(other):
				pen.text(where, Vector2(8, 12), "slot %d fizzles" % (slot + 1), WARN)
			else:
				pen.beat = start + (2 if flies else 1)
				_spell(pen, other, where, heading, CHAIN_REACH, chain + [slot], recipes)


## Trail: the plain burst, TRAIL_DROPS of them evenly along the flight (the spell drops one every
## few metres; see TRAIL_DROPS), smaller than where it lands so the drawing stays readable.
static func _trail(pen: Pen, recipe: Dictionary, from: Vector2, where: Vector2) -> void:
	var element := Seal.element_of(recipe)
	var radius := Elements.reach_of(element, Seal.burst_radius(recipe))
	var color: Color = Elements.INFO[element]["color"]
	for i in TRAIL_DROPS:
		pen.drop(from.lerp(where, (i + 1.0) / (TRAIL_DROPS + 1.0)), radius * 0.5, color)


## What the stamps add where a bolt lands, each one size smaller (as sigil/seal.gd casts them):
## Fork's three bolts flying on, Scatter's ring, Sentry's shots, Return's bolt back towards you.
static func _landing(pen: Pen, recipe: Dictionary, from: Vector2, where: Vector2, heading: Vector2) -> void:
	var small := Seal._shrunk(recipe)
	for stamp in Seal.TRAITS:
		small[stamp] = false
	var faint := Color(Seal.COLORS["arrow"], 0.8)
	var landed := pen.beat   # Fork's and Return's bolts fly off as it lands, Scatter's ring goes off then
	if recipe["fork"]:
		for turn: float in FORK_FAN:
			var way := heading.rotated(deg_to_rad(turn))
			var end := where + way * FORK_REACH
			pen.beat = landed
			pen.arrow(where + way * pen.metres(6.0), end, faint, 1.2)
			pen.beat = landed + 1
			_burst(pen, end, small, false)
	if recipe["scatter"]:
		pen.beat = landed
		for turn: float in Seal.SCATTER_TURNS:
			_burst(pen, where + heading.rotated(deg_to_rad(turn)) * BESIDE, small, false)
	if recipe["sentry"]:   # run 223: its shots, one a beat, all at the one creature nearest
		var at := where + heading.rotated(deg_to_rad(SENTRY_TURN)) * SENTRY_REACH
		for k in Seal.SENTRY_SHOTS:
			pen.beat = landed + k
			pen.arrow(where + (at - where).normalized() * pen.metres(6.0), at, faint, 1.2)
			_burst(pen, at, small, false)
		pen.text(at, Vector2(8, -8), "x%d" % Seal.SENTRY_SHOTS, INK)
	if recipe["return"] and from.distance_to(where) > RETURN_SHORT:
		var back := from + heading * RETURN_SHORT
		pen.beat = landed
		pen.arrow(where - heading * pen.metres(6.0), back, faint, 1.2)
		pen.beat = landed + 1
		_burst(pen, back, small, false)


## One burst, in its element's colour and as wide as that element reaches.
## Dashed for a ward, since it only happens if something steps in.
static func _burst(pen: Pen, center: Vector2, recipe: Dictionary, dashed: bool) -> void:
	var element := Seal.element_of(recipe)
	var radius := Elements.reach_of(element, Seal.burst_radius(recipe))
	var color: Color = Elements.INFO[element]["color"]
	pen.disc(center, radius, color, dashed)
	# Grow: four small arrows pointing out from the burst, since it lands bigger the further it flies.
	if recipe["grow"] and not recipe["arrows"].is_empty() and not recipe["ward"]:
		var r := radius * pen.scale
		for k in 4:
			var out := Vector2.from_angle(TAU * k / 4.0 + PI / 4.0)
			var tip := out * (r + GROW_ARROW)
			pen.line_px(center, out * (r + 2.0), tip, color)
			pen.line_px(center, tip, tip - out.rotated(0.6) * 4.0, color)
			pen.line_px(center, tip, tip - out.rotated(-0.6) * 4.0, color)


static func _text(item: CanvasItem, font: Font, at: Vector2, text: String, font_size: int, color: Color) -> void:
	item.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
