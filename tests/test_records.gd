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
	check("...each only once", Records.cast_blends(["steam"]) == 0)
	Records.blends = []
	Records._loaded = false
	check("...and read back next time", Records.best() == 5 and Records.blends.size() == 2, str(Records.blends))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.path))

	Spellbook.use_saves = false
	Records.path = "user://records_test_off.cfg"
	Records.reached(9)
	check("with saves off nothing is written", not FileAccess.file_exists(Records.path))

	var overlay = load("res://ui/overlay.gd").new()
	root.add_child(overlay)
	await process_frame
	overlay.show_fallen(3, 4)
	check("the end-of-run screen says the best ever", overlay._detail.contains("Best ever: wave 9"), overlay._detail)
	check("...and a run past the best is a new best", (func(): overlay.show_fallen(12, 12); return overlay._headline.contains("new best")).call())
	get_root().get_tree().paused = false
	overlay.queue_free()
	print("records: %d failures" % failures)
	quit(1 if failures > 0 else 0)
