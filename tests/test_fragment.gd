extends SceneTree
# Checks seal fragments: a wave run drops one of an essence the mage knows; walking into
# it adds that mark to the chosen seal for the run (a blend if it is another essence);
# a full seal gives mana instead; and an untaken one fades.
#   godot --headless --path . -s tests/test_fragment.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	check("a few fallen skeletons leave one, not most", Fragment.DROP_CHANCE > 0.0 and Fragment.DROP_CHANCE < 0.5)
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var waves = get_first_node_in_group("waves")
	var mage = get_first_node_in_group("player")
	var book: Spellbook = mage.spellbook
	book.active = 0
	var before: Dictionary = book.recipes()[0].duplicate(true)
	var piece: Fragment = waves.drop_fragment(mage.global_position + Vector3(5, 0, 0))
	check("a dropped fragment is of an essence the mage knows", piece != null and book.knows(piece.essence))
	piece.essence = "fire"
	var said := piece.take(mage)
	var after: Dictionary = book.recipes()[0]
	check("taking a fire fragment adds a fire mark to the chosen seal", after["fire"] == before["fire"] + 1, "%s -> %s" % [before["fire"], after["fire"]])
	check("...and says so", said.contains("slot 1"))
	check("...and the rest of the seal is as it was", after["arrows"] == before["arrows"])
	# Another essence blends.
	var wind: Fragment = waves.drop_fragment(mage.global_position + Vector3(5, 0, 0))
	wind.essence = "wind"
	wind.take(mage)
	check("a fragment of another essence blends into the seal", Seal.essences_of(book.recipes()[0]).size() == 2, str(Seal.essences_of(book.recipes()[0])))
	# A full seal gives mana.
	book.mana = 0.0
	for k in 6:
		var more: Fragment = waves.drop_fragment(mage.global_position + Vector3(5, 0, 0))
		more.essence = "fire"
		more.take(mage)
	check("a seal never holds more marks than the board allows", Seal.essence_count(book.recipes()[0]) <= SealPieces.MAX_MARKS)
	check("...a fragment it cannot take gives mana instead", book.mana > 0.0)
	# Walking into one takes it.
	var walk: Fragment = waves.drop_fragment(mage.global_position + Vector3(8, 0, 0))
	await frames(3)
	mage.global_position = walk.global_position
	await frames(6)
	check("walking into a fragment takes it", not is_instance_valid(walk) or walk.is_queued_for_deletion())
	# An untaken one fades.
	var left: Fragment = waves.drop_fragment(mage.global_position + Vector3(10, 0, 10))
	left._age = Fragment.LIFETIME - 0.05
	await frames(10)
	check("an untaken fragment fades away", not is_instance_valid(left))
	print("fragment: %d failures" % failures)
	quit(1 if failures > 0 else 0)
