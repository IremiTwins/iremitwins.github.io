extends SceneTree
# Checks the numbers line under a seal's words on the board (sigil/seal_numbers.gd): every
# element has a row; the damage shown is the hit times its size's power, rounded up (as
# Elements.infuse deals it); times and patches come from the game's own constants.
#   godot --headless --path . -s tests/test_seal_numbers.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	var missing: Array = Elements.INFO.keys().filter(func(e): return not SealNumbers.HITS.has(e))
	check("every element has a row of numbers", missing.is_empty(), str(missing))
	var bolt := SealNumbers.line(Seal.recipe({"fire": 1, "arrows": [0.0]}))
	check("a small fire bolt: hits for 1, burns, leaves flames", bolt.begins_with("Hits for 1 ·") and bolt.contains("burns %s s" % SealNumbers._num(Status.BURN_TIME))
		and bolt.contains("leaves flames %s s" % SealNumbers._num(Zone.KINDS["flames"]["life"])), bolt)
	var vast := SealNumbers.line(Seal.recipe({"lightning": 4}))
	check("a vast lightning burst hits for 3, and says why", vast.begins_with("Hits for 3 (vast: x3)"), vast)
	var plasma := SealNumbers.line(Seal.recipe({"fire": 1, "lightning": 1}))
	check("plasma (wide): 3 times 1.5, rounded up, is 5", plasma.begins_with("Hits for 5 (wide: x1.5)"), plasma)
	check("a seal of chains only has no numbers", SealNumbers.line(Seal.recipe({"tokens": [1]})) == "")
	check("water does no damage, and says what it does", SealNumbers.line(Seal.recipe({"water": 1})).begins_with("Soaks"))
	print("seal_numbers: %d failures" % failures)
	quit(1 if failures > 0 else 0)
