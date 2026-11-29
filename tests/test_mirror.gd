extends SceneTree
# Checks the Mirror stamp: a stamp with a scroll, a picture, words and an example; the
# whole seal is cast twice at the same moment, the second turned straight round (bolts
# ahead and behind); with no line out the two bursts land a few steps ahead and behind;
# it costs more than the seal alone but less than twice as much.
#   godot --headless --path . -s tests/test_mirror.gd
const Burst = preload("res://spells/explosion.gd")
const Bolt = preload("res://spells/bolt.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var bursts: Array = []
var bolts: Array = []
func _on_child(node: Node) -> void:
	if node.get_script() == Burst:
		bursts.append(node.global_position)
	elif node.get_script() == Bolt:
		bolts.append(node)

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Mirror is a stamp with a scroll", Seal.TRAITS.has("mirror") and Spellbook.WORDS.has("mirror"))
	check("...and a picture on the cards", CardArt.has_picture("mirror"))
	check("...and an example to load", Seal.EXAMPLES.any(func(e): return e["seal"].get("mirror", false)))
	var plain := Seal.recipe({"fire": 2, "arrows": [0.0]})
	var recipe := Seal.recipe({"fire": 2, "arrows": [0.0], "mirror": true})
	var tree = Seal.to_tree(recipe)
	check("a mirrored seal is the seal twice, turned round", tree["r"] == "echo" and Runes.echo_turns(tree) == [0.0, 180.0], str(tree.get("turns")))
	check("...with no gap between them", tree.get("gap", -1.0) == 0.0)
	check("its words say so", SealWords.describe(recipe).contains("straight behind you"))
	var once := Seal.cost(plain)
	var twice := Seal.cost(recipe)
	check("it costs more than the seal alone, less than twice", twice > once and twice < once * 2, "%d vs %d" % [twice, once])
	var orbit = Seal.to_tree(Seal.recipe({"fire": 1, "orbit": true, "mirror": true}))
	check("an orbit turns both copies", orbit["r"] == "orbit" and orbit["k"][0]["r"] == "echo")

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)
	var me: Vector3 = player.global_position

	# With a line out: two bolts in the same frame, one flying each way.
	caster._run(tree, {"aim": Vector3.FORWARD}, 0.0)
	await frames(2)
	check("two bolts fly at once", bolts.size() == 2, str(bolts.size()))
	await frames(6)
	if bolts.size() == 2:
		var ways: Array = bolts.filter(func(b): return is_instance_valid(b)).map(func(b): return signf(b.global_position.z - me.z))
		check("...one ahead and one behind", ways.size() == 2 and ways.has(-1.0) and ways.has(1.0), str(ways))
	for b in bolts:
		if is_instance_valid(b):
			b.queue_free()
	await frames(3)

	# No line out: two bursts together, a few steps ahead and a few behind.
	bursts.clear()
	var here = Seal.to_tree(Seal.recipe({"fire": 1, "mirror": true}))
	caster._run(here, {"aim": Vector3.FORWARD}, 0.0)
	await frames(3)
	check("with no line out, two bursts at once", bursts.size() == 2, str(bursts.size()))
	if bursts.size() == 2:
		var a: Vector3 = bursts[0] - me
		var b: Vector3 = bursts[1] - me
		check("...on either side of the mage", Vector2(a.x, a.z).dot(Vector2(b.x, b.z)) < 0.0 and Vector2(a.x, a.z).length() > 1.5,
			"%s %s" % [a, b])

	scene.queue_free()
	await frames(5)
	print("mirror: %d failures" % failures)
	quit(1 if failures > 0 else 0)
