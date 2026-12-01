class_name SealArt
extends RefCounted
## Draws a seal's ink. One function, used everywhere a seal is shown: the
## inscription board, the HUD's spell slots, and the glowing seal that
## appears when a spell is cast.

const GREY := Color(0.5, 0.53, 0.6)
## How big a chained seal's little picture is, in canvas units.
const TOKEN_SIZE := 44.0


## Draws `marks` onto a CanvasItem.
##   reading  what InkReader.read(marks) returned (says what each mark means)
##   origin   where the canvas's top-left corner goes, in the item's coordinates
##   unit     how big one canvas unit is drawn
##   weight   line thickness multiplier
##   slots    the spellbook's slots, so a chained seal can be shown as a little picture of itself
static func draw(item: CanvasItem, marks: Array, reading: Dictionary, origin: Vector2, unit: float,
		weight := 1.0, slots: Array = [], depth := 0) -> void:
	var roles: Dictionary = reading["roles"]
	var ring = reading["ring"]
	for mark in marks:
		var role: String = roles.get(mark["id"], "unused")
		var used := role != "unused"
		match mark["k"]:
			"loop":
				var center: Vector2 = origin + mark["c"] * unit
				if used:
					item.draw_arc(center, mark["r"] * unit, 0.0, TAU, 72, Seal.COLORS[role], 2.6 * weight, true)
					if role == "eye":
						item.draw_circle(center, maxf(mark["r"] * unit * 0.3, 1.0), Seal.COLORS[role])
				else:
					dashed_circle(item, center, mark["r"] * unit, GREY, 1.6 * weight)
			"line":
				var a: Vector2 = origin + mark["a"] * unit
				var b: Vector2 = origin + mark["b"] * unit
				if role == "arrow":
					# Point it outward and give it a clean head.
					var tail := a
					var tip := b
					if mark["a"].distance_to(ring["c"]) > mark["b"].distance_to(ring["c"]):
						tail = b
						tip = a
					arrow(item, tail, tip, Seal.COLORS["arrow"], 2.6 * weight)
				elif role == "row":
					# A row has no front or back: a line with a bar across each end.
					item.draw_line(a, b, Seal.COLORS["row"], 2.6 * weight, true)
					var bar := (b - a).normalized().orthogonal() * maxf(5.0 * weight, 2.5)
					item.draw_line(a - bar, a + bar, Seal.COLORS["row"], 2.6 * weight, true)
					item.draw_line(b - bar, b + bar, Seal.COLORS["row"], 2.6 * weight, true)
				elif role != "head":  # a hand-drawn arrowhead is replaced by the clean one
					item.draw_line(a, b, GREY, 1.6 * weight, true)
			"dot":
				item.draw_circle(origin + mark["c"] * unit, maxf(4.0 * unit * 1.2, 1.2), Seal.COLORS["dot"] if used else GREY)
			"glyph":
				if role == "head":
					continue
				var color: Color = Seal.COLORS[mark["rune"]] if used else GREY
				glyph(item, mark["rune"], origin + mark["c"] * unit, mark["s"] * unit, color, clampf(mark["s"] * unit * 0.09, 1.5, 5.0) * weight)
			"token":
				_token(item, mark, origin, unit, weight, slots, depth, used)
			"stamp":
				stamp(item, mark["name"], origin + mark["c"] * unit, 24.0 * unit, Seal.COLORS["stamp"] if used else GREY, maxf(2.2 * weight * minf(unit * 1.2, 1.0), 1.0))
			"smudge":
				var points: Array = mark["pts"]
				for i in range(1, points.size()):
					if i % 3 != 0:
						item.draw_line(origin + points[i - 1] * unit, origin + points[i] * unit, GREY, 2.0 * weight, true)


## A chained seal: a small copy of that slot's own drawing, with its slot number.
static func _token(item: CanvasItem, mark: Dictionary, origin: Vector2, unit: float, weight: float,
		slots: Array, depth: int, used: bool) -> void:
	var center: Vector2 = origin + mark["c"] * unit
	var size := TOKEN_SIZE * unit
	var corner := center - Vector2(size, size) / 2.0
	var color: Color = Seal.COLORS["token"] if used else GREY
	item.draw_rect(Rect2(corner, Vector2(size, size)), Color(color, 0.12))
	item.draw_rect(Rect2(corner, Vector2(size, size)), color, false, 1.4 * weight)
	var slot: int = mark["slot"]
	if depth < 2 and slot < slots.size() and size >= 10.0:
		draw(item, slots[slot]["marks"], slots[slot]["reading"], corner, size / InkReader.CANVAS, weight * 0.5, slots, depth + 1)
	if size >= 16.0:
		item.draw_string(ThemeDB.fallback_font, corner + Vector2(2.0, size * 0.36), str(slot + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(clampf(size * 0.34, 8.0, 16.0)), color)


## The little picture of a stamped behaviour mark, `size` across.
static func stamp(item: CanvasItem, trait_name: String, center: Vector2, size: float, color: Color, width: float) -> void:
	var h := size / 2.0
	match trait_name:
		"fork":      # one line splitting into three
			item.draw_line(center + Vector2(0, h), center, color, width, true)
			for x in [-h, 0.0, h]:
				item.draw_line(center, center + Vector2(x, -h), color, width, true)
		"bounce":    # two hops
			item.draw_arc(center + Vector2(-h * 0.5, h * 0.4), h * 0.5, PI, TAU, 10, color, width, true)
			item.draw_arc(center + Vector2(h * 0.5, h * 0.4), h * 0.5, PI, TAU, 10, color, width, true)
		"trail":     # dashes one after another
			for i in 3:
				item.draw_line(center + Vector2(-h + i * h * 0.75, 0), center + Vector2(-h + i * h * 0.75 + h * 0.45, 0), color, width * 1.3, true)
		"orbit":     # a ring with something going round it
			item.draw_arc(center, h * 0.8, 0.0, TAU, 20, color, width, true)
			item.draw_circle(center + Vector2(h * 0.8, 0).rotated(-0.8), maxf(h * 0.26, 1.0), color)
		"aura":      # a figure inside a ring
			item.draw_arc(center, h * 0.9, 0.0, TAU, 20, color, width * 0.8, true)
			item.draw_circle(center + Vector2(0, -h * 0.35), maxf(h * 0.18, 1.0), color)
			item.draw_line(center + Vector2(0, -h * 0.1), center + Vector2(0, h * 0.45), color, width, true)
		"return":    # a U-turn: up, over, and back down
			var r := h * 0.45
			var top := center + Vector2(0, -h * 0.2)
			item.draw_line(center + Vector2(-r, h), top + Vector2(-r, 0), color, width, true)
			item.draw_arc(top, r, PI, TAU, 10, color, width, true)
			var tip := center + Vector2(r, h * 0.7)
			item.draw_line(top + Vector2(r, 0), tip, color, width, true)
			item.draw_line(tip, tip + Vector2(-h * 0.3, -h * 0.32), color, width, true)
			item.draw_line(tip, tip + Vector2(h * 0.3, -h * 0.32), color, width, true)
		"pull":      # arrows pointing in to a dot
			item.draw_circle(center, maxf(h * 0.2, 1.0), color)
			for k in 4:
				var dir := Vector2.from_angle(TAU * k / 4.0 + PI / 4.0)
				var tip := center + dir * h * 0.42
				item.draw_line(center + dir * h, tip, color, width, true)
				item.draw_line(tip, tip + dir.rotated(0.6) * h * 0.32, color, width, true)
				item.draw_line(tip, tip + dir.rotated(-0.6) * h * 0.32, color, width, true)
		"shatter":   # a dot with shards flying out of it
			item.draw_circle(center, maxf(h * 0.22, 1.0), color)
			for k in 6:
				var dir := Vector2.from_angle(TAU * k / 6.0 - PI / 2.0)
				item.draw_line(center + dir * h * 0.5, center + dir * h, color, width, true)
		"delay":     # an hourglass
			var w := h * 0.75
			item.draw_polyline(PackedVector2Array([center + Vector2(-w, -h), center + Vector2(w, -h), center + Vector2(-w, h),
				center + Vector2(w, h), center + Vector2(-w, -h)]), color, width, true)
		"siphon":    # a drop (mana) with an arrow curling in to it
			var drop := center + Vector2(h * 0.25, h * 0.1)
			item.draw_arc(drop + Vector2(0, h * 0.2), h * 0.42, -0.2, PI + 0.2, 10, color, width, true)
			item.draw_line(drop + Vector2(-h * 0.41, h * 0.12), drop + Vector2(0, -h * 0.65), color, width, true)
			item.draw_line(drop + Vector2(h * 0.41, h * 0.12), drop + Vector2(0, -h * 0.65), color, width, true)
			item.draw_line(center + Vector2(-h, -h * 0.6), center + Vector2(-h * 0.35, h * 0.0), color, width * 0.8, true)
			item.draw_line(center + Vector2(-h * 0.35, 0), center + Vector2(-h * 0.62, -h * 0.05), color, width * 0.8, true)
			item.draw_line(center + Vector2(-h * 0.35, 0), center + Vector2(-h * 0.4, -h * 0.28), color, width * 0.8, true)
		"comet":     # an arc up and over, its head coming straight down onto the ground
			var base := center + Vector2(0, h * 0.55)
			item.draw_arc(base, h * 0.8, PI, TAU, 14, color, width, true)
			var tip := base + Vector2(h * 0.8, h * 0.3)
			item.draw_line(base + Vector2(h * 0.8, 0), tip, color, width, true)
			item.draw_line(tip, tip + Vector2(-h * 0.32, -h * 0.36), color, width, true)
			item.draw_line(tip, tip + Vector2(h * 0.32, -h * 0.36), color, width, true)
			item.draw_line(center + Vector2(-h, h * 0.95), center + Vector2(h, h * 0.95), color, width * 0.7, true)
		"mirror":    # two arrows back to back, pointing apart, either side of a line
			item.draw_line(center + Vector2(0, -h), center + Vector2(0, h), color, width * 0.8, true)
			for side in [-1.0, 1.0]:
				var base := center + Vector2(side * h * 0.25, 0)
				var tip := center + Vector2(side * h * 1.05, 0)
				item.draw_line(base, tip, color, width, true)
				item.draw_line(tip, tip + Vector2(-side * h * 0.38, -h * 0.36), color, width, true)
				item.draw_line(tip, tip + Vector2(-side * h * 0.38, h * 0.36), color, width, true)
		"scatter":   # a dot with five smaller dots in a ring around it
			item.draw_circle(center, maxf(h * 0.22, 1.0), color)
			for k in 5:
				item.draw_circle(center + Vector2.from_angle(TAU * k / 5.0 - PI / 2.0) * h * 0.78, maxf(h * 0.15, 1.0), color)
		"grow":      # a wedge widening from a point to an arc: the further it goes, the wider
			var tip := center + Vector2(-h * 0.9, h * 0.0)
			var spread := 0.55   # half the wedge's angle, in radians
			var far := h * 1.75
			item.draw_circle(tip, maxf(h * 0.16, 1.0), color)
			item.draw_line(tip, tip + Vector2.from_angle(-spread) * far, color, width, true)
			item.draw_line(tip, tip + Vector2.from_angle(spread) * far, color, width, true)
			item.draw_arc(tip, far, -spread, spread, 12, color, width * 1.3, true)
			item.draw_arc(tip, far * 0.55, -spread, spread, 8, color, width * 0.8, true)
		"sentry":    # a diamond (the rune that stays) firing three short darts up and out
			var gem := center + Vector2(0, h * 0.45)
			var g := h * 0.38
			item.draw_polyline(PackedVector2Array([gem + Vector2(0, -g), gem + Vector2(g, 0), gem + Vector2(0, g), gem + Vector2(-g, 0), gem + Vector2(0, -g)]), color, width, true)
			for k in 3:
				var dir := Vector2.from_angle(-PI / 2.0 + (k - 1) * 0.7)
				item.draw_line(gem + dir * h * 0.6, gem + dir * h * 1.35, color, width, true)
		"curse":     # a crossed-out mark
			item.draw_line(center + Vector2(-h, -h) * 0.75, center + Vector2(h, h) * 0.75, color, width, true)
			item.draw_line(center + Vector2(h, -h) * 0.75, center + Vector2(-h, h) * 0.75, color, width, true)
			item.draw_arc(center, h * 0.95, 0.0, TAU, 20, color, width * 0.7, true)


static func glyph(item: CanvasItem, rune: String, center: Vector2, size: float, color: Color, width: float) -> void:
	item.draw_polyline(InkReader.glyph_points(rune, center, size), color, width, true)


static func arrow(item: CanvasItem, tail: Vector2, tip: Vector2, color: Color, width: float) -> void:
	item.draw_line(tail, tip, color, width, true)
	var back := (tail - tip).normalized() * maxf(width * 3.6, 7.0)
	item.draw_polyline(PackedVector2Array([tip + back.rotated(0.5), tip, tip + back.rotated(-0.5)]), color, width, true)


static func dashed_circle(item: CanvasItem, center: Vector2, radius: float, color: Color, width: float) -> void:
	var dashes := maxi(8, int(radius * 0.5))
	for i in dashes:
		var start := TAU * i / dashes
		item.draw_arc(center, radius, start, start + TAU / dashes * 0.55, 6, color, width, true)
