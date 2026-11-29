extends SceneTree
# Checks the Shatter stamp: it is a stamp with a scroll; a shattering seal's spell holds a
# smaller copy that shatters again only while it can still get smaller; and in the forest a
# creature it fells bursts again where it fell, while one that falls long after does not.
#   godot --headless --path . -s tests/test_shatter.gd
const Burst = preload("res://spells/explosion.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var made: Array = []   # every burst set off since the forest opened, in order
var made_shards: Array = []
func _on_child(node: Node) -> void:
	if node.get_script() == Burst:
		made.append(node)
	if node.get_script() == preload("res://spells/shards.gd"):
		made_shards.append(node)

## How many shatters deep a spell goes (following each copy).
func depth(node) -> int:
	var at = Runes.find(node, "shatter")
	return 0 if at == null else 1 + depth(at["k"][1])

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Shatter is a stamp with a scroll", Seal.TRAITS.has("shatter") and Spellbook.WORDS.has("shatter"))
	var tree = Seal.to_tree(Seal.recipe({"fire": 3, "shatter": true}))
	var outer = Runes.find(tree, "shatter")
	check("a shattering seal's spell has a shatter in it", outer != null)
	if outer != null:
		var copy = outer["k"][1]
		check("...whose copy is one size smaller", Runes.find(copy, "dome") != null and Runes.find(outer["k"][0], "vault") != null, str(copy))
		var inner = Runes.find(copy, "shatter")
		check("...and shatters again, smaller still", inner != null and Runes.find(inner["k"][1], "orb") != null)
		check("a three-mark seal shatters three deep, and no deeper", depth(tree) == 3, str(depth(tree)))
	var small = Runes.find(Seal.to_tree(Seal.recipe({"fire": 1, "shatter": true})), "shatter")
	check("a one-mark shatter's copy is the same small burst, once", small != null and depth(small) == 1)
	check("its words say so", SealWords.describe(Seal.recipe({"fire": 1, "shatter": true})).contains("kills"))
	var cost_plain := Runes.cost(Seal.to_tree(Seal.recipe({"fire": 2})))
	var cost_shatter := Runes.cost(Seal.to_tree(Seal.recipe({"fire": 2, "shatter": true})))
	check("it costs more than the plain seal", cost_shatter > cost_plain, "%d vs %d" % [cost_shatter, cost_plain])

	# In the forest: a spell that fells a creature, and the burst that follows where it fell.
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)
	var victims: Array = get_nodes_in_group("creature").filter(func(c): return c != player and c.has_signal("fell"))
	check("the sandbox has creatures to fell", victims.size() >= 2)
	if victims.size() >= 2:
		var victim: Node3D = victims[0]
		victim._health_left = 1
		var fell_at := [null]
		victim.fell.connect(func(_who): fell_at[0] = victim.global_position, CONNECT_ONE_SHOT)
		# The part of a bolt that happens where it lands, run as if it had landed on the creature.
		var spell = Runes.find(Seal.to_tree(Seal.recipe({"fire": 2, "arrows": [0.0], "shatter": true})), "shatter")
		var start := made.size()
		caster._run(spell, {"aim": Vector3.FORWARD, "land": victim.global_position}, 0.0)
		await create_timer(0.6, false).timeout
		check("the spell fells the creature", fell_at[0] != null)
		check("...and shards fly out of it (the shatter's look)", made_shards.size() >= 1)
		# Run 61: some shards are dark so pale essences' shards read against the burst's sparks.
		var shards_script := preload("res://spells/shards.gd")
		check("...some of them dark, the rest in the essence's colour", shards_script.DARK.get_luminance() < 0.2 and shards_script.DARK_SHARE > 0.0 and shards_script.DARK_SHARE < 1.0)
		check("...and a second burst goes off", made.size() >= start + 2, "%d then %d" % [start, made.size()])
		if fell_at[0] != null and made.size() >= start + 2:
			var one: Node3D = made[start]
			var two: Node3D = made[start + 1]
			if is_instance_valid(one) and is_instance_valid(two):
				check("...where it fell", Vector2(two.global_position.x - fell_at[0].x, two.global_position.z - fell_at[0].z).length() < 1.0, str(two.global_position))
				check("...smaller than the first", two.radius < one.radius, "%.1f vs %.1f" % [two.radius, one.radius])
		# One that falls long after the spell does not count as its kill.
		var late: Node3D = victims[1]
		late._health_left = 50
		caster._run(spell, {"aim": Vector3.FORWARD, "land": late.global_position}, 0.0)
		await create_timer(caster.shatter_window + 0.4, false).timeout
		var before := made.size()
		late._health_left = 1
		late.hurt(5)
		await create_timer(0.5, false).timeout
		check("a creature that falls after the window does not shatter", made.size() == before, "%d then %d" % [before, made.size()])

	# The board: seven stamp buttons still fit, every name whole.
	var font := ThemeDB.fallback_font
	for i in Seal.TRAITS.size():
		var title: String = Seal.TRAITS[Seal.TRAITS.keys()[i]]["title"]
		check("'%s' fits on its button" % title, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, StampRow.TITLE_SIZE).x <= StampRow.title_room(StampRow.box(Vector2.ZERO, i, 400.0)))

	scene.queue_free()
	await frames(5)
	print("shatter: %d failures" % failures)
	quit(1 if failures > 0 else 0)
