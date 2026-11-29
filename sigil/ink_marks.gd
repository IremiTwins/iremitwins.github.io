class_name InkMarks
extends RefCounted
## Finding and changing marks on the board, split out of sigil/ink_reader.gd (which reads
## marks into a recipe and makes them): the mark under the mouse (right click erases it), which
## line out or row is under it and its place in the recipe (dragging turns it), and putting a
## stamp in or taking it out. The board calls these (sigil/board_mouse.gd, sigil/board_ink.gd,
## sigil/seal_pieces.gd).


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
	return marks + [InkReader.stamp(trait_name, middle + Vector2((count - 2) * 30.0, reach * 0.76))]
