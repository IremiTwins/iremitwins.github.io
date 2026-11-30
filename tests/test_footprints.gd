extends SceneTree
# Checks the footprints (player/footprints.gd, run 162): running leaves prints left and right
# of the way it goes, walking leaves none, a dodge leaves longer scuffs, they fade and go after
# LIFE, there are never more than MAX, and the trail is one MultiMesh (one draw call).
#   godot --headless --path . -s tests/test_footprints.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var player: Node = scene.get_node("Player")
	var prints: Footprints = player.footprints
	check("the player has a trail of prints", prints != null and prints.multimesh != null and prints.multimesh.instance_count == Footprints.MAX)
	check("...in the world, not turning with the mage", prints != null and prints.top_level)
	var t := Footprints.new()
	root.add_child(t)
	await frames(1)
	var feet := Vector3(0, 0, 0)
	# Walking: nothing.
	for i in 120:
		t.follow(1.0 / 60.0, feet, Vector3(0, 0, -2.0), true, false)
	check("walking leaves no prints", t.showing() == 0, str(t.showing()))
	# Running 6 m: a print every PRINT_EVERY.
	for i in 60:
		t.follow(1.0 / 60.0, feet, Vector3(0, 0, -6.0), true, false)
	var want := int(6.0 / Footprints.PRINT_EVERY)
	check("running leaves a print every PRINT_EVERY metres", absi(t.showing() - want) <= 1, "%d vs %d" % [t.showing(), want])
	var a := t.place_of(0).origin
	var b := t.place_of(1).origin
	check("...left and right in turn", is_equal_approx(absf(a.x - b.x), Footprints.SIDE * 2.0), str([a, b]))
	check("...a fresh one is STRENGTH dark", is_equal_approx(t.alpha_of(0), Footprints.STRENGTH))
	# In the air: none.
	var before := t.showing()
	for i in 60:
		t.follow(1.0 / 60.0, feet, Vector3(0, 0, -6.0), false, false)
	check("none while in the air", t.showing() == before)
	# A dodge: a long scuff.
	var n: int = t._next
	for i in 30:
		t.follow(1.0 / 60.0, feet, Vector3(0, 0, -8.0), true, true)
	var scuff := t.place_of(n)
	check("a dodge leaves a long scuff", is_equal_approx(scuff.basis.z.length(), Footprints.SCUFF_SIZE.y), str(scuff.basis.z.length()))
	# Never more than MAX.
	for i in 600:
		t.follow(1.0 / 60.0, feet, Vector3(0, 0, -6.0), true, false)
	check("never more than MAX at once", t.showing() <= Footprints.MAX)
	# Fading.
	t._process(Footprints.LIFE * 0.5)
	var newest := (t._next - 1 + Footprints.MAX) % Footprints.MAX
	var faded := t.alpha_of(newest)
	check("they fade", faded < Footprints.STRENGTH and faded > 0.0, str(faded))
	t._process(Footprints.LIFE)
	check("...and are gone after LIFE", t.showing() == 0, str(t.showing()))
	quit(1 if failures > 0 else 0)
