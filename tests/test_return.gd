extends SceneTree
# Checks the Return stamp: a stamp with a scroll and words; a returning bolt's landing
# sends a smaller bolt back that bursts a few steps short of the mage; without a line out
# it does nothing (and the board says so).
#   godot --headless --path . -s tests/test_return.gd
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
	check("Return is a stamp with a scroll", Seal.TRAITS.has("return") and Spellbook.WORDS.has("return"))
	var recipe := Seal.recipe({"frost": 2, "arrows": [0.0], "return": true})
	var tree = Seal.to_tree(recipe)
	check("a returning bolt's landing sends a bolt homeward", Runes.find(tree, "homeward") != null)
	check("its words say so", SealWords.describe(recipe).contains("flies back"))
	check("with no line out it says it needs one", SealWords.describe(Seal.recipe({"frost": 1, "return": true})).contains("needs a line out"))
	check("...and makes no homeward bolt", Runes.find(Seal.to_tree(Seal.recipe({"frost": 1, "return": true})), "homeward") == null)

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	world.child_entered_tree.connect(_on_child)
	# What happens where the bolt lands, as if it had landed 12 m away.
	var away := Vector3(0, 0, -12)
	var land: Vector3 = player.global_position + away
	var ground = Elements.ground_below(player, land + Vector3.UP * 4.0)
	if ground != null:
		land = ground + Vector3.UP * 0.3
	caster._run(tree["k"][1], {"aim": Vector3.FORWARD, "land": land}, 0.0)
	await create_timer(3.0, false).timeout
	check("it bursts where it lands, then again", made.size() >= 2, str(made.size()))
	if made.size() >= 2:
		var home: Vector3 = player.global_position
		var second: Vector3 = made[1][0]
		var short := Vector2(second.x - home.x, second.z - home.z).length()
		check("...the second time a few steps in front of the mage", absf(short - caster.return_short) < 1.5, "%.1f m" % short)
		check("...smaller", made[1][1] < made[0][1], "%.1f vs %.1f" % [made[1][1], made[0][1]])
		check("...and the mage is not caught in it", short > made[1][1] * 0.8)

	var font := ThemeDB.fallback_font
	for i in Seal.TRAITS.size():
		var title: String = Seal.TRAITS[Seal.TRAITS.keys()[i]]["title"]
		check("'%s' fits on its button" % title, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, StampRow.TITLE_SIZE).x <= StampRow.title_room(StampRow.box(Vector2.ZERO, i, 400.0)))

	scene.queue_free()
	await frames(5)
	print("return: %d failures" % failures)
	quit(1 if failures > 0 else 0)
