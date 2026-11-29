extends SceneTree
# Checks the Aura stamp (Gio's buffs): with no line out a seal wraps the mage in its essence
# for a while instead of bursting; wind speeds the mage, earth halves hits, water heals,
# fire bursts around the mage (sparing them); a blend gives both; it wears off; with a line
# out it does nothing and the board says so.
#   godot --headless --path . -s tests/test_aura.gd
const Burst = preload("res://spells/explosion.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
var bursts := 0
func _on_child(node: Node) -> void:
	if node.get_script() == Burst:
		bursts += 1

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Aura is a stamp with a scroll", Seal.TRAITS.has("aura") and Spellbook.WORDS.has("aura"))
	var tree = Seal.to_tree(Seal.recipe({"wind": 1, "earth": 1, "aura": true}))
	check("with no line out, the seal is an aura and nothing else", tree != null and tree["r"] == "aura" and tree["n"] == 2)
	check("...and its words say what it gives", SealWords.describe(Seal.recipe({"wind": 1, "earth": 1, "aura": true})).contains("faster"))
	var flying = Seal.to_tree(Seal.recipe({"wind": 1, "arrows": [0.0], "aura": true}))
	check("with a line out it is a plain bolt", Runes.find(flying, "aura") == null and flying["r"] == "bolt")
	check("...and the board says Aura needs no line out", SealWords.describe(Seal.recipe({"wind": 1, "arrows": [0.0], "aura": true})).contains("only with no line out"))
	check("an aura costs more than the same seal's burst", Seal.cost(Seal.recipe({"wind": 1, "earth": 1, "aura": true})) > Seal.cost(Seal.recipe({"wind": 1, "earth": 1})))

	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var waves = get_first_node_in_group("waves")
	waves.state = "off"
	var mage = get_first_node_in_group("player")
	mage.get_parent().child_entered_tree.connect(_on_child)
	mage.spell_caster.cast(tree)
	await frames(2)
	check("casting it wraps the mage in wind and earth (a blend gives both)", mage.aura.has("wind") and mage.aura.has("earth"))
	check("...and says so by its parts, not the blend's name", mage.message.contains("wind") and mage.message.contains("earth") and not mage.message.contains("boulder"), mage.message)
	check("wind: the mage moves faster", mage.aura.speed() > 1.0)
	check("earth: a hit of 2 takes 1", mage.aura.guarded(2) == 1 and mage.aura.guarded(1) == 1)
	mage.health = mage.max_health - 3
	mage.spell_caster.cast(Seal.to_tree(Seal.recipe({"water": 1, "aura": true})))
	var before_health: int = mage.health
	await create_timer(MageAura.PULSE * 1.5).timeout
	check("water: the mage heals", mage.health > before_health, "%d -> %d" % [before_health, mage.health])
	bursts = 0
	mage.spell_caster.cast(Seal.to_tree(Seal.recipe({"fire": 1, "aura": true})))
	await create_timer(MageAura.PULSE * 2.2).timeout
	check("fire: bursts go off around the mage", bursts >= 2, str(bursts))
	check("...and spare the mage", mage.health >= before_health)
	var lasts: float = MageAura.BASE_TIME + MageAura.TIME_PER_MARK * 2
	await create_timer(lasts + 0.5).timeout
	check("it wears off", not mage.aura.has("wind") and not mage.aura.has("fire") and mage.aura.speed() == 1.0)

	var font := ThemeDB.fallback_font
	for i in Seal.TRAITS.size():
		var title: String = Seal.TRAITS[Seal.TRAITS.keys()[i]]["title"]
		check("'%s' fits on its button" % title, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, StampRow.TITLE_SIZE).x <= StampRow.title_room(StampRow.box(Vector2.ZERO, i, 400.0)))
	scene.queue_free()
	await frames(5)
	print("aura: %d failures" % failures)
	quit(1 if failures > 0 else 0)
