extends SceneTree
# Checks the Pull stamp: it is a stamp with a scroll and words; a pulling seal's spell drags
# the creatures near where it goes off in toward that spot, with a ring closing in, and
# only then goes off; a creature far away is left alone.
#   godot --headless --path . -s tests/test_pull.gd
const Burst = preload("res://spells/explosion.gd")
const Fuse = preload("res://spells/fuse.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var made: Array = []
func _on_child(node: Node) -> void:
	if node.get_script() == Burst or node.get_script() == Fuse:
		made.append(node.get_script())
func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Pull is a stamp with a scroll", Seal.TRAITS.has("pull") and Spellbook.WORDS.has("pull"))
	var recipe := Seal.recipe({"water": 2, "arrows": [0.0], "pull": true})
	var spell = Runes.find(Seal.to_tree(recipe), "pull")
	check("a pulling seal's spell has a pull in it", spell != null)
	check("its words say so", SealWords.describe(recipe).contains("drags"))
	check("a seal of chains only does not pull (nothing to pull toward)", Runes.find(Seal.to_tree(Seal.recipe({"tokens": [1], "pull": true}), [Seal.recipe({"fire": 1}), Seal.recipe({"fire": 1})]), "pull") == null)

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)
	var creatures: Array = get_nodes_in_group("creature").filter(func(c): return c != player and c.has_method("apply_push"))
	check("the sandbox has creatures to pull", creatures.size() >= 2)
	if creatures.size() >= 2 and spell != null:
		var near: Node3D = creatures[0]
		var far: Node3D = creatures[-1]
		# The spot: 3.5 m from the near one, on its side away from the far one.
		var away: Vector3 = near.global_position - far.global_position
		away.y = 0.0
		var spot: Vector3 = near.global_position + away.normalized() * 3.5
		var near_before := flat(near.global_position, spot)
		var far_before := flat(far.global_position, spot)
		caster._run(spell, {"aim": Vector3.FORWARD, "land": spot}, 0.0)
		await frames(2)
		check("a ring closes in at once, and no burst yet", made.has(Fuse) and not made.has(Burst), str(made))
		await create_timer(caster.pull_delay * 0.9, false).timeout
		check("the near creature is dragged toward the spot", flat(near.global_position, spot) < near_before - 0.3, "%.2f -> %.2f" % [near_before, flat(near.global_position, spot)])
		if far_before > 2.5 * 3.0 + 2.0:
			check("...a far one is left where it was", absf(flat(far.global_position, spot) - far_before) < 0.6, "%.2f -> %.2f" % [far_before, flat(far.global_position, spot)])
		await create_timer(caster.pull_delay * 0.3 + 0.1, false).timeout
		check("then it goes off", made.has(Burst))

	# The board: eight stamps, two rows, every name whole.
	var font := ThemeDB.fallback_font
	for i in Seal.TRAITS.size():
		var title: String = Seal.TRAITS[Seal.TRAITS.keys()[i]]["title"]
		check("'%s' fits on its button" % title, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, StampRow.TITLE_SIZE).x <= StampRow.title_room(StampRow.box(Vector2.ZERO, i, 400.0)))

	scene.queue_free()
	await frames(5)
	print("pull: %d failures" % failures)
	quit(1 if failures > 0 else 0)
