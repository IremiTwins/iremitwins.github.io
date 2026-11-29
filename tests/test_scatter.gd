extends SceneTree
# Checks the Scatter stamp: a stamp with a scroll, a picture, words and an example; where
# a scattering bolt lands it bursts, then five smaller bursts pop up in a ring around the
# spot (orbit_reach away, one after another); without a line out it does nothing (and the
# board says so).
#   godot --headless --path . -s tests/test_scatter.gd
const Burst = preload("res://spells/explosion.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var made: Array = []
func _on_child(node: Node) -> void:
	if node.get_script() == Burst:
		made.append([node.global_position, node.radius])
func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Scatter is a stamp with a scroll", Seal.TRAITS.has("scatter") and Spellbook.WORDS.has("scatter"))
	check("...and an example to load", Seal.EXAMPLES.any(func(e): return e["seal"].get("scatter", false)))
	var recipe := Seal.recipe({"fire": 2, "arrows": [0.0], "scatter": true})
	var tree = Seal.to_tree(recipe)
	var ring = Runes.find(tree, "echo")
	check("a scattering bolt's landing holds a ring of five", ring != null and Runes.echo_turns(ring).size() == 5)
	check("its words say so", SealWords.describe(recipe).contains("five smaller bursts"))
	check("it costs more than the same seal without it", Seal.cost(recipe) > Seal.cost(Seal.recipe({"fire": 2, "arrows": [0.0]})))
	var still := Seal.recipe({"fire": 1, "scatter": true})
	check("with no line out it says it needs one", SealWords.describe(still).contains("needs a line out"))
	check("...and makes no ring", Runes.find(Seal.to_tree(still), "echo") == null)

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)
	# What happens where it lands, as if it had landed 10 m ahead.
	var land: Vector3 = player.global_position + Vector3(0, 0, -10)
	var ground = Elements.ground_below(player, land + Vector3.UP * 4.0)
	if ground != null:
		land = ground + Vector3.UP * 0.3
	caster._run(tree["k"][1], {"aim": Vector3.FORWARD, "land": land}, 0.0)
	await frames(3)
	check("it bursts once where it lands, and the ring waits a moment", made.size() == 1, str(made.size()))
	await create_timer(caster.then_delay + caster.echo_delay * 5 + 0.3, false).timeout
	check("then five more", made.size() == 6, str(made.size()))
	if made.size() == 6:
		var ring_bursts: Array = made.slice(1)
		check("...each in a ring around the spot", ring_bursts.all(func(b): return absf(flat(b[0], land) - caster.orbit_reach) < 0.8),
			str(ring_bursts.map(func(b): return snappedf(flat(b[0], land), 0.1))))
		check("...each smaller than the first", ring_bursts.all(func(b): return b[1] < made[0][1]))
		var apart := true
		for i in ring_bursts.size():
			for k in range(i + 1, ring_bursts.size()):
				apart = apart and flat(ring_bursts[i][0], ring_bursts[k][0]) > 1.5
		check("...and spread round it, not in one place", apart)

	scene.queue_free()
	await frames(5)
	print("scatter: %d failures" % failures)
	quit(1 if failures > 0 else 0)
