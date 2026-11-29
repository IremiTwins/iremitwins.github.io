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


## The index of the mark in `marks` nearest to `p` (canvas units), if one is within
## `reach`; else -1. (The board's right click erases it.)
static func nearest_mark(marks: Array, p: Vector2, reach := 14.0) -> int:
	var best := -1
	var best_distance := reach
	for i in marks.size():
		var mark: Dictionary = marks[i]
		var d := INF
		match mark["k"]:
			"loop":
				d = absf(p.distance_to(mark["c"]) - mark["r"])
			"glyph":
				d = maxf(0.0, p.distance_to(mark["c"]) - mark["s"] / 2.0)
			"dot":
				d = maxf(0.0, p.distance_to(mark["c"]) - 4.0)
			"token":
				d = maxf(0.0, p.distance_to(mark["c"]) - SealArt.TOKEN_SIZE / 2.0)
			"line":
				d = Geometry2D.get_closest_point_to_segment(p, mark["a"], mark["b"]).distance_to(p)
			"smudge":
				for q in mark["pts"]:
					d = minf(d, p.distance_to(q))
		if d < best_distance:
			best_distance = d
			best = i
	return best


## Mark number `upto` of `marks` is the how-many-th (from 0) mark with role `role`?
static func line_index(marks: Array, roles: Dictionary, upto: int, role: String) -> int:
	var count := 0
	for i in upto:
		if roles.get(marks[i]["id"], "") == role:
			count += 1
	return count


## Which line out or row of `marks` is under `p` (canvas units), as {"list": "arrows" or
## "rows", "i": its place in that list of the recipe}, or {} if none. `roles` is what
## read() said each mark is. (The board drags it to turn it.)
static func line_near(marks: Array, roles: Dictionary, p: Vector2) -> Dictionary:
	var seen := {"arrow": 0, "row": 0}
	for mark in marks:
		var role: String = roles.get(mark["id"], "")
		if not role in seen:
			continue
		if mark["k"] == "line" and Geometry2D.get_closest_point_to_segment(p, mark["a"], mark["b"]).distance_to(p) < 13.0:
			return {"list": "arrows" if role == "arrow" else "rows", "i": seen[role]}
		seen[role] += 1
	return {}


## `marks` with the stamp `trait_name` taken out if it is there, or put in (in a row along
## the bottom of `ring`, the seal's circle from read(), or of the canvas without one).
static func toggle_stamp(marks: Array, ring, trait_name: String) -> Array:
	var is_it := func(mark): return mark["k"] == "stamp" and mark["name"] == trait_name
	if marks.any(is_it):
		return marks.filter(func(mark): return not is_it.call(mark))
	var count := marks.filter(func(mark): return mark["k"] == "stamp").size()
	var middle: Vector2 = ring["c"] if ring != null else Vector2(200, 208)
	var reach: float = ring["r"] if ring != null else 118.0
	return marks + [stamp(trait_name, middle + Vector2((count - 2) * 30.0, reach * 0.76))]


## A chained seal: slot number `slot` (counting from 0) stamped at `at`.
static func token(slot: int, at: Vector2) -> Dictionary:
	return with_id({"k": "token", "slot": slot, "c": at})


## One of the stamped behaviour marks (see Seal.TRAITS). Stamped, like a chained seal, not drawn.
static func stamp(trait_name: String, at: Vector2) -> Dictionary:
	return with_id({"k": "stamp", "name": trait_name, "c": at})


# --- Step 2: all marks -> a recipe ----------------------------------------------

## Reads the whole drawing.
## Returns:
##   "recipe"  the seal's recipe (see seal.gd), or null while there is no circle
##   "roles"   {mark id -> "ring" | "ward" | "eye" | "essence" | "arrow" | "row" | "dot" | "token"
##              | "head" | "unused" | "smudge"}
##   "notes"   plain sentences about what is missing or ignored
##   "ring"    the circle's mark, or null
static func read(marks: Array) -> Dictionary:
	var roles := {}
	var notes: Array = []
	var loops: Array = marks.filter(func(m): return m["k"] == "loop")
	var smudges := 0
	for mark in marks:
		roles[mark["id"]] = "unused"
		if mark["k"] == "smudge":
			roles[mark["id"]] = "smudge"
			smudges += 1

	if loops.is_empty():
		if not marks.is_empty():
			notes.append("Start with a circle. Magic only works inside one.")
		_note_smudges(notes, smudges)
		return {"recipe": null, "roles": roles, "notes": notes, "ring": null}

	# The biggest loop is the seal's circle.
	loops.sort_custom(func(a, b): return a["r"] > b["r"])
	var ring: Dictionary = loops[0]
	var center: Vector2 = ring["c"]
	var radius: float = ring["r"]
	roles[ring["id"]] = "ring"
	var recipe := Seal.empty_recipe()

	# A loop inside the circle: big = a ward ring, small = an eye.
	var stray := {"loops": 0, "lines": 0, "outside": 0}
	for loop in loops.slice(1):
		if center.distance_to(loop["c"]) + loop["r"] > radius * 1.08:
			stray["loops"] += 1
		elif loop["r"] >= radius * 0.3:
			roles[loop["id"]] = "ward"
			recipe["ward"] = true
		else:
			roles[loop["id"]] = "eye"
			recipe["eye"] = true
	if stray["loops"] > 0:
		notes.append("A second circle only counts when it sits inside the first.")

	# A line with one end inside the circle is an arrow. A line right through it is a row.
	var arrow_tips: Array = []
	var loose_lines: Array = []
	for mark in marks:
		if mark["k"] != "line":
			continue
		var a_inside: bool = mark["a"].distance_to(center) < radius
		var b_inside: bool = mark["b"].distance_to(center) < radius
		if a_inside != b_inside:
			var tail: Vector2 = mark["a"] if a_inside else mark["b"]
			var tip: Vector2 = mark["b"] if a_inside else mark["a"]
			roles[mark["id"]] = "arrow"
			recipe["arrows"].append(_angle_from_up(tip - tail, 180.0))
			arrow_tips.append(tip)
		elif not a_inside and Geometry2D.get_closest_point_to_segment(center, mark["a"], mark["b"]).distance_to(center) < radius * 0.8:
			roles[mark["id"]] = "row"
			recipe["rows"].append(_angle_from_up(mark["b"] - mark["a"], 90.0))
		else:
			loose_lines.append(mark)

	# People draw arrowheads. Short strokes right at an arrow's tip are part of the arrow.
	var head_reach: float = radius * 0.3
	for mark in loose_lines:
		if _near_any(mark["a"], arrow_tips, head_reach) or _near_any(mark["b"], arrow_tips, head_reach):
			roles[mark["id"]] = "head"
		else:
			stray["lines"] += 1
	if stray["lines"] > 0:
		notes.append("A line only does something when it crosses the edge of the circle.")

	# Glyphs, dots and chained seals count when they are inside the circle.
	var kinds: Array = []      # the different essences so far, in the order they were drawn
	var extra_kinds := 0
	for mark in marks:
		if not mark["k"] in ["glyph", "dot", "token", "stamp"]:
			continue
		var inside: bool = mark["c"].distance_to(center) < radius
		if mark["k"] == "glyph" and not inside and _near_any(mark["c"], arrow_tips, head_reach + mark["s"] * 0.5):
			roles[mark["id"]] = "head"
		elif not inside:
			stray["outside"] += 1
		elif mark["k"] == "glyph":
			# Two different essences blend. A third kind has nothing to blend with and is left out.
			if not mark["rune"] in kinds and kinds.size() >= 2:
				extra_kinds += 1
				continue
			if not mark["rune"] in kinds:
				kinds.append(mark["rune"])
			roles[mark["id"]] = "essence"
			recipe[mark["rune"]] += 1
		elif mark["k"] == "dot":
			roles[mark["id"]] = "dot"
			recipe["dots"] += 1
		elif mark["k"] == "stamp":
			if not recipe[mark["name"]]:   # a second stamp of the same kind adds nothing
				roles[mark["id"]] = "stamp"
				recipe[mark["name"]] = true
		else:
			roles[mark["id"]] = "token"
			recipe["tokens"].append(mark["slot"])
	if extra_kinds > 0:
		notes.append("A seal blends two essences at most. The third kind is left out (grey).")
	if stray["outside"] > 0:
		notes.append("Marks outside the circle do nothing.")

	if not Seal.is_complete(recipe):
		notes.push_front("The circle is empty. Draw an essence inside it.")
	_note_smudges(notes, smudges)
	return {"recipe": recipe, "roles": roles, "notes": notes, "ring": ring}


## The angle of a direction on the canvas, in whole degrees: 0 = up, + = to the right.
## The result is folded into -limit..limit (use 90 for a line that has no front or back).
static func _angle_from_up(direction: Vector2, limit: float) -> float:
	var angle := rad_to_deg(atan2(direction.x, -direction.y))
	if limit < 180.0:
		angle = wrapf(angle, -limit, limit)
	if absf(angle) < AIM_SNAP_DEGREES:
		return 0.0
	if limit < 180.0 and absf(angle) > limit - AIM_SNAP_DEGREES:
		return limit  # near enough to straight across
	return snappedf(angle, 1.0)


static func _near_any(point: Vector2, others: Array, reach: float) -> bool:
	for other in others:
		if point.distance_to(other) <= reach:
			return true
	return false


static func _note_smudges(notes: Array, count: int) -> void:
	if count > 0:
		notes.append("%d stroke%s didn't read as anything (grey). Right-click to erase." % [count, "s" if count > 1 else ""])


# --- The other direction: a recipe -> tidy ink ------------------------------------

## Lays a recipe out as clean marks, as if it had been drawn perfectly.
## Used for the spells the mage starts with, so each is an example to learn from.
static func ink_for(recipe: Dictionary) -> Array:
	var marks: Array = []
	var center := Vector2(CANVAS / 2.0, CANVAS / 2.0 + 8.0)
	var radius := 118.0
	marks.append(with_id({"k": "loop", "c": center, "r": radius}))
	if recipe["ward"]:
		marks.append(with_id({"k": "loop", "c": center, "r": radius * 0.68}))
	var essences: Array = []
	for essence in Seal.ESSENCES:
		for i in recipe[essence]:
			essences.append(essence)
	var glyph_size := minf(42.0, 132.0 / maxf(essences.size(), 1.0))
	for i in essences.size():
		var x := (i - (essences.size() - 1) / 2.0) * glyph_size * 1.2
		marks.append(with_id({"k": "glyph", "rune": essences[i], "c": center + Vector2(x, -4.0), "s": glyph_size}))
	for i in recipe["dots"]:
		marks.append(with_id({"k": "dot", "c": center + Vector2((i - (recipe["dots"] - 1) / 2.0) * 16.0, 44.0)}))
	if recipe["eye"]:
		marks.append(with_id({"k": "loop", "c": center + Vector2(0.0, -48.0), "r": 11.0}))
	for i in recipe["tokens"].size():
		marks.append(token(recipe["tokens"][i], center + Vector2(-44.0 + i * 30.0, 62.0)))
	var stamps: Array = Seal.TRAITS.keys().filter(func(name): return recipe.get(name, false))
	for i in stamps.size():
		marks.append(stamp(stamps[i], center + Vector2((i - (stamps.size() - 1) / 2.0) * 30.0, 90.0)))
	for angle in recipe["arrows"]:
		var out := Vector2(sin(deg_to_rad(angle)), -cos(deg_to_rad(angle)))
		marks.append(with_id({"k": "line", "a": center + out * radius * 0.78, "b": center + out * radius * 1.5}))
	for angle in recipe["rows"]:
		var along := Vector2(sin(deg_to_rad(angle)), -cos(deg_to_rad(angle)))
		var aside := along.orthogonal() * radius * 0.5  # off-centre, clear of the essences
		marks.append(with_id({"k": "line", "a": center + aside - along * radius * 1.3, "b": center + aside + along * radius * 1.3}))
	return marks
