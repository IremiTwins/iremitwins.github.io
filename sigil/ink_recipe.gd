class_name InkRecipe
extends RefCounted
## Step 2 of reading a drawing (run 225, out of sigil/ink_reader.gd, which still answers to
## InkReader.read): all the marks, each already recognised (step 1, InkReader), become one
## seal's recipe: the biggest loop is the circle; loops inside it are a ward or an eye; a line
## with one end inside is an arrow and one right through is a row; glyphs, dots, chained
## seals and stamps count inside the circle. Says in plain words what is missing or ignored.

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
	if absf(angle) < InkReader.AIM_SNAP_DEGREES:
		return 0.0
	if limit < 180.0 and absf(angle) > limit - InkReader.AIM_SNAP_DEGREES:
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
