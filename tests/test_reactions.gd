extends SceneTree
# Checks the reactions between spells and patches (world/elements.gd ZONE_CHANGES, run 101):
# one table holds them all and every spell's row names real patch kinds; the reactions that
# turn one patch into another are listed once each, with the spells that do it; in a wave
# run a reaction seen is kept (Records.reactions), in the sandbox it is not; a reaction kept
# in an old records file that no longer exists is dropped when read.
#   godot --headless --path . -s tests/test_reactions.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	var bad: Array = []
	for spell in Elements.ZONE_CHANGES:
		if not Elements.INFO.has(spell):
			bad.append(spell)
		for from in Elements.ZONE_CHANGES[spell]:
			var to: String = Elements.ZONE_CHANGES[spell][from]
			if not Zone.KINDS.has(from) or (to != "" and not Zone.KINDS.has(to)):
				bad.append("%s: %s>%s" % [spell, from, to])
	check("every reaction names a real spell and real patches", bad.is_empty(), str(bad))
	var list := Elements.reactions()
	var keys: Array = list.map(func(r): return Records.key(r["from"], r["to"]))
	var unique := {}
	for k in keys: unique[k] = true
	check("each reaction that turns a patch into another is listed once", list.size() > 5 and unique.size() == list.size(), str(keys))
	var steam: Array = list.filter(func(r): return r["from"] == "puddle" and r["to"] == "steam")
	check("puddle to steam is done by fire, firestorm and magma", steam.size() == 1 and steam[0]["by"] == ["fire", "firestorm", "magma"], str(steam))
	check("a patch simply going (fire on mud) is not listed", not keys.has("mud>"))
	# In play: frost on a puddle in a wave run is kept; in the sandbox it is not.
	for mode in ["sandbox", "waves"]:
		Records.reactions = []
		Game.mode = mode
		var scene: Node = load("res://forest.tscn").instantiate()
		root.add_child(scene)
		await frames(5)
		var mage: Node3D = scene.get_node("Player")
		var spot: Vector3 = mage.global_position + Vector3(6, 0, 0)
		var ground = Elements.ground_below(mage, spot + Vector3.UP * 3.0)
		Elements._lay_zone(scene, "puddle", ground, 2.0)
		await frames(2)
		Elements.infuse(mage, "frost", ground + Vector3.UP * 0.3, 2.0)
		await frames(2)
		var iced: Array = get_nodes_in_group("zone").filter(func(z): return z.kind == "ice")
		check(mode + ": frost on a puddle turns it to ice", iced.size() >= 1)
		if mode == "waves":
			check("in a wave run the reaction is kept", "puddle>ice" in Records.reactions, str(Records.reactions))
		else:
			check("in the sandbox it is not kept", Records.reactions.is_empty(), str(Records.reactions))
		scene.queue_free()
		await frames(3)
	check("a reaction is kept once", not Records.found_reaction("puddle", "ice") and Records.reactions.count("puddle>ice") == 1)
	# An old file: a reaction that no longer exists is dropped when read.
	Records.path = "user://records_reactions_test.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("records", "reactions", ["puddle>steam", "lava>gold"])
	cfg.save(Records.path)
	Spellbook.use_saves = true
	Records.reactions = []
	Records._loaded = false
	Records.load_once()
	check("an old file's reactions are read, and unknown ones dropped", Records.reactions == ["puddle>steam"], str(Records.reactions))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Records.path))
	Spellbook.use_saves = false
	print("FAILURES: ", failures)
	quit(failures)
