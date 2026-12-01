class_name InkReader
extends RefCounted
## Turns freehand drawing into a seal's recipe.
##
## Two steps:
##   1. classify(stroke)  says what one stroke looks like, by shape alone:
##                        a loop, a straight line, a dot, an essence glyph,
##                        or a smudge (nothing recognisable).
##   2. read(marks)       decides what each mark means from where it sits:
##                        the biggest loop is the seal's circle; inside it, a
##                        glyph is an essence, a big loop is a ward ring, a
##                        small loop is an eye, a dot is a pulse; a line
##                        across its edge is an arrow and a line right
##                        through it is a row.
##
## Order never matters: marks can be drawn in any sequence, and a mark with no
## meaning yet (a line before there is a circle) simply waits.
## A stroke that matches nothing stays a smudge. It is never guessed.
##
## All coordinates are in "canvas units": the drawing area is CANVAS x CANVAS,
## and up on the canvas means "the way the mage is looking".

const CANVAS := 400.0
const SAMPLE_POINTS := 40
## How different a stroke may be from a glyph's shape and still count (lower = stricter).
const MATCH_THRESHOLD := 0.19
## A stroke is a line when its ends are at least this fraction of its length apart.
const STRAIGHTNESS := 0.9
## A line within this many degrees of straight up counts as straight up.
const AIM_SNAP_DEGREES := 12.0

## A glyph must also beat the next-best glyph by this factor, or it stays a smudge.
const MATCH_MARGIN := 0.82
## Strokes smaller than this are dots.
const DOT_SIZE := 10.0

## The shape of each essence glyph, in a 1 x 1 box (y down). A glyph may have
## more than one accepted way to draw it. Each is a little picture of the thing.
static var GLYPH_SHAPES := {
	# Fire: a flame's peak.
	"fire": [[Vector2(0.0, 1.0), Vector2(0.5, 0.0), Vector2(1.0, 1.0)]],
	# Frost: an icicle, hanging down.
	"frost": [[Vector2(0.0, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.0)]],
	# Water: a wave, starting with either a crest or a dip.
	"water": [_wave(1.0), _wave(-1.0)],
	# Wind: a gust that curls over on itself, looping above or below.
	"wind": [_curl(1.0), _curl(-1.0)],
	# Lightning: a jagged bolt, leaning either way.
	"lightning": [
		[Vector2(0.7, 0.0), Vector2(0.2, 0.55), Vector2(0.8, 0.45), Vector2(0.3, 1.0)],
		[Vector2(0.3, 0.0), Vector2(0.8, 0.55), Vector2(0.2, 0.45), Vector2(0.7, 1.0)],
	],
	# Earth: mountains, two peaks.
	"earth": [[Vector2(0.0, 1.0), Vector2(0.25, 0.0), Vector2(0.5, 0.62), Vector2(0.75, 0.0), Vector2(1.0, 1.0)]],
}

static var _templates: Dictionary = {}
static var _next_id := 1


# --- Glyph shapes that are curves ------------------------------------------------

static func _wave(up: float) -> Array:
	var points: Array = []
	for i in 17:
		var t := i / 16.0
		points.append(Vector2(t, 0.5 - up * 0.24 * sin(TAU * t)))
	return points


static func _curl(up: float) -> Array:
	var points: Array = []
	for i in 25:
		var t := i / 24.0
		# A line that doubles back on itself at its peak, making one loop.
		points.append(Vector2(t + 0.3 * sin(TAU * t), 0.5 - up * 0.3 * (1.0 - cos(TAU * t))))
	return points


# --- Geometry helpers ---------------------------------------------------------

static func _path_length(points: Array) -> float:
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i].distance_to(points[i - 1])
	return length


## Returns `count` points spaced evenly along the stroke.
static func _resample(points: Array, count: int) -> Array:
	var interval := _path_length(points) / (count - 1)
	var out: Array = [points[0]]
	if interval <= 0.0:
		while out.size() < count:
			out.append(points[0])
		return out
	var pts: Array = points.duplicate()
	var travelled := 0.0
	var i := 1
	while i < pts.size():
		var step: float = pts[i].distance_to(pts[i - 1])
		if travelled + step >= interval and step > 0.0:
			var t := (interval - travelled) / step
			var q: Vector2 = pts[i - 1].lerp(pts[i], t)
			out.append(q)
			pts.insert(i, q)
			travelled = 0.0
		else:
			travelled += step
		i += 1
	while out.size() < count:
		out.append(pts[pts.size() - 1])
	return out.slice(0, count)


static func _bounds(points: Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box


## Moves the stroke to the origin and scales it to size 1, so only its shape is left.
static func _normalize(points: Array) -> Array:
	var box := _bounds(points)
	var size := maxf(maxf(box.size.x, box.size.y), 0.0001)
	var center := box.get_center()
	return points.map(func(p): return (p - center) / size)


static func _templates_for(rune: String) -> Array:
	if not _templates.has(rune):
		_templates[rune] = GLYPH_SHAPES[rune].map(func(shape): return _normalize(_resample(shape, SAMPLE_POINTS)))
	return _templates[rune]


## The clean shape of a glyph, centred on `center` and `size` wide. Used for drawing.
static func glyph_points(rune: String, center: Vector2, size: float) -> PackedVector2Array:
	var shape: Array = GLYPH_SHAPES[rune][0]
	var box := _bounds(shape)
	var scale := size / maxf(maxf(box.size.x, box.size.y), 0.0001)
	var out := PackedVector2Array()
	for p in shape:
		out.append(center + (p - box.get_center()) * scale)
	return out


# --- Step 1: one stroke -> one mark --------------------------------------------

## Finds the essence glyph whose shape is closest to the stroke (drawn in either direction).
## Returns {"rune", "score", "next"}: the best glyph, how far off it is, and how far off the runner-up glyph is.
static func recognize(stroke: Array) -> Dictionary:
	var forward := _normalize(_resample(stroke, SAMPLE_POINTS))
	var backward := forward.duplicate()
	backward.reverse()
	var scores := {}
	for rune in GLYPH_SHAPES:
		scores[rune] = INF
		for template in _templates_for(rune):
			var a := 0.0
			var b := 0.0
			for i in SAMPLE_POINTS:
				a += forward[i].distance_to(template[i])
				b += backward[i].distance_to(template[i])
			scores[rune] = minf(scores[rune], minf(a, b) / SAMPLE_POINTS)
	var ranked: Array = scores.keys()
	ranked.sort_custom(func(x, y): return scores[x] < scores[y])
	return {"rune": ranked[0], "score": scores[ranked[0]], "next": scores[ranked[1]]}


## Reads one stroke (an Array of Vector2 in canvas units) by its shape.
##   loop:   {"k": "loop", "c": centre, "r": radius}
##   line:   {"k": "line", "a": one end, "b": other end}
##   dot:    {"k": "dot", "c": centre}
##   glyph:  {"k": "glyph", "rune": essence, "c": centre, "s": size}
##   smudge: {"k": "smudge", "pts": the raw stroke}
static func classify(stroke: Array) -> Dictionary:
	if stroke.is_empty():
		return {}
	var length := _path_length(stroke)
	var box := _bounds(stroke)
	var size := maxf(box.size.x, box.size.y)
	var first: Vector2 = stroke[0]
	var last: Vector2 = stroke[stroke.size() - 1]
	var gap := first.distance_to(last)
	var mark: Dictionary
	if size < DOT_SIZE:
		mark = {"k": "dot", "c": box.get_center()}
	elif size >= 18.0 and gap < 0.3 * size and length > 2.3 * size:
		# A closed loop: the ends nearly meet and the path goes well around its own size.
		# Its box gives the centre and size; that stays true even if the hand overshoots the start.
		mark = {"k": "loop", "c": box.get_center(), "r": (box.size.x + box.size.y) / 4.0}
	elif gap >= STRAIGHTNESS * length:
		mark = {"k": "line", "a": first, "b": last}
	else:
		var hit := recognize(stroke)
		if hit["score"] < MATCH_THRESHOLD and hit["score"] < hit["next"] * MATCH_MARGIN:
			mark = {"k": "glyph", "rune": hit["rune"], "c": box.get_center(), "s": maxf(12.0, size)}
		else:
			mark = {"k": "smudge", "pts": stroke.duplicate()}
	return with_id(mark)


## Gives a mark its id. Every mark needs one.
static func with_id(mark: Dictionary) -> Dictionary:
	mark["id"] = _next_id
	_next_id += 1
	return mark


## A chained seal: slot number `slot` (counting from 0) stamped at `at`.
static func token(slot: int, at: Vector2) -> Dictionary:
	return with_id({"k": "token", "slot": slot, "c": at})


## One of the stamped behaviour marks (see Seal.TRAITS). Stamped, like a chained seal, not drawn.
static func stamp(trait_name: String, at: Vector2) -> Dictionary:
	return with_id({"k": "stamp", "name": trait_name, "c": at})


# --- Step 2: all marks -> a recipe ----------------------------------------------
# In sigil/ink_recipe.gd (run 225); InkReader.read is the way in, as before.

## Reads the whole drawing: what it means as a seal (see InkRecipe.read).
static func read(marks: Array) -> Dictionary:
	return InkRecipe.read(marks)
