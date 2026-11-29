extends SceneTree
# Checks the Delay stamp: it is on the board and in the scroll list, a delayed seal waits
# a beat with a fuse ring before its burst, the burst goes off where the mage stood (not
# where they moved to), a bolt's delayed burst waits where the bolt landed, and the
# stamp row still fits the board's column with every name whole.
#   godot --headless --path . -s tests/test_delay.gd
const Burst = preload("res://spells/explosion.gd")
const Fuse = preload("res://spells/fuse.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func of_kind(world: Node, script: Script) -> Array:
	return world.get_children().filter(func(c): return c.get_script() == script)

func _initialize() -> void:
	Spellbook.use_saves = false
	# The words.
	check("Delay is a stamp", Seal.TRAITS.has("delay"))
	check("...with a scroll to find in waves", Spellbook.WORDS.has("delay"))
	for stamp in Seal.TRAITS:
		check("stamp %s has a scroll" % stamp, Spellbook.WORDS.has(stamp))
	var plain := Seal.recipe({"fire": 1})
	var held := Seal.recipe({"fire": 1, "delay": true})
	var tree = Seal.to_tree(held)
	check("a delayed seal's spell waits", tree != null and tree["r"] == "wait", str(tree))
	check("...and its words say so", SealWords.describe(held).contains("Delayed"))
	check("...for a little more mana", Runes.cost(tree) > Runes.cost(Seal.to_tree(plain)), "%d vs %d" % [Runes.cost(tree), Runes.cost(Seal.to_tree(plain))])
	var bolt = Seal.to_tree(Seal.recipe({"fire": 1, "arrows": [0.0], "delay": true}))
	check("a delayed bolt flies at once and waits where it lands", bolt["r"] == "bolt" and bolt["k"][1]["r"] == "wait")
	check("Runes.find finds the burst inside a wait", Runes.find(tree, "infuse") != null and Runes.find(tree, "bounce") == null)

	# The last lesson teaches the stamps, with Delay.
	var final_lesson := Tutorial.LESSONS.size() - 1
	check("the last lesson teaches a stamp: Delay", Seal.recipe(Tutorial.LESSONS[final_lesson]["seal"])["delay"] and Tutorial.LESSONS[final_lesson]["place"].contains("Delay"))
	check("...any stamp passes it", Tutorial.passes(final_lesson, Seal.recipe({"frost": 1, "orbit": true})))
	check("...a seal with no stamp does not", not Tutorial.passes(final_lesson, Seal.recipe({"frost": 1, "arrows": [0.0]})))

	# In the forest.
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	var start: Vector3 = player.global_position
	caster.cast(tree)
	await frames(2)
	check("casting it lays a fuse ring at once", of_kind(world, Fuse).size() == 1)
	check("...and no burst yet", of_kind(world, Burst).is_empty())
	var fuse: Node3D = of_kind(world, Fuse)[0] if not of_kind(world, Fuse).is_empty() else null
	if fuse != null:
		check("...where the mage stands", Vector2(fuse.global_position.x - start.x, fuse.global_position.z - start.z).length() < 0.5, str(fuse.global_position))
		check("...as wide as the burst to come", fuse.radius > 1.0)
	player.global_position = start + Vector3(6, 0, 0)   # the mage steps away
	await create_timer(caster.wait_delay * 0.5, false).timeout
	check("half way through, still no burst", of_kind(world, Burst).is_empty())
	await create_timer(caster.wait_delay * 0.5 + 0.15, false).timeout
	var bursts := of_kind(world, Burst)
	check("after the wait, it goes off", bursts.size() == 1)
	if bursts.size() == 1:
		var at: Vector3 = bursts[0].global_position
		check("...where the mage stood, not where they went", Vector2(at.x - start.x, at.z - start.z).length() < 1.0, str(at))
	check("...and the fuse is gone", of_kind(world, Fuse).is_empty())

	# The board: six buttons across the right column, every name whole.
	var right := Vector2(100, 0)
	var last := StampRow.box(right, ceili(Seal.TRAITS.size() / float(StampRow.ROWS)) - 1, 400.0)
	check("the first row of stamps ends at the column's edge", absf(last.end.x - (right.x + 400.0)) < 0.5, str(last))
	var font := ThemeDB.fallback_font
	for i in Seal.TRAITS.size():
		var title: String = Seal.TRAITS[Seal.TRAITS.keys()[i]]["title"]
		check("'%s' fits on its button" % title, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, StampRow.TITLE_SIZE).x <= StampRow.title_room(StampRow.box(right, i, 400.0)))
		if i > 0:
			check("buttons %d and %d do not overlap" % [i - 1, i], not StampRow.box(right, i - 1, 400.0).intersects(StampRow.box(right, i, 400.0)))

	scene.queue_free()
	await frames(5)
	# Run 73: the fuse shows the whole area that will burst (a faint disc) as well as the closing ring.
	var area_fuse = load("res://spells/fuse.gd").new()
	area_fuse.radius = 3.0
	root.add_child(area_fuse)
	await process_frame
	var meshes: Array = area_fuse.get_children().filter(func(n): return n is MeshInstance3D)
	check("a fuse shows its whole area as well as its ring", meshes.size() == 2 and meshes.any(func(m): return m.mesh is CylinderMesh and is_equal_approx(m.scale.x, 3.0)))
	area_fuse.queue_free()
	print("delay: %d failures" % failures)
	quit(1 if failures > 0 else 0)
