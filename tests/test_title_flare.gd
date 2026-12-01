extends SceneTree
# Checks the Waves card's flare (run 221, ui/title.gd): a hero's new best wave is kept as fresh
# until the title shows; the title then flares for the hero played (once), not for the other
# hero, and the flare ends by itself after FLARE_PULSES swells of FLARE_TIME.
#   godot --headless --path . -s tests/test_title_flare.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	Spellbook.use_saves = false
	var was_hero := Settings.hero
	Settings.hero = "mage"
	Records.best_by_hero = {}
	Records.fresh_best = ""
	Records.reached(4, "mage")
	check("a new best is fresh until the title shows", Records.fresh_best == "mage")
	Title.start_flare()
	check("the title flares for it", Title.flare() >= 0.0 and Records.fresh_best == "")
	Title.start_flare()
	check("...once: it is no longer fresh", Records.fresh_best == "")
	Title._flare_start = Time.get_ticks_msec() / 1000.0 - Title.FLARE_TIME * Title.FLARE_PULSES - 0.1
	check("the flare ends by itself", Title.flare() < 0.0)
	Records.reached(3, "mage")
	check("a wave below the best is not fresh", Records.fresh_best == "")
	Records.reached(2, "knight")
	Title.start_flare()
	check("the Knight's new best does not flare while playing the Mage", Title.flare() < 0.0)
	Settings.hero = was_hero
	print("title_flare: %d failures" % failures)
	quit(1 if failures > 0 else 0)
