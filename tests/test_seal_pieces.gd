extends SceneTree
# Checks pieces mode's rules (sigil/seal_pieces.gd): what one click adds or takes out,
# the limits of one seal, and that pieces and ink say the same thing about an essence.
#   godot --headless --path . -s tests/test_seal_pieces.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	var r := Seal.empty_recipe()
	var said := SealPieces.add(r, "essence", "fire", null, 0)
	check("an essence goes in and the board names it", r["fire"] == 1 and said.begins_with("Fire:"), said)
	said = SealPieces.add(r, "essence", "frost", null, 0)
	check("a second essence blends, and says so", r["frost"] == 1 and said.contains("blend into"), said)
	var before := r.duplicate(true)
	said = SealPieces.add(r, "essence", "water", null, 0)
	check("a third essence does not fit", r == before and said.contains("two essences at most"), said)
	SealPieces.add(r, "essence", "fire", null, 0)
	SealPieces.add(r, "essence", "fire", null, 0)
	before = r.duplicate(true)
	said = SealPieces.add(r, "essence", "fire", null, 0)
	check("no more than MAX_MARKS essence marks", r == before and Seal.essence_count(r) == SealPieces.MAX_MARKS, said)
	check("pieces and ink describe an essence the same way",
		SealPieces.essence_note(r, "fire") == SealPieces.ink_note("essence", {"rune": "fire"}, r))

	var a := Seal.empty_recipe()
	SealPieces.add(a, "arrow", null, null, 0)
	SealPieces.add(a, "arrow", null, null, 0)
	SealPieces.add(a, "arrow", null, 45.0, 0)
	check("clicked lines out fan out from straight ahead; a dropped one keeps its aim",
		a["arrows"] == [0.0, -30.0, 45.0], str(a["arrows"]))
	for i in SealPieces.MAX_ARROWS + 3:
		SealPieces.add(a, "arrow", null, null, 0)
	check("no more than MAX_ARROWS lines out", a["arrows"].size() == SealPieces.MAX_ARROWS, str(a["arrows"].size()))
	var ways := {}
	for x in a["arrows"]: ways[x] = true
	check("every line out points a different way", ways.size() == a["arrows"].size(), str(a["arrows"]))
	check("taking out a line removes the one asked for", SealPieces.remove(a, "arrow", null, 1) and not a["arrows"].has(-30.0))

	var t := Seal.empty_recipe()
	said = SealPieces.add(t, "token", 2, null, 2)
	check("a seal cannot chain its own slot", t["tokens"].is_empty() and said.contains("cannot hold itself"), said)
	for s in SealPieces.MAX_TOKENS + 2:
		SealPieces.add(t, "token", s % 2, null, 4)
	check("no more than MAX_TOKENS chained seals", t["tokens"].size() == SealPieces.MAX_TOKENS)
	check("pieces and ink describe a chain the same way",
		SealPieces.ink_note("token", {"slot": 1}, null) == SealPieces.chain_note(1))

	var w := Seal.empty_recipe()
	SealPieces.add(w, "ward", null, null, 0)
	check("ward toggles on", w["ward"])
	said = SealPieces.add(w, "ward", null, null, 0)
	check("...and off again", not w["ward"] and said == "Ward taken out.", said)
	for i in SealPieces.MAX_DOTS + 2:
		SealPieces.add(w, "dot", null, null, 0)
	check("no more than MAX_DOTS dots", w["dots"] == SealPieces.MAX_DOTS)
	for i in SealPieces.MAX_ROWS + 2:
		SealPieces.add(w, "row", null, null, 0)
	check("rows are laid in ROW_ANGLES order, up to MAX_ROWS", w["rows"] == SealPieces.ROW_ANGLES, str(w["rows"]))
	check("taking out what is not there says so", not SealPieces.remove(Seal.empty_recipe(), "eye"))
	check("an unknown role still gets a line", SealPieces.ink_note("nonsense", {}, null) != "")
	# Which piece a mark is (the board's right click; run 45 moved it here).
	var full := InkWriter.ink_for(Seal.recipe({"fire": 1, "arrows": [-30.0, 30.0], "eye": true, "delay": true, "tokens": [2]}))
	var full_read := InkReader.read(full)
	var kinds := {}
	for n in full.size():
		var piece := SealPieces.piece_of(full, full_read["roles"], n)
		kinds[piece["kind"]] = kinds.get(piece["kind"], 0) + 1
		if piece["kind"] == "arrow":
			check("a line out knows its place in the list", piece["index"] in [0, 1])
	check("every piece of a seal is named: circle, essence, two lines, eye, stamp, chain", kinds.get("ring", 0) == 1 and kinds.get("essence", 0) == 1 and kinds.get("arrow", 0) == 2 and kinds.get("eye", 0) == 1 and kinds.get("stamp", 0) == 1 and kinds.get("token", 0) == 1, str(kinds))
	print("FAILURES: ", failures)
	quit(failures)
