extends SceneTree
# Checks the Grow stamp: a stamp with a scroll, a picture and words; where a growing bolt
# lands, its burst is bigger the further the bolt flew (up to grow_most), and the usual
# size when it flew only a little; a real bolt carries how far it flew to where it lands;
# without a line out it does nothing (and the board says so).
#   godot --headless --path . -s tests/test_grow.gd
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

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Grow is a stamp with a scroll", Seal.TRAITS.has("grow") and Spellbook.WORDS.has("grow"))
	check("...and an example to load", Seal.EXAMPLES.any(func(e): return e["seal"].get("grow", false)))
	var recipe := Seal.recipe({"fire": 2, "arrows": [0.0], "grow": true})
	var tree = Seal.to_tree(recipe)
	check("a growing bolt's landing is wrapped in a grow", tree["r"] == "bolt" and tree["k"][1]["r"] == "grow")
	check("its words say so", SealWords.describe(recipe).contains("the bigger that burst"))
	check("it costs more than the same seal without it", Seal.cost(recipe) > Seal.cost(Seal.recipe({"fire": 2, "arrows": [0.0]})))
	var still := Seal.recipe({"fire": 1, "grow": true})
	check("with no line out it says it needs one", SealWords.describe(still).contains("needs a line out"))
	check("...and does not grow", Runes.find(Seal.to_tree(still), "grow") == null)
	check("the board's map marks a growing burst with arrows pointing out", SealMap.GROW_ARROW > 0.0)
	check("with a ring it does not grow either", Runes.find(Seal.to_tree(Seal.recipe({"fire": 1, "arrows": [0.0], "ward": true, "grow": true})), "grow") == null)

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)

	check("a short flight: the usual size", is_equal_approx(caster.grow_scale(2.0), 1.0))
	check("a longer flight: bigger", caster.grow_scale(15.0) > 1.2, "%.2f" % caster.grow_scale(15.0))
	check("a very long flight: no bigger than grow_most", is_equal_approx(caster.grow_scale(500.0), caster.grow_most))

	# What happens where it lands, as if it had flown 3 m, then 25 m.
	var land: Vector3 = player.global_position + Vector3(0, 0, -10)
	var ground = Elements.ground_below(player, land + Vector3.UP * 4.0)
	if ground != null:
		land = ground + Vector3.UP * 0.3
	for flown in [3.0, 25.0]:
		caster._run(tree["k"][1], {"aim": Vector3.FORWARD, "land": land, "flown": flown}, 0.0)
		await frames(3)
	check("it bursts once each time", made.size() == 2, str(made.size()))
	if made.size() == 2:
		var plain := Seal.recipe({"fire": 2, "arrows": [0.0]})
		var usual: float = Elements.reach_of("fire", Seal.burst_radius(plain))
		check("...at its usual size after a short flight", is_equal_approx(made[0][1], usual), "%.2f vs %.2f" % [made[0][1], usual])
		check("...and wider after a long one, by grow_scale", is_equal_approx(made[1][1], Elements.reach_of("fire", Seal.burst_radius(plain) * caster.grow_scale(25.0))), "%.2f" % made[1][1])

	# A real bolt carries how far it flew to where it lands.
	made.clear()
	var from: Vector3 = player.global_position + Vector3.UP * 1.2
	var to: Vector3 = from + Vector3(0, -1.0, -14.0)
	caster._launch(from, to, tree["k"][1], {"aim": Vector3.FORWARD}, 0.05)
	var waited := 0
	while made.is_empty() and waited < 240:
		await frames(1)
		waited += 1
	check("a real growing bolt lands and bursts", not made.is_empty())
	if not made.is_empty():
		var flown := from.distance_to(made[0][0])
		var expected: float = Elements.reach_of("fire", Seal.burst_radius(recipe) * caster.grow_scale(flown))
		check("...as big as how far it flew says", absf(made[0][1] - expected) < 0.35, "flew %.1f m: %.2f vs %.2f" % [flown, made[0][1], expected])

	scene.queue_free()
	await frames(5)
	print("grow: %d failures" % failures)
	quit(1 if failures > 0 else 0)
