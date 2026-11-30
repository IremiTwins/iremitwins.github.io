extends SceneTree
# Checks the Siphon stamp: a stamp with a scroll, a picture, words and an example; each
# creature its spell kills gives Runes.SIPHON_MANA back, once (however many repeats watched
# it), with a blue spark flying to the mage; a creature it only hurts gives nothing; the
# shards of a Shatter siphon too.
#   godot --headless --path . -s tests/test_siphon.gd
const Skeleton = preload("res://creatures/skeleton.gd")
const Spark = preload("res://spells/mana_spark.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var sparks := 0
func _on_child(node: Node) -> void:
	if node.get_script() == Spark:
		sparks += 1

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Siphon is a stamp with a scroll", Seal.TRAITS.has("siphon") and Spellbook.WORDS.has("siphon"))
	check("...and a picture on the cards", CardArt.has_picture("siphon"))
	check("...and an example to load", Seal.EXAMPLES.any(func(e): return e["seal"].get("siphon", false)))
	var recipe := Seal.recipe({"lightning": 2, "siphon": true})
	check("a siphoning seal holds a siphon", Runes.find(Seal.to_tree(recipe), "siphon") != null)
	check("its words say how much", SealWords.describe(recipe).contains("%d mana" % Runes.SIPHON_MANA))
	check("it costs more than the same seal without it", Seal.cost(recipe) > Seal.cost(Seal.recipe({"lightning": 2})))
	var shards = Seal.to_tree(Seal.recipe({"lightning": 3, "siphon": true, "shatter": true}))
	var shatter = Runes.find(shards, "shatter")
	check("a Shatter's shards siphon too", shatter != null and Runes.find(shatter["k"][1], "siphon") != null)

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	var book: Spellbook = player.spellbook
	world.child_entered_tree.connect(_on_child)
	var s = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	s.walk_speed = 0.0
	var spot: Vector3 = s.global_position + Vector3.UP * 0.4
	var tree = Seal.to_tree(Seal.recipe({"lightning": 2, "arrows": [0.0], "siphon": true}))
	var inner = Runes.find(tree, "siphon")   # what happens where the bolt lands
	# Hurt, not killed: nothing back.
	book.mana = 10.0
	book.regen_fraction = 0.0
	s._health_left = 50
	caster._run(inner, {"aim": Vector3.FORWARD, "land": spot}, 0.0)
	await frames(10)
	check("(it hit)", s._health_left < 50, str(s._health_left))
	check("a creature it only hurts gives nothing", is_equal_approx(book.mana, 10.0), str(book.mana))
	await create_timer(caster.siphon_window + 0.2, false).timeout
	# Killed, watched by two repeats at once: mana back once.
	s._health_left = 1
	caster._run(inner, {"aim": Vector3.FORWARD, "land": spot}, 0.0)
	caster._run(inner, {"aim": Vector3.FORWARD, "land": spot}, 0.0)
	await frames(10)
	check("a kill gives mana back, once", is_equal_approx(book.mana, 10.0 + Runes.SIPHON_MANA), str(book.mana))
	check("...with a spark flying to the mage", sparks == 1, str(sparks))
	scene.queue_free()
	await frames(5)
	print("siphon: %d failures" % failures)
	quit(1 if failures > 0 else 0)
