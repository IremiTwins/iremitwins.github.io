extends SceneTree
# Draws seals as simulated hand strokes and checks they read back as the same recipe.
# Run from the project folder:  godot --headless --path . -s tests/test_ink.gd

var failures := 0

func check(label: String, ok: bool, detail: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + "  " + detail)
	if not ok:
		failures += 1

func recipes() -> Dictionary:
	return {
		"fire burst": Seal.recipe({"fire": 1}),
		"wind burst": Seal.recipe({"wind": 1}),
		"earth burst": Seal.recipe({"earth": 1}),
		"fire bolt": Seal.recipe({"fire": 1, "arrows": [0.0]}),
		"big fire bolt": Seal.recipe({"fire": 3, "arrows": [0.0]}),
		"storm bolt": Seal.recipe({"water": 1, "lightning": 1, "arrows": [0.0]}),
		"flash freeze": Seal.recipe({"water": 2, "frost": 1}),
		"three-way fan": Seal.recipe({"fire": 1, "arrows": [-40.0, 0.0, 40.0]}),
		"behind you": Seal.recipe({"wind": 2, "arrows": [180.0]}),
		"ward at feet": Seal.recipe({"frost": 1, "ward": true}),
		"fire ward ahead": Seal.recipe({"fire": 2, "ward": true, "arrows": [0.0]}),
		"stone wall": Seal.recipe({"earth": 1, "rows": [90.0], "arrows": [0.0]}),
		"fire lane": Seal.recipe({"fire": 1, "rows": [0.0]}),
		"pulsing frost": Seal.recipe({"frost": 1, "dots": 2, "arrows": [0.0]}),
		"seeking spark": Seal.recipe({"lightning": 1, "eye": true, "arrows": [0.0]}),
		"everything": Seal.recipe({"water": 1, "fire": 1, "ward": true, "eye": true, "dots": 1, "rows": [45.0], "arrows": [-30.0, 30.0]}),
	}

## A hand-drawn version of one tidy mark. `wobble` is how shaky the hand is.
func stroke_for(mark: Dictionary, rng: RandomNumberGenerator, wobble: float) -> Array:
	var pts: Array = []
	match mark["k"]:
		"loop":
			var start := rng.randf() * TAU
			var squash := 1.0 + (rng.randf() - 0.5) * wobble * 2.0
			for i in 49:  # slightly open or overshooting
				var a := start + TAU * (i / 48.0) * (0.96 + rng.randf() * 0.08)
				var r: float = mark["r"] * (1.0 + (rng.randf() - 0.5) * wobble)
				pts.append(mark["c"] + Vector2(cos(a), sin(a) * squash) * r)
		"line":
			var bend := Vector2(mark["b"] - mark["a"]).orthogonal() * (rng.randf() - 0.5) * wobble
			for i in 13:
				var t := i / 12.0
				pts.append(mark["a"].lerp(mark["b"], t) + bend * sin(t * PI)
					+ Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * 30.0 * wobble)
		"dot":
			pts = [mark["c"], mark["c"] + Vector2(rng.randf() * 3.0, rng.randf() * 3.0)]
		"glyph":
			var shape := InkReader.glyph_points(mark["rune"], mark["c"], mark["s"])
			var skew := Vector2(1.0 + (rng.randf() - 0.5) * wobble * 3.0, 1.0 + (rng.randf() - 0.5) * wobble * 3.0)
			var steps := 6 if shape.size() < 8 else 2
			for i in range(1, shape.size()):
				for t in steps:
					var p: Vector2 = shape[i - 1].lerp(shape[i], float(t) / steps)
					p = mark["c"] + (p - mark["c"]) * skew
					pts.append(p + Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * mark["s"] * wobble)
			pts.append(shape[shape.size() - 1])
	if rng.randf() < 0.5:
		pts.reverse()
	return pts

func same_angles(a: Array, b: Array, period: float) -> bool:
	if a.size() != b.size():
		return false
	var x: Array = a.duplicate(); x.sort()
	var y: Array = b.duplicate(); y.sort()
	for i in x.size():
		if absf(wrapf(x[i] - y[i], -period / 2.0, period / 2.0)) > 14.0:
			return false
	return true

func same_recipe(a, b) -> bool:
	if a == null or b == null:
		return false
	for essence in Seal.ESSENCES:
		if a[essence] != b[essence]:
			return false
	return a["ward"] == b["ward"] and a["eye"] == b["eye"] and a["dots"] == b["dots"] and a["tokens"] == b["tokens"] \
		and same_angles(a["arrows"], b["arrows"], 360.0) and same_angles(a["rows"], b["rows"], 180.0)

func _initialize() -> void:
	var all := recipes()
	for name in all:
		print("%-20s cost %3d   %s" % [name, Seal.cost(all[name]), SealWords.describe(all[name])])

	# Each glyph on its own, drawn shakily many times: how often is it read right, wrong, or left grey?
	for wobble in [0.08, 0.16]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var worst := ""
		var wrong_total := 0
		for essence in InkReader.GLYPH_SHAPES:
			var right := 0
			var wrong := {}
			for trial in 300:
				var mark := InkReader.classify(stroke_for({"k": "glyph", "rune": essence, "c": Vector2(200, 200), "s": 30.0 + rng.randf() * 40.0}, rng, wobble))
				if mark.get("k", "") == "glyph" and mark["rune"] == essence:
					right += 1
				elif mark.get("k", "") != "smudge":
					var seen: String = mark.get("rune", mark.get("k", "nothing"))
					wrong[seen] = wrong.get(seen, 0) + 1
					wrong_total += 1
			print("INFO  wobble %.2f  %-10s right %3d/300   read as something else: %s" % [wobble, essence, right, wrong])
			if wobble <= 0.08 and right < 285:
				worst = essence
		if wobble <= 0.08:
			check("every glyph reads right at least 95% of the time at wobble 0.08, and is almost never misread", worst == "" and wrong_total <= 6, "worst=%s misread=%d" % [worst, wrong_total])

	# Tidy ink reads back exactly, and so does ink drawn by a shakier and shakier hand.
	for wobble in [0.0, 0.06, 0.12, 0.18]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var right := 0
		var total := 0
		var wrong := 0   # read as a DIFFERENT complete spell (the bad kind of miss)
		var first_miss := ""
		for trial in 60:
			for name in all:
				var tidy := InkWriter.ink_for(all[name])
				tidy.shuffle()  # drawing order must not matter
				var drawn: Array = []
				for mark in tidy:
					var read_mark := InkReader.classify(stroke_for(mark, rng, wobble))
					if not read_mark.is_empty():
						drawn.append(read_mark)
				var got = InkReader.read(drawn)["recipe"]
				total += 1
				if same_recipe(got, all[name]):
					right += 1
				else:
					if Seal.is_complete(got):
						wrong += 1
					if first_miss == "":
						first_miss = "%s -> %s" % [name, got]
		var line := "wobble %.2f: %d/%d seals read back right; %d read as a different spell" % [wobble, right, total, wrong]
		if wobble <= 0.06:
			check(line, right == total, first_miss)
		else:
			print("INFO  " + line + ("   e.g. " + first_miss if first_miss != "" else ""))

	# Hand-drawn arrowheads are accepted, not misread.
	var seal := InkWriter.ink_for(all["fire bolt"])
	var tip: Vector2 = seal[seal.size() - 1]["b"]
	seal.append(InkReader.classify([tip + Vector2(-16, 20), tip + Vector2(-8, 10), tip]))   # one side of the head
	seal.append(InkReader.classify([tip + Vector2(16, 20), tip + Vector2(8, 10), tip]))     # the other
	var with_head := InkReader.read(seal)
	check("two-stroke arrowhead is part of the arrow", same_recipe(with_head["recipe"], all["fire bolt"]) and with_head["notes"].is_empty(), str(with_head["notes"]))
	seal = InkWriter.ink_for(all["fire bolt"])
	seal.append(InkReader.classify(Array(InkReader.glyph_points("fire", tip + Vector2(0, 6), 30.0))))  # a ^ head
	with_head = InkReader.read(seal)
	check("a ^ drawn as an arrowhead is not counted as fire", same_recipe(with_head["recipe"], all["fire bolt"]), str(with_head["recipe"]))

	# Questions and ignored marks.
	check("no circle: asks for one", InkReader.read(InkWriter.ink_for(all["fire burst"]).slice(1))["notes"][0].begins_with("Start with a circle"))
	var empty := InkReader.read(InkWriter.ink_for(Seal.recipe({})))
	check("empty circle: asks what it holds, no spell", not Seal.is_complete(empty["recipe"]) and empty["notes"][0].begins_with("The circle is empty"))
	var scribble := InkReader.classify([Vector2(60, 300), Vector2(90, 330), Vector2(60, 340), Vector2(100, 300), Vector2(70, 310), Vector2(110, 350), Vector2(80, 300)])
	check("a scribble stays a smudge", scribble["k"] == "smudge")
	var inside_line := InkWriter.ink_for(all["fire burst"])
	inside_line.append(InkReader.classify([Vector2(150, 150), Vector2(180, 150), Vector2(210, 150)]))
	check("a line that doesn't cross the edge is ignored, with a note", same_recipe(InkReader.read(inside_line)["recipe"], all["fire burst"]) and InkReader.read(inside_line)["notes"].size() == 1)

	# Meaning: recipe -> spell tree.
	check("fire bolt tree", Runes.describe(Seal.to_tree(all["fire bolt"])) == "Bolt toward Gaze, on landing Infuse with Fire, into Orb around Landing", Runes.describe(Seal.to_tree(all["fire bolt"])))
	check("two essences blend into one element", Runes.describe(Seal.to_tree(all["storm bolt"])) == "Bolt toward Gaze, on landing Infuse with Storm pool, into Dome around Landing", Runes.describe(Seal.to_tree(all["storm bolt"])))
	check("a blend costs a little more than one essence at the same size", Seal.cost(all["storm bolt"]) > Seal.cost(Seal.recipe({"water": 2, "arrows": [0.0]})))

	# Blends: every pair of essences makes its own element, and every one is described.
	var blends := {}
	for a in Elements.ESSENCES:
		for b in Elements.ESSENCES:
			if a < b:
				var blend := Elements.blend_of(a, b)
				blends[blend] = true
				check("%s + %s blend, either way round, and can be taken apart again" % [a, b],
					blend != "" and blend == Elements.blend_of(b, a) and Elements.INFO.has(blend) and Runes.R.has(blend)
					and Elements.parts_of(blend) == Array([a, b]) and Seal.element_of(Seal.recipe({a: 1, b: 2})) == blend, blend)
	check("15 different blends", blends.size() == 15 and Elements.blend_of("fire", "fire") == "")
	var three := InkWriter.ink_for(Seal.recipe({"fire": 1, "water": 1}))
	three.append(InkReader.with_id({"k": "glyph", "rune": "earth", "c": Vector2(200, 250), "s": 30.0}))
	var three_read := InkReader.read(three)
	check("a third kind of essence is left out, with a note", Seal.element_of(three_read["recipe"]) == "steam" and three_read["recipe"]["earth"] == 0
		and three_read["roles"][three[three.size() - 1]["id"]] == "unused" and three_read["notes"].size() == 1, str(three_read["notes"]))
	check("a seal holding only another seal says so plainly", SealWords.describe(Seal.recipe({"tokens": [1], "arrows": [0.0]})) == "Nothing of its own happens where the bolt lands. But slot 2's seal goes off from there.", SealWords.describe(Seal.recipe({"tokens": [1], "arrows": [0.0]})))

	# The stamped marks. (Aura does its work with no line out, so it is checked on a burst.)
	for stamp in Seal.TRAITS:
		var stamped := Seal.recipe({"fire": 2, "arrows": [] if stamp == "aura" else [0.0], stamp: true})
		var back = InkReader.read(InkWriter.ink_for(stamped))["recipe"]
		check("%s: stamped on, read back, and described" % stamp, back[stamp] and back == stamped and Seal.cost(stamped) > Seal.cost(Seal.recipe({"fire": 2, "arrows": [] if stamp == "aura" else [0.0]}))
			and SealWords.describe(stamped) != SealWords.describe(Seal.recipe({"fire": 2, "arrows": [0.0]})), SealWords.describe(stamped))
	check("fork: the bolts that fly on are a size smaller and do not fork again", Runes.describe(Seal.to_tree(Seal.recipe({"fire": 2, "arrows": [0.0], "fork": true}))).count("Dart") == 1
		and Runes.describe(Seal.to_tree(Seal.recipe({"fire": 2, "arrows": [0.0], "fork": true}))).contains("Orb"))
	check("a stamp that needs a bolt says so when there is none", SealWords.describe(Seal.recipe({"fire": 1, "fork": true})).contains("needs a line out"))
	check("four marks make a vast burst", Seal.burst_radius(Seal.recipe({"fire": 4})) == 5.5 and SealWords.describe(Seal.recipe({"fire": 4})).contains("vast"))
	var garden := Seal.recipe({"lightning": 4, "ward": true, "eye": true, "rows": [90.0], "dots": 4, "arrows": [0.0]})
	check("a big stacked seal costs hundreds, not thousands", Seal.cost(garden) > 150 and Seal.cost(garden) < 700, str(Seal.cost(garden)))
	for example in Seal.EXAMPLES:
		var made := Seal.recipe(example["seal"].duplicate(true))
		check("example '%s' is a working seal that reads back as itself" % example["name"], Seal.to_tree(made) != null and Runes.hole_count(Seal.to_tree(made)) == 0 and InkReader.read(InkWriter.ink_for(made))["recipe"] == made, str(Seal.cost(made)))

	# Lessons: each lesson's own example passes it, and does not pass by accident on the first seal.
	for i in Tutorial.LESSONS.size():
		check("lesson %d's example passes it" % (i + 1), Tutorial.passes(i, Seal.recipe(Tutorial.LESSONS[i]["seal"])) and (i == 0 or not Tutorial.passes(i, Seal.recipe({"fire": 1}))))

	# Chained seals.
	var slots := [Seal.recipe({"wind": 1, "arrows": [0.0], "tokens": [1]}), Seal.recipe({"fire": 1, "arrows": [-90.0, 90.0]}), Seal.recipe({"frost": 1, "tokens": [2]})]
	var chained := Runes.describe(Seal.to_tree(slots[0], slots, null, [0]))
	check("a chained seal goes off from where the first lands", chained.contains("Dart from Landing, toward Ahead of Landing"), chained)
	check("chaining costs both seals and more", Seal.cost(slots[0], slots, 0) > Seal.cost(Seal.recipe({"wind": 1, "arrows": [0.0]})) + Seal.cost(slots[1]), "%d" % Seal.cost(slots[0], slots, 0))
	check("a seal that holds itself fizzles instead of looping", Runes.hole_count(Seal.to_tree(slots[2], slots, null, [2])) == 1)
	check("more marks, bigger burst", Seal.burst_radius(all["big fire bolt"]) > Seal.burst_radius(all["fire bolt"]) and Seal.cost(all["big fire bolt"]) > Seal.cost(all["fire bolt"]))
	check("three bolts cost more than one cast but less than three (stacking is cheap)", Seal.cost(all["three-way fan"]) < 3 * Seal.cost(all["fire bolt"]) and Seal.cost(all["three-way fan"]) > Seal.cost(all["fire bolt"]), "%d vs %d" % [Seal.cost(all["three-way fan"]), 3 * Seal.cost(all["fire bolt"])])

	# Finding the line under the mouse (the board drags lines with it; run 25 moved it here).
	var lined := InkWriter.ink_for(Seal.recipe({"fire": 1, "arrows": [-30.0, 30.0], "rows": [90.0]}))
	var read_lines := InkReader.read(lined)
	var found_lines: Array = []
	for n in lined.size():
		var mark: Dictionary = lined[n]
		var role: String = read_lines["roles"].get(mark["id"], "")
		if mark["k"] == "line" and role in ["arrow", "row"]:
			var at: Dictionary = InkMarks.line_near(lined, read_lines["roles"], (mark["a"] + mark["b"]) / 2.0)
			found_lines.append([at.get("list"), at.get("i"), InkMarks.line_index(lined, read_lines["roles"], n, role)])
	check("each line out and row is found under its middle, with its place in the recipe", found_lines.size() == 3 and found_lines.all(func(f): return f[1] == f[2]) and found_lines.filter(func(f): return f[0] == "arrows").size() == 2, str(found_lines))
	check("...and nothing is found far from every line", InkMarks.line_near(lined, read_lines["roles"], Vector2(-500, -500)).is_empty())

	# Stamping in ink mode (run 30 moved it here): a stamp goes in once, and a second press takes it out.
	var plain := InkWriter.ink_for(Seal.recipe({"fire": 1}))
	var plain_read := InkReader.read(plain)
	var with_delay := InkMarks.toggle_stamp(plain, plain_read["ring"], "delay")
	check("a stamp button puts its stamp into an ink seal", InkReader.read(with_delay)["recipe"]["delay"] and with_delay.size() == plain.size() + 1)
	var both := InkMarks.toggle_stamp(with_delay, plain_read["ring"], "orbit")
	check("...a second stamp sits beside it, and both count", InkReader.read(both)["recipe"]["delay"] and InkReader.read(both)["recipe"]["orbit"])
	var back_out := InkMarks.toggle_stamp(both, plain_read["ring"], "delay")
	check("...pressing it again takes it out, and only it", not InkReader.read(back_out)["recipe"]["delay"] and InkReader.read(back_out)["recipe"]["orbit"])

	print("FAILURES: ", failures)
	quit(failures)
