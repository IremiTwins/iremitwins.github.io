extends SceneTree
const Atmosphere := preload("res://world/atmosphere.gd")
# Checks the biome table (world/biomes.gd, run 177; loop/ARENA_PLAN.md slice 1): the forest is
# its first row, with everything world/forest.gd builds from, and the level builds from it.
#   godot --headless --path . -s tests/test_biomes.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

const KEYS := ["name", "ground", "trees", "tree_count", "leaf_shades", "rocks", "rock_count", "bushes",
	"bush_count", "grass", "grass_count", "grass_tint", "mushroom_count", "petals", "flower_count", "ambient", "air", "motes", "rise", "breath", "edge_ruins", "prints"]

func _initialize() -> void:
	check("the forest is the place built by default", Biomes.current == "forest" and Biomes.now() == Biomes.FOREST)
	for id in Biomes.ALL:
		var row: Dictionary = Biomes.ALL[id]
		var missing := KEYS.filter(func(k): return not row.has(k))
		check("%s has everything the level builds from" % id, missing.is_empty(), str(missing))
		check("...three ground colours, and models that exist", row["ground"].size() == 3
			and (row["trees"] + row["rocks"] + row["bushes"] + row["grass"]).all(func(m): return ResourceLoader.exists("res://nature/kaykit/%s_Color1.gltf" % m)))
	var was := Biomes.current
	Biomes.current = "nowhere"
	var fallback := Biomes.now()
	Biomes.current = was
	check("an unknown place falls back to the forest", fallback == Biomes.FOREST)
	# Run 179: the air and what drifts in it.
	check("the forest's air is the atmosphere's own (no overrides)", Biomes.FOREST["air"].is_empty() and Biomes.FOREST["motes"] == "pollen")
	Biomes.current = "frozen_ruins"
	var cold := Atmosphere.build()
	check("the ruins' air is colder: their fog and sky, thicker fog", cold.fog_light_color == Biomes.FROZEN_RUINS["air"]["sky_horizon"] and cold.fog_density > Atmosphere.FOG_DENSITY)
	Biomes.current = "forest"
	var warm := Atmosphere.build()
	check("...and the forest's is as it was", warm.fog_light_color == Atmosphere.SKY_HORIZON and is_equal_approx(warm.fog_density, Atmosphere.FOG_DENSITY))
	check("snow falls in the ruins, pollen drifts in the forest", Biomes.FROZEN_RUINS["motes"] == "snow" and Ambience.SNOW["gravity"].y < 0.0 and Ambience.POLLEN["gravity"] == Vector3.ZERO)
	# Run 194: a skeleton rising throws up the place's ground: earth in the forest, snow in the ruins.
	check("a rise throws up the place's ground (earth, then snow)", Biomes.FOREST["rise"]["clod"].v < 0.5 and Biomes.FROZEN_RUINS["rise"]["clod"].v > 0.8
		and not FileAccess.get_file_as_string("res://creatures/spawn_dirt.gd").contains("const EARTH"))
	# Run 186: each place has its own sound; the ruins' is a cold wind, not the forest's birds.
	check("every place's sound exists, and the ruins sound unlike the forest", Biomes.ALL.values().all(func(r): return Sound.FILES.has(r["ambient"]))
		and Biomes.FROZEN_RUINS["ambient"] != Biomes.FOREST["ambient"])
	var text := FileAccess.get_file_as_string("res://world/forest.gd")
	check("the level keeps no lists of its own (one home: the biome)", not text.contains("const TREE_MODELS") and not text.contains("const LEAF_SHADES") and text.contains("Biomes.now()"))
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var land: Node = scene.get_node("Land")
	var grass_count := 0
	for n in land.get_children():
		if n is MultiMeshInstance3D and n.name.begins_with("Grass"):
			grass_count += n.multimesh.instance_count
	check("the forest is built from its row (its grass, all of it)", grass_count > 0 and grass_count <= Biomes.FOREST["grass_count"], str(grass_count))
	# Run 198: the hero's breath shows in the cold ruins, not in the forest.
	# Run 204: the stumps, logs and old stones are drawn one MultiMesh per model, each still with a collider.
	var props: Node = scene.get_node("Land/Props")
	var together: Array = props.get_children().filter(func(c): return c is MultiMeshInstance3D and c.name.begins_with("Many_"))
	var copies := 0
	for m in together:
		copies += m.multimesh.instance_count
	check("repeated props are drawn together, one MultiMesh per model", together.size() >= 4 and copies >= 15, "%d nodes, %d copies" % [together.size(), copies])
	var forest_stones := 0   # the old ring of stones, in every place
	for m in together.filter(func(c): return c.name.begins_with("Many_statue")):
		forest_stones += m.multimesh.instance_count
	check("...and none of them is also a scene of its own", props.get_children().filter(func(c): return String(c.scene_file_path).contains("stump_")).is_empty())
	check("no breath in the warm forest", scene.get_node_or_null("Breath") == null and not Biomes.FOREST["breath"])
	scene.queue_free()
	await frames(3)
	Biomes.current = "frozen_ruins"
	var ruins: Node = load("res://forest.tscn").instantiate()
	Biomes.current = "frozen_ruins"
	root.add_child(ruins)
	await frames(5)
	var breath: Node = ruins.get_node_or_null("Breath")
	check("in the ruins the hero's breath shows, a puff now and then", Biomes.FROZEN_RUINS["breath"] and breath is CPUParticles3D and breath.get_child(0) is Timer
		and is_equal_approx(breath.get_child(0).wait_time, Ambience.BREATH_EVERY))
	# Run 202: broken columns round the ruins' clearing, none added in the forest.
	var columns := func(level: Node) -> int:   # stone pieces drawn together, one MultiMesh per model (run 204; headless keeps no places, so count them)
		var n := 0
		for many in level.get_node("Land/Props").get_children().filter(func(c): return c is MultiMeshInstance3D and c.name.begins_with("Many_statue")):
			n += many.multimesh.instance_count
		return n
	check("the ruins have broken columns round their clearing", columns.call(ruins) - forest_stones >= Biomes.FROZEN_RUINS["edge_ruins"] / 2, "%d against the forest's %d" % [columns.call(ruins), forest_stones])
	# Run 203: footprints in snow are bluer, deeper and last longer; the forest's are as they were.
	var prints: Footprints = get_nodes_in_group("player")[0].find_children("*", "Footprints", true, false).front() if not get_nodes_in_group("player").is_empty() else null
	var snow: Dictionary = Biomes.FROZEN_RUINS["prints"]
	check("footprints in snow are bluer, deeper and last longer", snow["color"].b > snow["color"].r and snow["strength"] >= Footprints.STRENGTH and snow["life"] > Footprints.LIFE
		and Biomes.FOREST["prints"].is_empty())
	check("...and the ruins' hero leaves them", prints == null or prints._look["life"] == snow["life"], str(prints._look if prints != null else "no prints node"))
	Biomes.current = "forest"
	quit(1 if failures > 0 else 0)
