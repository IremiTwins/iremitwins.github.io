class_name CardArt
extends RefCounted
## A small picture for each card between waves, drawn in code in the card's top right
## corner: a scroll shows the mark it teaches (as it looks on the board: an essence's
## glyph, a behaviour's mark, a stamp's picture); a boon shows a simple sign of what it
## does. The overlay (ui/overlay.gd) calls draw() for every card it shows.

const SIZE := 22.0           ## half the picture's height, in pixels
const RING := Color(0.87, 0.64, 0.23)   ## the seal circle behind a scroll's mark
const BOON := Color(0.55, 0.75, 1.0)    ## a boon's sign (the boon cards' edge colour)


## Draws the picture for card `id` centred at `center`. `bright` (0 to 1) lifts it under the mouse.
static func draw(item: CanvasItem, id: String, center: Vector2, bright := 0.0) -> void:
	var lift := func(c: Color) -> Color: return c.lerp(Color.WHITE, 0.25 * bright)
	if Seal.COLORS.has(id) and id in Seal.ESSENCES:
		_seal_ring(item, center, lift)
		SealArt.glyph(item, id, center, SIZE * 0.95, lift.call(Seal.COLORS[id]), 2.6)
	elif id in ["row", "ward", "dot", "eye", "token"]:
		_seal_ring(item, center, lift)
		_behaviour(item, id, center, lift)
	elif Seal.TRAITS.has(id):
		SealArt.stamp(item, id, center, SIZE * 1.5, lift.call(Seal.COLORS["stamp"]), 2.6)
	else:
		_boon(item, id, center, lift.call(BOON))


## The box a picture centred at `center` stays inside (the overlay keeps the card's title out of it).
static func rect(center: Vector2) -> Rect2:
	return Rect2(center, Vector2.ZERO).grow(SIZE + 2.0)


## Whether `id` has a picture of its own (every scroll and boon should).
static func has_picture(id: String) -> bool:
	return id in Seal.ESSENCES or id in ["row", "ward", "dot", "eye", "token"] or Seal.TRAITS.has(id) or id in BOON_SIGNS


static func _seal_ring(item: CanvasItem, center: Vector2, lift: Callable) -> void:
	item.draw_arc(center, SIZE, 0.0, TAU, 40, Color(lift.call(RING), 0.8), 2.0, true)


## The five behaviour marks, as the board draws them on a seal.
static func _behaviour(item: CanvasItem, id: String, center: Vector2, lift: Callable) -> void:
	var c: Color = lift.call(Seal.COLORS[id])
	match id:
		"row":     # a line right through the circle
			item.draw_line(center + Vector2(-SIZE * 1.35, 0), center + Vector2(SIZE * 1.35, 0), c, 2.4, true)
		"ward":    # a ring inside
			item.draw_arc(center, SIZE * 0.55, 0.0, TAU, 32, c, 2.4, true)
		"dot":     # two dots
			item.draw_circle(center + Vector2(-SIZE * 0.3, 0), 3.5, c)
			item.draw_circle(center + Vector2(SIZE * 0.3, 0), 3.5, c)
		"eye":     # a small loop with a pupil
			item.draw_arc(center, SIZE * 0.4, 0.0, TAU, 24, c, 2.2, true)
			item.draw_circle(center, 3.0, c)
		"token":   # a slot number joined to the seal
			item.draw_arc(center + Vector2(SIZE * 0.4, 0), SIZE * 0.32, 0.0, TAU, 20, c, 2.2, true)
			item.draw_line(center + Vector2(-SIZE * 0.5, 0), center + Vector2(SIZE * 0.08, 0), c, 2.2, true)


## Which boons have a sign (BOON_SIGNS) and what it is.
const BOON_SIGNS := ["vigour", "well", "hands", "flow", "steady", "mend", "feet"]

static func _boon(item: CanvasItem, id: String, center: Vector2, c: Color) -> void:
	var h := SIZE
	match id:
		"vigour", "mend":   # a heart (with a plus for Vigour: more health)
			var heart := PackedVector2Array()
			for k in 25:
				var t := TAU * k / 24.0
				heart.append(center + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * (h / 18.0))
			item.draw_polyline(heart, c, 2.4, true)
			if id == "vigour":
				item.draw_line(center + Vector2(-h * 0.3, -h * 0.05), center + Vector2(h * 0.3, -h * 0.05), c, 2.4, true)
				item.draw_line(center + Vector2(0, -h * 0.35), center + Vector2(0, h * 0.25), c, 2.4, true)
		"well":   # a deep vessel, filled
			item.draw_polyline(PackedVector2Array([center + Vector2(-h * 0.7, -h * 0.8), center + Vector2(-h * 0.7, h * 0.8),
				center + Vector2(h * 0.7, h * 0.8), center + Vector2(h * 0.7, -h * 0.8)]), c, 2.4, true)
			item.draw_rect(Rect2(center + Vector2(-h * 0.55, -h * 0.2), Vector2(h * 1.1, h * 0.85)), Color(c, 0.6))
		"hands":   # a fast-forward sign
			for dx in [-0.55, 0.15]:
				item.draw_polyline(PackedVector2Array([center + Vector2(h * dx, -h * 0.6), center + Vector2(h * (dx + 0.6), 0), center + Vector2(h * dx, h * 0.6)]), c, 2.6, true)
		"flow":   # a wave of mana
			var wave := PackedVector2Array()
			for k in 21:
				var x := -h + 2.0 * h * k / 20.0
				wave.append(center + Vector2(x, sin(x / h * PI * 1.5) * h * 0.35))
			item.draw_polyline(wave, c, 2.6, true)
			item.draw_polyline(PackedVector2Array(Array(wave).map(func(p): return p + Vector2(0, h * 0.5))), Color(c, 0.6), 2.0, true)
		"steady":   # a target: rings and a centre
			item.draw_arc(center, h * 0.85, 0.0, TAU, 32, c, 2.2, true)
			item.draw_arc(center, h * 0.45, 0.0, TAU, 24, c, 2.2, true)
			item.draw_circle(center, 3.5, c)
		"feet":   # a running figure's motion lines and a foot
			for k in 3:
				var y := -h * 0.5 + k * h * 0.5
				item.draw_line(center + Vector2(-h * 0.9, y), center + Vector2(-h * 0.2, y), Color(c, 0.6), 2.0, true)
			item.draw_polyline(PackedVector2Array([center + Vector2(0, -h * 0.6), center + Vector2(0, h * 0.4), center + Vector2(h * 0.8, h * 0.4)]), c, 2.8, true)
		_:
			item.draw_circle(center, h * 0.3, c)
