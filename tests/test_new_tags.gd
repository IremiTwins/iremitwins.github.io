extends SceneTree
# Checks the "new" marks on the board (run 231): a word learned from a scroll in a wave run is
# new until a seal uses it; one already known, or one used, is not; outside a run nothing is.
#   godot --headless --path . -s tests/test_new_tags.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	var book := Spellbook.new()
	book.known = Spellbook.RUN_WORDS.duplicate()
	check("a word the run started with is not new", not book.is_fresh("fire"))
	book.learn("frost")
	book.learn("fork")
	check("a word learned from a scroll is known, and new", book.knows("frost") and book.is_fresh("frost") and book.is_fresh("fork"))
	book.used(Seal.recipe({"frost": 1, "arrows": [0.0]}))
	check("a seal using it makes it not new", not book.is_fresh("frost"))
	check("...but not the words it does not use", book.is_fresh("fork"))
	book.used(Seal.recipe({"fire": 1, "arrows": [0.0], "fork": true}))
	check("a stamp is no longer new once a seal has it", not book.is_fresh("fork"))
	book.learn("water")
	Game.mode = "sandbox"
	check("outside a run nothing is new", not book.is_fresh("water"))
	Game.mode = ""
	print("new_tags: %d failures" % failures)
	quit(1 if failures > 0 else 0)
