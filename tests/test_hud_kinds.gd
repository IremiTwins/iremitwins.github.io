extends SceneTree
# Checks the kinds row under the wave counter (run 232, ui/hud_kinds.gd): it counts the awkward
# kinds standing, most first, at most MOST; plain skeletons, splitlings and bosses are left out;
# names read "ember" or "2 embers".
#   godot --headless --path . -s tests/test_hud_kinds.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

class Fake:
	extends Node
	var kind := ""

func _initialize() -> void:
	var alive: Array = []
	for k in ["minion", "minion", "ember", "frost", "ember", "king", "splitling", "wraith", "brute", "brute", "brute", "stalker"]:
		var f := Fake.new()
		f.kind = k
		alive.append(f)
	var rows := HudKinds.tally(alive)
	check("counts the awkward kinds, most first", rows[0] == ["brute", 3] and rows[1] == ["ember", 2], str(rows))
	check("...at most MOST of them", rows.size() == HudKinds.MOST, str(rows.size()))
	check("...leaving out plain skeletons, splitlings and bosses", not rows.any(func(r): return r[0] in ["minion", "king", "splitling"]))
	check("names read naturally", HudKinds.label("ember", 1) == "ember" and HudKinds.label("ember", 2) == "2 embers")
	check("nothing to show for a wave of plain skeletons", HudKinds.tally(alive.filter(func(f): return f.kind == "minion")).is_empty())
	for f in alive:
		f.free()
	print("hud_kinds: %d failures" % failures)
	quit(1 if failures > 0 else 0)
