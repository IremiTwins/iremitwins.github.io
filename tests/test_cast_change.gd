extends SceneTree
# Checks what a beat does to the spell being cast (player/cast_change.gd), without a mage,
# and that the mage's animation and key helpers split out of player.gd in run 10 hold.
#   godot --headless --path . -s tests/test_cast_change.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1


class Book:
	var known := ["fire", "frost"]
	func knows(essence: String) -> bool:
		return essence in known


func _initialize() -> void:
	var book := Book.new()
	var bolt := Seal.recipe({"fire": 1, "arrows": [0.0]})
	var kept := bolt.duplicate(true)

	var r := CastChange.apply(bolt, "essence", "frost", book)
	check("an essence on a beat blends into the spell", r[0] and r[2]["frost"] == 1 and r[2]["fire"] == 1, str(r))
	check("the spell being cast is not changed in place", bolt == kept)
	r = CastChange.apply(bolt, "essence", "water", book)
	check("an essence without its scroll is refused", not r[0] and r[1] == "no scroll for water" and r[2] == bolt, str(r))
	book.known.append("water")
	var blend: Dictionary = CastChange.apply(bolt, "essence", "frost", book)[2]
	r = CastChange.apply(blend, "essence", "water", book)
	check("a third essence is refused", not r[0] and r[1] == "two essences at most", str(r))

	var full := Seal.recipe({"fire": CastChange.MAX_LIVE_MARKS, "arrows": [0.0]})
	check("bigger stops at MAX_LIVE_MARKS", CastChange.apply(full, "bigger", null, book)[1] == "full")
	r = CastChange.apply(bolt, "bigger", null, book)
	check("bigger adds one mark of what it holds", r[0] and r[2]["fire"] == 2 and r[1] == "bigger", str(r))

	r = CastChange.apply(bolt, "more", null, book)
	check("more adds a pair of bolts either side", r[0] and r[2]["arrows"] == [0.0, -CastChange.BOLT_SPREAD, CastChange.BOLT_SPREAD], str(r))
	var many: Dictionary = bolt
	for i in 10:
		many = CastChange.apply(many, "more", null, book)[2]
	check("bolts stop at MAX_LIVE_BOLTS", many["arrows"].size() <= CastChange.MAX_LIVE_BOLTS, str(many["arrows"].size()))
	var ways := {}
	for a in many["arrows"]: ways[a] = true
	check("every bolt points a different way", ways.size() == many["arrows"].size(), str(many["arrows"]))

	r = CastChange.apply(bolt, "self", null, book)
	check("on yourself drops the bolts", r[0] and r[2]["arrows"].is_empty() and r[1] == "on yourself", str(r))
	check("on yourself twice is refused", CastChange.apply(r[2], "self", null, book)[1] == "already on you")
	r = CastChange.apply(r[2], "more", null, book)
	check("more on a spell that does not fly makes it fly", r[0] and r[2]["arrows"] == [0.0] and r[1] == "it flies", str(r))

	check("a perfect beat grows the spell one size", CastChange.grown(bolt)["fire"] == 2 and bolt["fire"] == 1)
	check("a full spell does not grow", CastChange.grown(full) == full)

	# The keys and animation tables that moved out of player.gd.
	PlayerKeys.setup()
	check("every essence has a beat key", PlayerKeys.ESSENCE_KEYS.size() == 6)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_X
	press.pressed = true
	check("X on a beat is frost", PlayerKeys.essence_pressed(press) == "frost", PlayerKeys.essence_pressed(press))
	press.physical_keycode = KEY_E
	check("E is not an essence", PlayerKeys.essence_pressed(press) == "")
	for base in MageAnim.CAST_ANIMS:
		check("cast animation %s has a speed" % base, MageAnim.CAST_SPEED.has(base))

	print("cast_change: %s" % ("all passed" if failures == 0 else "%d failed" % failures))
	quit(1 if failures > 0 else 0)
