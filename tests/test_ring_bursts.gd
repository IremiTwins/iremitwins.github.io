extends SceneTree
# Checks the casting ring's bursts (ui/ring_bursts.gd): a hit beat bursts once, a perfect is
# gold and bigger, a flawless cast of two or more beats sends the "cast twice" rings once,
# a miss bursts nothing, and everything plays out and is gone after the cast.
#   godot --headless --path . -s tests/test_ring_bursts.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func cast(beats: Array) -> Dictionary:
	return {"beats": beats, "length": 1.2}

func _initialize() -> void:
	var rings := RingBursts.new()
	var beats := [{"at": 0.48, "state": "open", "label": ""}, {"at": 0.9, "state": "open", "label": ""}]
	rings.update(cast(beats), 0.016)
	check("nothing bursts before a beat lands", rings.bursts.is_empty() and rings.twice_age < 0.0)
	beats[0]["state"] = "hit"
	beats[0]["label"] = "perfect, bigger"
	rings.update(cast(beats), 0.016)
	check("a hit beat bursts", rings.bursts.size() == 1)
	check("...a perfect in gold, bigger", rings.bursts[0]["color"] == RingBursts.PERFECT and rings.bursts[0]["scale"] > 1.0)
	check("...at its gem's place on the ring", is_equal_approx(rings.bursts[0]["angle"], -PI / 2.0 + TAU * 0.48 / 1.2))
	rings.update(cast(beats), 0.016)
	check("...once, not every frame", rings.bursts.size() == 1)
	check("one beat of two is not flawless", rings.twice_age < 0.0)
	beats[1]["state"] = "hit"
	beats[1]["label"] = "fire"
	rings.update(cast(beats), 0.016)
	check("a plain hit bursts in green at normal size", rings.bursts.size() == 2 and rings.bursts[1]["color"] == RingBursts.HIT and rings.bursts[1]["scale"] == 1.0)
	check("every beat hit: the cast-twice rings start", rings.twice_age >= 0.0)
	rings.update(cast(beats), 0.016)
	check("...once", rings.twice_age > 0.0 and rings.twice_age < 0.1)
	# The cast ends ({}); everything plays out and goes.
	for i in 120:
		rings.update({}, 0.016)
	check("after the cast, the bursts and rings play out and are gone", rings.bursts.is_empty() and rings.twice_age < 0.0)
	# A new cast: a miss bursts nothing; a single-beat cast is never flawless.
	var single := [{"at": 0.5, "state": "missed", "label": "late"}]
	rings.update(cast(single), 0.016)
	check("a missed beat bursts nothing", rings.bursts.is_empty())
	var again := [{"at": 0.5, "state": "hit", "label": "perfect"}]
	rings.update(cast(again), 0.016)
	check("a one-beat cast bursts but is not cast twice", rings.bursts.size() == 1 and rings.twice_age < 0.0)
	print("ring_bursts: %d failures" % failures)
	quit(1 if failures > 0 else 0)
