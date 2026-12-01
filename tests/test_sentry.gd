extends SceneTree
# Checks the Sentry stamp (run 218): a stamp with a scroll, a picture, words and an example, in
# the board's "In flight" group; where a sentry bolt lands it bursts, then fires SENTRY_SHOTS
# smaller bolts at the nearest creature, one a beat apart; with no line out it does nothing
# (and the board says so).
#   godot --headless --path . -s tests/test_sentry.gd
const Bolt = preload("res://spells/bolt.gd")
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
	check("Sentry is a stamp with a scroll", Seal.TRAITS.has("sentry") and Spellbook.WORDS.has("sentry"))
	check("...in the board's In flight group", "sentry" in StampRow.group_of("sentry")[2] and StampRow.group_of("sentry")[0] == "In flight")
	check("...and examples to load: Watchtower, Mortar, Hive (run 237)", ["Watchtower", "Mortar", "Hive"].all(func(n): return Seal.EXAMPLES.any(func(e): return e["name"] == n and e["seal"].get("sentry", false))))
	var recipe := Seal.recipe({"fire": 2, "arrows": [0.0], "sentry": true})
	var tree = Seal.to_tree(recipe)
	var volley = Runes.find(tree, "pulse")
	check("a sentry bolt's landing fires a volley", volley != null and Runes.repeats(volley) == Seal.SENTRY_SHOTS and Runes.find(volley, "seek") != null and Runes.find(volley, "dart") != null)
	check("its words say so", SealWords.describe(recipe).contains("fires %d smaller bolts" % Seal.SENTRY_SHOTS), SealWords.describe(recipe))
	check("it costs more than the same seal without it", Seal.cost(recipe) > Seal.cost(Seal.recipe({"fire": 2, "arrows": [0.0]})))
	var still := Seal.recipe({"fire": 1, "sentry": true})
	check("with no line out it says it needs one", SealWords.describe(still).contains("needs a line out"))
	check("...and fires nothing", Runes.find(Seal.to_tree(still), "pulse") == null)

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var player = get_first_node_in_group("player")
	var world: Node = player.get_parent()
	var caster: SpellCaster = player.spell_caster
	var land: Vector3 = player.global_position + Vector3(0, 0, -10)
	var ground = Elements.ground_below(player, land + Vector3.UP * 4.0)
	if ground != null:
		land = ground + Vector3.UP * 0.3
	# A skeleton a few metres from where it lands, standing still.
	var target: Node3D = null
	for c in get_nodes_in_group("creature"):
		if c == player:
			continue
		if target == null:
			target = c
			c.walk_speed = 0.0
			c.global_position = land + Vector3(4, 0, 0)
		else:
			c.global_position = player.global_position + Vector3(0, 0, 40)   # far away
	world.child_entered_tree.connect(_on_child)
	caster._run(tree["k"][1], {"aim": Vector3.FORWARD, "land": land}, 0.0)
	await frames(3)
	check("as it lands the first smaller bolt flies", bolts.size() == 1, str(bolts.size()))
	var runes: Array = world.get_children().filter(func(n): return n.get_script() == SpellCaster.SENTRY_RUNE)
	check("...and its rune hangs over the spot (run 224)", runes.size() == 1 and Vector2(runes[0].global_position.x - land.x, runes[0].global_position.z - land.z).length() < 0.1)
	check("...from where it landed, at the nearest creature", bolts.size() > 0 and Vector2(bolts[0].target.x - target.global_position.x, bolts[0].target.z - target.global_position.z).length() < 1.0)
	await create_timer(caster.pulse_delay * (Seal.SENTRY_SHOTS - 1) + 0.2).timeout
	check("...then the rest, a beat apart: %d in all" % Seal.SENTRY_SHOTS, bolts.size() == Seal.SENTRY_SHOTS, str(bolts.size()))
	await create_timer(0.6).timeout
	check("...and the rune is gone after the last", runes.all(func(r): return not is_instance_valid(r)))
	scene.queue_free()
	await frames(5)
	print("sentry: %d failures" % failures)
	quit(1 if failures > 0 else 0)
