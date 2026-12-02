extends SceneTree
# Checks Records (world/records.gd): the furthest wave ever reached is kept in its own
# file and read back in a later session; a lower wave never replaces it; with saves off
# (as in the other tests) nothing is written; the end-of-run screen says the best ever.
#   godot --headless --path . -s tests/test_records.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	Records.path = "user://records_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.path))
	Spellbook.use_saves = true
	Records.reached(3)
	check("a wave reached is kept in its own file", FileAccess.file_exists(Records.path))
	# A later session: nothing in memory, read from the file.
	Records.best_wave = 0
	Records._loaded = false
	check("...and read back next time", Records.best() == 3, str(Records.best()))
	Records.reached(2)
	Records.best_wave = 0
	Records._loaded = false
	check("a lower wave never replaces it", Records.best() == 3, str(Records.best()))
	Records.reached(5)
	check("a higher one does", Records.best() == 5)
	# Run 79: blends cast in wave runs are kept too, each once, and only real blends.
	check("blends cast in a run are kept", Records.cast_blends(["steam", "fire", "magma"]) == 2 and Records.blends.has("steam") and not Records.blends.has("fire"))
	check("each cast counts once per blend it holds (run 259)", Records.cast_blends(["steam", "steam"]) == 0 and Records.casts_of("steam") == 2 and Records.casts_of("magma") == 1, str(Records.blend_casts))
	check("...an essence is not counted", Records.casts_of("fire") == 0)
	check("...each only once", Records.cast_blends(["steam"]) == 0)
	Records.blends = []
	Records.blend_casts = {}
	Records._loaded = false
	check("...and read back next time", Records.best() == 5 and Records.blends.size() == 2, str(Records.blends))
	check("...with their counts", Records.casts_of("steam") == 3 and Records.casts_of("magma") == 1, str(Records.blend_casts))
	# Run 281: each reaction counted every time it happens.
	Records.reaction_counts = {}
	var first := Records.found_reaction("puddle", "ice")
	var again := Records.found_reaction("puddle", "ice")
	check("a reaction is new once, counted each time", first and not again and Records.times_seen(Records.key("puddle", "ice")) == 2, str(Records.reaction_counts))
	# Run 208: each hero's furthest wave is kept too, and the title's Waves card shows the
	# one for the hero picked now.
	var was_hero := Settings.hero
	Records.reached(4, "knight")
	check("a hero's best is kept even below the overall best", Records.best_for("knight") == 4 and Records.best() == 5, str(Records.best_by_hero))
	Records.reached(6, "mage")
	Records.best_by_hero = {}
	Records._loaded = false
	check("...and each read back next time", Records.best_for("mage") == 6 and Records.best_for("knight") == 4 and Records.best() == 6, str(Records.best_by_hero))
	Settings.hero = "knight"
	check("the Waves card names the Knight's best when playing the Knight", Title.best_line()[0] == "Knight best: wave 4", str(Title.best_line()))
	Settings.hero = "mage"
	check("...and the Mage's when playing the Mage", Title.best_line()[0] == "Mage best: wave 6", str(Title.best_line()))
	Records.best_by_hero = {"knight": 4}
	check("a hero with no run yet says so, muted", Title.best_line() == ["Mage: no run yet", Title.MUTED], str(Title.best_line()))
	Records.best_by_hero = {}
	check("a save from before run 208 shows the overall best", Title.best_line()[0] == "best: wave 6", str(Title.best_line()))
	Settings.hero = was_hero
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.path))
	# An old file (no per-hero records) still reads.
	var old := ConfigFile.new()
	old.set_value("records", "best_wave", 8)
	old.save(Records.path)
	Records.best_wave = 0
	Records.best_by_hero = {}
	Records._loaded = false
	check("an old records file still reads, with no hero records", Records.best() == 8 and Records.best_by_hero.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.path))

	Spellbook.use_saves = false
	Records.path = "user://records_test_off.cfg"
	Records.reached(9)
	check("with saves off nothing is written", not FileAccess.file_exists(Records.path))

	var overlay = load("res://ui/overlay.gd").new()
	root.add_child(overlay)
	await process_frame
	overlay.show_fallen(3, 4)
	check("the end-of-run screen says the hero's best (run 213)", overlay._detail.contains("Best as the Mage: wave 9"), overlay._detail)
	Settings.hero = "knight"
	Records.reached(3, "knight")   # (a wave run records each wave reached before the fall)
	overlay.show_fallen(3, 4)
	check("...the Knight's own when playing the Knight", overlay._detail.contains("Best as the Knight: wave 3") and overlay._headline.contains("new best"), overlay._detail + " / " + overlay._headline)
	Settings.hero = "mage"
	Records.best_by_hero = {}
	overlay.show_fallen(3, 4)
	check("...and with no hero records yet, the best ever", overlay._detail.contains("Best ever: wave 9"), overlay._detail)
	# Run 248: the headline names what felled you.
	overlay.show_fallen(3, 4, [], "ember")
	check("the end screen names the kind that felled you", overlay._headline.begins_with("Felled by an ember on wave 3."), overlay._headline)
	overlay.show_fallen(3, 4, [], "king")
	check("...a boss by its name", overlay._headline.begins_with("Felled by the Bone King on wave 3."), overlay._headline)
	overlay.show_fallen(3, 4, [], "minion")
	check("...a plain one as a skeleton", overlay._headline.begins_with("Felled by a skeleton on wave 3."), overlay._headline)
	overlay.show_fallen(3, 4)
	check("...and with nothing known, you fell", overlay._headline.begins_with("You fell on wave 3."), overlay._headline)
	Records.best_wave = 0
	overlay.show_fallen(3, 4)
	check("...which counts this session's furthest (no new best below it)", overlay._detail.contains("Best ever: wave 4") and not overlay._headline.contains("new best"), overlay._detail + " / " + overlay._headline)
	check("...and a run past the best is a new best", (func(): overlay.show_fallen(12, 12); return overlay._headline.contains("new best")).call())
	# Run 267: a pip per wave reached this session under the bottom line.
	overlay.size = Vector2(1280, 720)   # the game's canvas (headless, the overlay has none of its own here)
	Records.best_wave = 0
	overlay.show_fallen(3, 5)
	check("the end screen keeps this run, the session and the record for its pips", overlay.pips == {"run": 3, "session": 5, "record": 5}, str(overlay.pips))
	overlay.queue_redraw()
	await process_frame
	await process_frame
	var pip_parts: Array = overlay.parts.filter(func(p): return str(p[0]).begins_with("wave pip"))
	check("...five pips, one per wave", pip_parts.size() == 5, str(pip_parts.size()))
	var bottom: Array = overlay.parts.filter(func(p): return p[0] == overlay._detail)
	check("...under the bottom line, on the screen, not on it", bottom.size() == 1 and pip_parts.all(func(p): return (p[1] as Rect2).position.y > (bottom[0][1] as Rect2).end.y and Rect2(Vector2.ZERO, overlay.size).encloses(p[1])))
	overlay.show_fallen(30, 30)
	overlay.queue_redraw()
	await process_frame
	await process_frame
	pip_parts = overlay.parts.filter(func(p): return str(p[0]).begins_with("wave pip"))
	check("...at most PIPS_MOST of them", pip_parts.size() == OverlayCards.PIPS_MOST and Rect2(Vector2.ZERO, overlay.size).encloses(pip_parts[-1][1]), str(pip_parts.size()))
	overlay.pause()
	check("other screens have no pips", overlay.pips.is_empty())
	get_root().get_tree().paused = false
	overlay.queue_free()
	print("records: %d failures" % failures)
	quit(1 if failures > 0 else 0)
