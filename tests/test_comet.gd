extends SceneTree
# Checks the Comet stamp: a stamp with a scroll, a picture, words and an example; the bolt
# flies in an arc, high over the middle of its path, and lands on the spot; it passes over
# what is in the way (what it brings down is not stopped by a shield: tests/test_shield.gd);
# it costs a little more;
# without a line out it does nothing (and the board says so).
#   godot --headless --path . -s tests/test_comet.gd
const Bolt = preload("res://spells/bolt.gd")
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var bolts: Array = []
func _on_child(node: Node) -> void:
	if node.get_script() == Bolt:
		bolts.append(node)

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Comet is a stamp with a scroll", Seal.TRAITS.has("comet") and Spellbook.WORDS.has("comet"))
	check("...and a picture on the cards", CardArt.has_picture("comet"))
	check("...and an example to load", Seal.EXAMPLES.any(func(e): return e["seal"].get("comet", false)))
	var plain := Seal.recipe({"fire": 2, "arrows": [0.0]})
	var recipe := Seal.recipe({"fire": 2, "arrows": [0.0], "comet": true})
	var tree = Seal.to_tree(recipe)
	check("a comet seal's bolt is marked to arc", tree["r"] == "bolt" and tree.get("comet", false))
	check("its words say so", SealWords.describe(recipe).contains("from above"))
	check("it costs a little more", Seal.cost(recipe) > Seal.cost(plain) and Seal.cost(recipe) <= Seal.cost(plain) + Runes.COMET_COST + 1,
		"%d vs %d" % [Seal.cost(recipe), Seal.cost(plain)])
	var still := Seal.recipe({"fire": 1, "comet": true})
	check("with no line out it says it needs one", SealWords.describe(still).contains("needs a line out"))
	var trail = Seal.to_tree(Seal.recipe({"fire": 1, "arrows": [0.0], "comet": true, "trail": true}))
	check("a comet leaves no trail (too high)", trail["r"] == "bolt" and trail.get("comet", false))

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)
	# Clear the training skeletons out of the way.
	for c in get_nodes_in_group("creature"):
		if c.get_script() == Skeleton:
			c.global_position += Vector3(60, 0, 60)
	await frames(3)
	var from: Vector3 = caster.hand.global_position + Vector3.UP * 0.25
	var spot: Vector3 = player.global_position + Vector3(0, 0.3, -14)
	# A wall right in the way, at head height.
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4, 2.5, 0.5)
	wall.add_child(shape)
	world.add_child(wall)
	wall.global_position = player.global_position + Vector3(0, 1.2, -5)
	var landed_at := []
	caster._launch(from, spot, Runes.make("here"), {"aim": Vector3.FORWARD}, 0.0, null, true)
	await frames(2)
	check("a comet bolt flies", bolts.size() == 1)
	if bolts.size() == 1:
		var b = bolts[0]
		b.landed.connect(func(w): landed_at.append(w))
		check("...with an arc", b.arc_height >= caster.comet_low and b.arc_height <= caster.comet_high, str(b.arc_height))
		var highest := -INF
		for i in 240:
			if not is_instance_valid(b):
				break
			highest = maxf(highest, b.global_position.y)
			await physics_frame
		check("...it goes high over the middle", highest > spot.y + caster.comet_low * 0.8, "%.1f" % (highest - spot.y))
		check("...over the wall, and lands on the spot", landed_at.size() == 1 and landed_at[0].distance_to(spot) < 0.6,
			str(landed_at))
	wall.queue_free()

	scene.queue_free()
	await frames(5)
	print("comet: %d failures" % failures)
	quit(1 if failures > 0 else 0)
