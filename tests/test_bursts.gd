extends SceneTree
# Checks the shared layers of a burst (spells/explosion.gd): the light's flare and the
# mark left on the ground, both set per essence by one table row.
#   godot --headless --path . -s tests/test_bursts.gd
const Burst = preload("res://spells/explosion.gd")
var failures := 0
var scene: Node
var player: Node3D
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func marks() -> Array:
	return get_nodes_in_group("burst_mark")
func clear_marks() -> void:
	for m in marks(): m.free()

## A burst of `element` on the ground 6 m in front of the mage (or `up` metres above it).
func burst(element: String, up := 0.2, radius := 3.0) -> Node3D:
	var point := player.global_position + Vector3(0, 0, -6)
	var ground = Elements.ground_below(player, point + Vector3.UP * 4.0)
	Elements._show_burst(player.get_parent(), element, ground + Vector3.UP * up, radius)
	var all := player.get_parent().get_children().filter(func(c): return c.get_script() == Burst)
	return all[-1]

func _initialize() -> void:
	Spellbook.use_saves = false
	# The tables: every row is an essence and has every field.
	for key in Burst.MARKS:
		var row: Dictionary = Burst.MARKS[key]
		check("MARKS row %s is an essence or a blend with every field" % key, (key in Elements.ESSENCES or key in Elements.BLENDS.values())
			and ["pattern", "color", "glow", "size", "glow_time", "linger"].all(func(f): return row.has(f)))
	for key in Burst.FLARES:
		check("FLARES row %s is an essence with every field" % key, key in Elements.ESSENCES
			and ["peak", "end", "time", "flicker"].all(func(f): return Burst.FLARES[key].has(f)))
	var mark_shader: Shader = load("res://spells/fx/ground_mark.gdshader")
	var patterns := {}
	for key in Burst.MARKS:
		var pattern: int = Burst.MARKS[key]["pattern"]
		if key in Elements.ESSENCES:
			patterns[pattern] = true
		check("MARKS row %s's pattern is drawn by the mark shader" % key, pattern == 0 or mark_shader.code.contains("pattern == %d" % pattern) or (pattern == 3 and mark_shader.code.contains("// Swept")))
	check("no two essences share a mark pattern", patterns.size() == Elements.ESSENCES.size())
	check("only cracked marks glow along their cracks", Burst.MARKS.keys().all(func(k): return Burst.MARKS[k].get("hot", 0.0) == 0.0 or Burst.MARKS[k]["pattern"] == 5))
	for key in Burst.FLARES:
		check("FLARES row %s flares and goes out within a second" % key, Burst.FLARES[key]["time"] <= 1.0 and Burst.FLARES[key]["peak"] >= 1.0)
	# Bolts read in daylight: drawn as colour, not added light (run 31).
	var bolt: Node = load("res://spells/bolt.tscn").instantiate()
	bolt.tint = Color(0.3, 0.6, 1.0)
	bolt.target = Vector3(0, 0, -20)
	root.add_child(bolt)
	bolt.set_physics_process(false)
	await process_frame
	var core_mat: StandardMaterial3D = bolt.get_node("Core").material_override
	var glow_mat: StandardMaterial3D = bolt.get_node("Glow").material_override
	check("a bolt's head and glow are drawn as colour, not added light", core_mat.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and glow_mat.blend_mode == BaseMaterial3D.BLEND_MODE_MIX)
	check("...in the colour of its essence", glow_mat.albedo_color.b > glow_mat.albedo_color.r and bolt.get_node("Light").light_color == bolt.tint)
	# Run 104: judged from the side, the head has a hot centre drawn over its glow, and the tail fades out behind.
	check("a bolt's core is near white and drawn after its glow", core_mat.render_priority > glow_mat.render_priority and core_mat.albedo_color.get_luminance() > glow_mat.albedo_color.get_luminance())
	var tails: Array = bolt.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is CylinderMesh)
	check("its tail is the named length and fades from the head", tails.size() == 1 and is_equal_approx(tails[0].mesh.height, bolt.TAIL_LENGTH) and tails[0].mesh.material.albedo_texture is GradientTexture2D)
	check("...and its trail fades in that colour too", bolt.get_node("Trail").color_ramp.get_color(0).b > bolt.get_node("Trail").color_ramp.get_color(0).r)
	bolt.free()
	# Ground patches are lifted toward the camera like the marks, so far ones are not lost in the ground (run 45).
	var patch_code: String = load("res://world/patch.gdshader").code
	check("ground patches are drawn lifted toward the camera", patch_code.contains("view.z += lift"))
	var fireball: Shader = load("res://spells/fx/fireball.gdshader")
	check("the fireball is drawn as colour, not added light, so it stays orange in daylight",
		fireball.code.contains("blend_mix") and not fireball.code.contains("blend_add"))

	Game.mode = "sandbox"
	scene = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	player = get_first_node_in_group("player")

	var b := burst("fire")
	await frames(2)
	check("a fire burst leaves a scorch mark", marks().size() == 1)
	if marks().size() == 1:
		var m: Node3D = marks()[0]
		var ground = Elements.ground_below(player, m.global_position + Vector3.UP)
		check("...lying on the ground", ground != null and absf(m.global_position.y - ground.y) < 0.1, str(m.global_position))
		check("...in the scorch pattern", m.material_override.get_shader_parameter("pattern") == 0)
		check("...belonging to the world, not the burst", m.get_parent() == b.get_parent())
	var light: OmniLight3D = b.get_node("Light")
	check("the fire light flares above the plain flash", light.light_energy > clampf(3.0 * 2.0, 1.0, 5.0), str(light.light_energy))
	await create_timer(1.0).timeout
	check("...and is out within a second", light.light_energy < 0.05, str(light.light_energy))
	await create_timer(2.0).timeout
	check("the burst is gone but its mark is still there", not is_instance_valid(b) and marks().size() == 1)
	var fire_row: Dictionary = Burst.MARKS["fire"]
	await create_timer(fire_row["linger"] + Burst.MARK_FADE - 3.0 + 0.6).timeout
	check("...until it has lingered and faded out", marks().is_empty())

	clear_marks()
	burst("frost")
	await frames(2)
	check("a frost burst leaves a rime mark", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == 1)
	clear_marks()

	burst("water")
	await frames(2)
	check("a water burst leaves wet ground", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == 2)
	if marks().size() == 1:
		check("...wider than the puddle it lays, so the splash shows past it", (marks()[0].mesh as PlaneMesh).size.x > 3.0 * 2.0)
	clear_marks()

	burst("wind")
	await frames(2)
	check("a wind burst leaves grass swept flat", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == 3)
	clear_marks()

	for essence in ["lightning", "earth"]:
		burst(essence)
		await frames(2)
		check("a %s burst leaves its own mark" % essence, marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == Burst.MARKS[essence]["pattern"])
		clear_marks()
	check("every essence leaves a mark and flares its own light", Elements.ESSENCES.all(func(e): return Burst.MARKS.has(e) and Burst.FLARES.has(e)))

	burst("ice")   # frost + water, no row of its own
	await frames(2)
	check("a blend with no row leaves one mark, its first essence's", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == 1)
	clear_marks()
	burst("steam")   # fire + water: wet, not fire's scorch
	await frames(2)
	check("steam leaves its own wet mark, not fire's scorch", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == 2)
	clear_marks()
	# Run 53: wet marks got a tide line at the soaked edge so they read in sun; its
	# strength is a named constant in the shader, and the steam and storm pool rows stay dark.
	var mark_code: String = load("res://spells/fx/ground_mark.gdshader").code
	check("the wet mark's tide line is a named constant", mark_code.contains("const float WET_TIDE ") and mark_code.contains("WET_TIDE)"))
	check("steam's and storm pool's wet marks are dark enough to read", ["steam", "stormpool"].all(func(k): return Burst.MARKS[k]["color"].a >= 0.65 and Burst.MARKS[k]["color"].get_luminance() < 0.15))
	burst("magma")
	await frames(2)
	check("magma leaves cracks that glow", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("pattern") == 5
		and marks()[0].material_override.get_shader_parameter("hot") > 0.5)
	clear_marks()
	burst("earth")
	await frames(2)
	check("earth's cracks do not glow", marks().size() == 1 and marks()[0].material_override.get_shader_parameter("hot") == 0.0)
	clear_marks()

	burst("fire", 20.0)
	await frames(2)
	check("a burst high in the air leaves no mark", marks().is_empty())

	for i in Burst.MAX_MARKS + 6:
		burst("fire")
	await frames(3)
	check("never more than MAX_MARKS marks at once", marks().size() <= Burst.MAX_MARKS, str(marks().size()))

	# Run 83: a blend with a row in BLEND_LOOKS is drawn as its own thing from the signatures,
	# in its own colours, not as its two essences' signatures at once.
	var probe: Node = Burst.new()
	var bad_rows: Array = []
	for blend in Burst.BLEND_LOOKS:
		if not blend in Elements.BLENDS.values():
			bad_rows.append(blend)
		for layer in Burst.BLEND_LOOKS[blend]["layers"]:
			if not probe.has_method("_" + layer[0]):
				bad_rows.append("%s: %s" % [blend, layer[0]])
	probe.free()
	check("every BLEND_LOOKS row is a blend and names signatures that exist", bad_rows.is_empty(), str(bad_rows))
	check("steam, firestorm and magma each have a look of their own", ["steam", "firestorm", "magma"].all(func(b): return Burst.BLEND_LOOKS.has(b)))
	check("steam is a white cloud: no fireball, a plume", Burst.layers("steam", ["fire", "water"]).all(func(l): return l[0] != "fire")
		and Burst.layers("steam", ["fire", "water"]).any(func(l): return l[0] == "plume"))
	check("firestorm is a fire whirl: the whirlwind, not fire's ball", Burst.layers("firestorm", ["fire", "wind"]).map(func(l): return l[0]) == ["wind", "embers"])
	check("a blend with no look shows both essences, each a little smaller", Burst.layers("no-such-blend", ["earth", "frost"]) == [["earth", Burst.BLEND_STRENGTH, {}], ["frost", Burst.BLEND_STRENGTH, {}]]
		and Burst.layers("fire", []) == [["fire", 1.0, {}]])
	var materials := func(node: Node) -> Array:
		return node.find_children("*", "MeshInstance3D", true, false).map(func(m): return m.material_override).filter(func(m): return m is ShaderMaterial).map(func(m): return m.shader)
	var storm := burst("firestorm")
	await frames(2)
	check("firestorm's whirl is solid colour, so its flames keep their colour in daylight", materials.call(storm).has(Burst.WHIRL_SOLID) and not materials.call(storm).has(Burst.WHIRL))
	var cloud := burst("steam")
	await frames(2)
	check("steam draws no fireball", not materials.call(cloud).has(Burst.FIREBALL))
	var lava := burst("magma")
	await frames(2)
	var lava_ball: Array = lava.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.material_override is ShaderMaterial and m.material_override.shader == Burst.FIREBALL)
	check("magma's ball has a dark crust, not fire's bright orange", lava_ball.size() == 1 and lava_ball[0].material_override.get_shader_parameter("cool").get_luminance() < 0.15)
	# Run 84: rupture, plasma and thunderclap.
	check("rupture is ice tearing out with a shockwave, no fireball", Burst.layers("rupture", ["fire", "frost"]).map(func(l): return l[0]) == ["frost", "shockwave"])
	check("thunderclap is one stroke, a shockwave and a crackling ring (run 251), no whirlwind", Burst.layers("thunderclap", ["lightning", "wind"]).map(func(l): return l[0]) == ["lightning", "shockwave", "crackle"]
		and Burst.BLEND_LOOKS["thunderclap"]["layers"][0][1]["strokes"] == 1)
	# Run 284: lightning's scorch smokes a moment, and stops; fire's does not.
	clear_marks()
	burst("lightning")
	await frames(3)
	var scorch: Array = marks()
	var curl: Array = scorch[0].find_children("MarkSmoke", "CPUParticles3D", false, false) if scorch.size() == 1 else []
	check("a lightning scorch sends up a curl of smoke", curl.size() == 1 and curl[0].emitting and curl[0].direction.y > 0.9, str(scorch.size()))
	await create_timer(Burst.MARKS["lightning"]["smoke"] + 0.3).timeout
	check("...for a moment only", curl.size() == 1 and is_instance_valid(curl[0]) and not curl[0].emitting)
	clear_marks()
	burst("fire")
	await frames(3)
	check("...fire's scorch has none", marks().size() == 1 and marks()[0].find_children("MarkSmoke", "", false, false).is_empty())
	clear_marks()
	# Run 283: a plain wind burst in the forest brings leaves swirling down; a firestorm does not.
	Biomes.current = "forest"
	var gust := burst("wind")
	var leafless := burst("firestorm")
	await frames(2)
	var fall: Array = gust.find_children("Leaves", "CPUParticles3D", true, false)
	check("a wind burst in the forest brings leaves down", fall.size() == 1 and fall[0].direction.y < 0.0 and fall[0].gravity.y > -3.0, str(fall.size()))
	check("...and stays until the last is down", gust.life >= Burst.LEAF_FALL)
	check("...a firestorm's wind does not", leafless.find_children("Leaves", "", true, false).is_empty())
	Biomes.current = "frozen_ruins"
	var cold := burst("wind")
	await frames(2)
	check("...nor wind in the frozen ruins (bare trees)", cold.find_children("Leaves", "", true, false).is_empty())
	Biomes.current = "forest"
	# Run 251: a thunderclap's ring of sparks crackles on the ground for a moment, after the shockwave.
	var clap := burst("thunderclap")
	await frames(2)
	var crackle: Array = clap.find_children("Crackle", "CPUParticles3D", true, false)
	check("a thunderclap leaves a crackling ring", crackle.size() == 1, str(crackle.size()))
	if crackle.size() == 1:
		var ring: CPUParticles3D = crackle[0]
		check("...on the ground, round the burst, wider than the burst", ring.emission_shape == CPUParticles3D.EMISSION_SHAPE_RING and ring.emission_ring_axis == Vector3.UP
			and ring.emission_ring_radius > clap.radius and ring.position.y <= 0.0, str(ring.emission_ring_radius))
		check("...not at once: it waits for the shockwave", not ring.emitting)
		await create_timer(Burst.CRACKLE_DELAY + 0.1).timeout
		check("...then crackles", is_instance_valid(ring) and ring.emitting)
		check("...in blinks (each spark short-lived, so it flickers)", ring.lifetime < 0.3 and not ring.one_shot)
		await create_timer(Burst.CRACKLE_TIME).timeout
		check("...and stops before the burst is gone", is_instance_valid(ring) and not ring.emitting)
	check("only the thunderclap crackles", Burst.BLEND_LOOKS.keys().filter(func(k): return Burst.BLEND_LOOKS[k]["layers"].any(func(l): return l[0] == "crackle")) == ["thunderclap"])
	var before_arcs: Array = player.get_parent().get_children().filter(func(c): return c.get_script() == Burst.ARC)
	burst("plasma")
	await frames(2)
	var pink: Array = player.get_parent().get_children().filter(func(c): return c.get_script() == Burst.ARC and not c in before_arcs)
	check("plasma's lightning is pink", not pink.is_empty() and pink.all(func(a): return a.color == Burst.BLEND_LOOKS["plasma"]["layers"][0][1]["bolt"]), str(pink.size()))
	# Run 86: ice, rain and storm pool.
	check("ice is a dense crown of ice and one cold ring, no water column", Burst.layers("ice", ["frost", "water"]).map(func(l): return l[0]) == ["frost", "shockwave"]
		and Burst.BLEND_LOOKS["ice"]["layers"][0][1]["spikes"] > 1.0)
	check("rain is a downpour, no whirlwind", Burst.layers("rain", ["water", "wind"]).map(func(l): return l[0]) == ["downpour", "shockwave"])
	check("storm pool is charged water: arcs across a splash, no bolt from the sky", Burst.layers("stormpool", ["lightning", "water"]).map(func(l): return l[0]) == ["water", "lightning"]
		and Burst.BLEND_LOOKS["stormpool"]["layers"][1][1]["strokes"] == 0)
	var shower := burst("rain")
	await frames(2)
	var streaks: Array = shower.find_children("*", "CPUParticles3D", true, false).filter(func(c): return c.direction == Vector3.DOWN and c.position.y > 2.0)
	check("rain falls from above the burst", streaks.size() == 1, str(streaks.size()))
	# Run 87: mud, blizzard and hail.
	check("mud is a brown splash: its column is brown, not water's blue", Burst.layers("mud", ["earth", "water"]).map(func(l): return l[0]) == ["water", "earth"]
		and Burst.BLEND_LOOKS["mud"]["layers"][0][1]["column"].r > Burst.BLEND_LOOKS["mud"]["layers"][0][1]["column"].b)
	check("blizzard is a white whirl, snow whirling round it (run 144) and falling, no ice spikes", Burst.layers("blizzard", ["frost", "wind"]).map(func(l): return l[0]) == ["wind", "flurry", "downpour"])
	check("hail is ice stones pelting down, no bolt from the sky and no spikes", Burst.layers("hail", ["frost", "lightning"]).map(func(l): return l[0]) == ["downpour", "shockwave"])
	var snow := burst("blizzard")
	var stones := burst("hail")
	await frames(2)
	var falling := func(node: Node) -> Array:
		return node.find_children("*", "CPUParticles3D", true, false).filter(func(c): return c.direction == Vector3.DOWN and c.position.y > 2.0)
	var flakes: Array = falling.call(snow)
	var ice: Array = falling.call(stones)
	check("blizzard's snow falls slower and lives longer than hail's stones", flakes.size() == 1 and ice.size() == 1
		and flakes[0].initial_velocity_max < ice[0].initial_velocity_max and flakes[0].lifetime > ice[0].lifetime)
	check("snowflakes are round, not rain's streaks", flakes.size() == 1 and absf((flakes[0].mesh as SphereMesh).height - (flakes[0].mesh as SphereMesh).radius * 2.0) < 0.01)
	# Run 88: glacier, boulder and lodestone, the last three; every blend now has a look.
	check("every one of the fifteen blends has a look of its own", Elements.BLENDS.values().all(func(b): return Burst.BLEND_LOOKS.has(b)),
		str(Elements.BLENDS.values().filter(func(b): return not Burst.BLEND_LOOKS.has(b))))
	check("glacier is a tower: taller, more upright spikes than plain frost", Burst.layers("glacier", ["earth", "frost"])[0][0] == "frost"
		and Burst.BLEND_LOOKS["glacier"]["layers"][0][1]["tall"] > 1.5 and Burst.BLEND_LOOKS["glacier"]["layers"][0][1]["lean"] < 0.5)
	check("boulder is big rocks and a dust ring, no whirlwind", Burst.layers("boulder", ["earth", "wind"]).map(func(l): return l[0]) == ["earth", "shockwave"]
		and Burst.BLEND_LOOKS["boulder"]["layers"][0][1]["chunk"] > 0.3)
	check("lodestone pulls inward, no bolt from the sky", Burst.layers("lodestone", ["earth", "lightning"]).map(func(l): return l[0]) == ["pull", "lightning"]
		and Burst.BLEND_LOOKS["lodestone"]["layers"][1][1]["strokes"] == 0)
	var drag := burst("lodestone")
	await frames(2)
	var inward: Array = drag.find_children("*", "CPUParticles3D", true, false).filter(func(c): return c.radial_accel_max < 0.0)
	check("lodestone's stones are pulled to the middle", inward.size() == 1 and inward[0].emission_ring_radius > 2.0, str(inward.size()))
	var tower := burst("glacier")
	await frames(2)
	var tallest := 0.0
	for spike in tower.find_children("*", "MeshInstance3D", true, false):
		if spike.mesh is CylinderMesh and spike.mesh.top_radius == 0.0:
			tallest = maxf(tallest, spike.mesh.height)
	check("glacier's ice stands taller than a plain frost burst's can", tallest > 1.7 * (0.6 + 3.0 * 0.25), str(tallest))
	var plain := Burst.ARC.new()
	check("plain lightning keeps its pale yellow", plain.color.r > 0.95 and plain.color.b < 0.8)
	plain.free()
	clear_marks()
	# Run 134 (Nika's note: Boulder raised a pillar as well as a boulder): its grey ball and rising
	# smoke read as a stone pillar, so a Boulder's burst has no smoke and only a faint ball.
	var rock := burst("boulder")
	await frames(1)
	var ball_alpha: float = rock.flash.material_override.albedo_color.a
	var stone := burst("earth")
	await frames(1)
	check("a Boulder's ball is faint beside earth's (no stone pillar look)", ball_alpha < stone.flash.material_override.albedo_color.a * 0.5,
		"%.2f" % ball_alpha)
	check("...and it leaves no rising smoke", Burst.BLEND_LOOKS["boulder"].get("smoke", true) == false)
	clear_marks()
	# Run 141 (Nika's note: frost in the air threw up the same ground spikes): spikes only where a
	# frost burst meets the ground; in the air it throws shards instead.
	var low := burst("frost", 0.3)
	await frames(1)
	var spikes_low := low.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is CylinderMesh).size()
	var high := burst("frost", 6.0)
	await frames(1)
	var spikes_high := high.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is CylinderMesh).size()
	var shards_high := high.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is PrismMesh).size()
	check("frost on the ground raises spikes", spikes_low > 0, str(spikes_low))
	check("frost in the air raises none, and throws shards", spikes_high == 0 and shards_high > 0, "%d spikes, %d shards" % [spikes_high, shards_high])
	clear_marks()

	scene.queue_free()
	await frames(5)
	print("FAILURES: ", failures)
	quit(failures)
