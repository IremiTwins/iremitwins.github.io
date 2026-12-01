extends SceneTree
# Checks the board's map from above (sigil/seal_map.gd, run 152): it shows the stamps (Orbit's
# eight turns, Mirror's copy behind, Fork's three bolts flying on, Scatter's ring, Return's
# bolt back, Comet's arc), and every seal, however big, is fitted inside the map.
#   godot --headless --path . -s tests/test_seal_map.gd
const BOX := Rect2(Vector2(900, 60), Vector2(150, 132))   ## the map's size on the board (inscription.gd MAP_WIDTH, MAP_HEIGHT)
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1


func measured(parts: Dictionary) -> SealMap.Pen:
	return SealMap.fitted(BOX, Seal.recipe(parts), 0, [])


func _initialize() -> void:
	var bolt := measured({"fire": 1, "arrows": [0.0]})
	check("a plain bolt: one burst, drawn at full size", bolt.bursts.size() == 1 and is_equal_approx(bolt.scale, SealMap.SCALE), "%d %.2f" % [bolt.bursts.size(), bolt.scale])
	check("...ahead of you", bolt.bursts[0][0].y < -SealMap.LOOK_DISTANCE + 0.1)
	var orbit := measured({"water": 1, "lightning": 1, "orbit": true})
	check("Orbit with no line out: eight bursts in a circle round you", orbit.bursts.size() == Runes.ORBIT_STEPS
		and orbit.bursts.all(func(b): return absf(b[0].length() - SealMap.BESIDE) < 0.01), str(orbit.bursts.size()))
	var lighthouse := measured({"fire": 2, "arrows": [0.0], "orbit": true})
	check("Orbit with a line out: eight bolts all the way round", lighthouse.bursts.size() == Runes.ORBIT_STEPS
		and lighthouse.bursts.any(func(b): return b[0].y > SealMap.LOOK_DISTANCE - 0.1))
	var mirror := measured({"frost": 1, "arrows": [0.0], "mirror": true})
	check("Mirror: a second copy straight behind you", mirror.bursts.size() == 2 and mirror.bursts[1][0].y > SealMap.LOOK_DISTANCE - 0.1)
	var fork := measured({"frost": 2, "arrows": [0.0], "fork": true})
	check("Fork: three smaller bursts further on", fork.bursts.size() == 4 and fork.bursts.slice(1).all(func(b): return b[1] < fork.bursts[0][1] and b[0].y < fork.bursts[0][0].y))
	var sentry := measured({"lightning": 2, "arrows": [0.0], "sentry": true})
	check("Sentry (run 223): its shots land as smaller bursts off to one side, one a beat", sentry.bursts.size() == 1 + Seal.SENTRY_SHOTS
		and sentry.bursts.slice(1).all(func(b): return b[1] < sentry.bursts[0][1] and absf(b[0].x - sentry.bursts[0][0].x) > 1.0), str(sentry.bursts.size()))
	var scatter := measured({"fire": 2, "arrows": [0.0], "scatter": true})
	check("Scatter: a ring of five smaller bursts round where it lands", scatter.bursts.size() == 1 + Seal.SCATTER_TURNS.size()
		and scatter.bursts.slice(1).all(func(b): return absf(b[0].distance_to(scatter.bursts[0][0]) - SealMap.BESIDE) < 0.01 and b[1] < scatter.bursts[0][1]))
	var back := measured({"fire": 2, "arrows": [0.0], "return": true})
	check("Return: a smaller burst a few steps in front of you", back.bursts.size() == 2 and absf(back.bursts[1][0].y + SealMap.RETURN_SHORT) < 0.01)
	check("Comet: its path is an arc, a plain bolt's is not", measured({"fire": 1, "arrows": [0.0], "comet": true}).arcs == 1 and bolt.arcs == 0)
	check("a ward with Fork waits where it is: no bolts fly on from it", measured({"fire": 1, "arrows": [0.0], "ward": true, "fork": true}).bursts.size() == 1)
	# Every example, and every stamp alone and with Orbit and Mirror at once, fits in the map.
	var seals: Array = Seal.EXAMPLES.map(func(e): return Seal.recipe(e["seal"]))
	for stamp in Seal.TRAITS:
		seals.append(Seal.recipe({"lightning": 4, "arrows": [-30.0, 0.0, 30.0], stamp: true}))
		seals.append(Seal.recipe({"fire": 3, "arrows": [0.0], stamp: true, "orbit": true, "mirror": true}))
	var outside: Array = []
	for recipe in seals:
		var pen := SealMap.fitted(BOX, recipe, 0, [])
		var low := pen.px(pen.low)
		var high := pen.px(pen.high)
		if low.x < BOX.position.x or low.y < BOX.position.y + SealMap.TOP_ROOM - 0.5 or high.x > BOX.end.x or high.y > BOX.end.y - SealMap.BOTTOM_ROOM + 0.5:
			outside.append("%s %s" % [low, high])
	check("every example and stamp fits inside the map, under its title", outside.is_empty(), str(outside))
	var everything := SealMap.fitted(BOX, Seal.recipe(Seal.EXAMPLES.back()["seal"]), 0, [])
	check("...a big seal by being drawn smaller", everything.scale < SealMap.SCALE, str(everything.scale))
	print("seal_map: %d failures" % failures)
	# Run 164: the map plays the spell in miniature, in the order it happens.
	check("a bolt plays as a flight, then its burst", bolt.steps.size() == 2 and bolt.steps[0][0] == "fly" and bolt.steps[1][0] == "burst", str(bolt.steps.map(func(x): return x[0])))
	check("...the flight ends where the burst is", bolt.steps.size() == 2 and bolt.steps[0][2].distance_to(bolt.steps[1][1]) < 0.01)
	var length := SealPlay.play_length(bolt.steps)
	check("...one playing is a flight, a burst and a rest", is_equal_approx(length, SealPlay.FLY_TIME + SealPlay.BURST_TIME + SealPlay.REST_TIME))
	check("...first the bolt flies", SealPlay.playing(bolt.steps, SealPlay.FLY_TIME * 0.5) == [0, 0.5])
	check("...then the burst opens", SealPlay.playing(bolt.steps, SealPlay.FLY_TIME + SealPlay.BURST_TIME * 0.5)[0] == 1)
	check("...then a rest, and again", SealPlay.playing(bolt.steps, length - 0.01)[0] == -1 and SealPlay.playing(bolt.steps, length + 0.01)[0] == 0)
	check("every burst on the map is played", seals_all_played())
	var comet := measured({"fire": 1, "arrows": [0.0], "comet": true})
	check("a Comet's flight is played bent", comet.steps.any(func(x): return x[0] == "fly" and x[3] != 0.0))
	# Run 169: what happens at the same moment plays together.
	var mirror_beats := SealPlay.beats(mirror.steps)
	check("Mirror's copy plays with the first", mirror_beats.size() == 2 and mirror_beats[0][1].size() == 2 and mirror_beats[1][1].size() == 2, str(mirror_beats.size()))
	var fork_beats := SealPlay.beats(fork.steps)
	check("Fork's three bolts fly together, then burst together", fork_beats.size() == 4 and fork_beats[2][1].size() == 3 and fork_beats[3][1].size() == 3, str(fork_beats.map(func(b): return b[1].size())))
	var fan := measured({"fire": 1, "arrows": [-45.0, 0.0, 45.0]})
	check("three lines out fly at once", SealPlay.beats(fan.steps).size() == 2 and SealPlay.beats(fan.steps)[0][1].size() == 3)
	check("Orbit's turns come one after another", SealPlay.beats(lighthouse.steps).size() == Runes.ORBIT_STEPS * 2, str(SealPlay.beats(lighthouse.steps).size()))
	check("a playing is shorter for it: Mirror's is one flight and one burst", is_equal_approx(SealPlay.play_length(mirror.steps), SealPlay.FLY_TIME + SealPlay.BURST_TIME + SealPlay.REST_TIME))
	# Run 168: Trail's bursts along the way.
	var wildfire := measured({"fire": 1, "wind": 1, "arrows": [0.0], "trail": true})
	var plain := measured({"fire": 1, "wind": 1, "arrows": [0.0]})
	var gap_ok: bool = wildfire.drops >= 1 and wildfire.steps[0][4].size() == wildfire.drops
	check("Trail: bursts dropped along the way", gap_ok and plain.drops == 0, "%d" % wildfire.drops)
	var along: Array = wildfire.steps[0][4] if not wildfire.steps.is_empty() else []
	check("...in order along the flight, played as the bolt passes", along.size() >= 1 and along.all(func(x): return x[0] > 0.0 and x[0] < 1.0) and along == along.duplicate().map(func(x): return x))
	check("...TRAIL_DROPS of them, each earlier on the line than the next", along.size() == SealMap.TRAIL_DROPS and (along.size() < 2 or along[0][0] < along[1][0]))
	check("...still one burst where it lands", wildfire.bursts.size() == 1)
	var comet_trail := measured({"fire": 1, "arrows": [0.0], "trail": true, "comet": true})
	check("a Comet leaves no trail (too high)", comet_trail.drops == 0)
	quit(1 if failures > 0 else 0)


func seals_all_played() -> bool:
	for e in Seal.EXAMPLES:
		var pen := SealMap.fitted(BOX, Seal.recipe(e["seal"]), 0, [])
		if pen.steps.filter(func(x): return x[0] == "burst").size() != pen.bursts.size():
			return false
	return true
