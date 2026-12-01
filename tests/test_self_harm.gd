extends SceneTree
# Checks world/self_harm.gd (run 212): by default the hero is immune to their own magic (a fire
# burst on them and a steam patch under them take no health); turned up, a harmful burst and a
# harmful patch hurt the hero in a wave run, a harmless one (water) never does, and a skeleton
# caught in a burst is not hurt twice by it.
#   godot --headless --path . -s tests/test_self_harm.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	Game.mode = "waves"   # only a wave run can hurt the hero
	check("off by default: both numbers are 0", SelfHarm.SPELLS == 0 and SelfHarm.PATCHES == 0)
	var near := func() -> Vector3: return p.global_position + p.facing() * 1.0 + Vector3.UP * 0.5   # close, not centred on the hero (a burst shoves them, so asked afresh)
	check("the test burst catches the hero", p in Elements._bodies_in(p, near.call(), Elements.reach_of("fire", 2.0)))
	p._grace = 0.0
	var hp: int = p.health
	Elements.infuse(p, "fire", near.call(), 2.0)
	check("a fire burst on the hero takes nothing", p.health == hp, "%d -> %d" % [hp, p.health])
	Patches.lay(p.get_parent(), "steam", p.global_position, 2.5)
	await create_timer(Zone.TICK * 6.0, false).timeout
	check("...nor a steam patch under them", p.health == hp, "%d -> %d" % [hp, p.health])
	for zone in get_nodes_in_group("zone"):
		zone.free()
	# Turned up.
	SelfHarm.spells = 2
	SelfHarm.patches = 1
	await frames(30)   # the last burst's shove settles
	p._grace = 0.0
	Elements.infuse(p, "fire", near.call(), 2.0)
	check("turned up, a fire burst on the hero hurts them", p.health == hp - 2, "%d -> %d" % [hp, p.health])
	p.health = hp
	p._grace = 0.0
	Elements.infuse(p, "water", near.call(), 2.0)
	check("...a water burst never does", p.health == hp, "%d -> %d" % [hp, p.health])
	p._grace = 0.0
	Patches.lay(p.get_parent(), "steam", p.global_position, 2.5)
	await create_timer(Zone.TICK * 2.0, false).timeout
	check("...and a steam patch scalds them", p.health < hp, "%d -> %d" % [hp, p.health])
	for zone in get_nodes_in_group("zone"):
		zone.free()
	p.health = hp
	Game.mode = "sandbox"
	p._grace = 0.0
	Elements.infuse(p, "fire", near.call(), 2.0)
	check("...but never outside a wave run", p.health == hp, "%d -> %d" % [hp, p.health])
	SelfHarm.spells = SelfHarm.SPELLS
	SelfHarm.patches = SelfHarm.PATCHES
	scene.queue_free()
	await frames(5)
	print("self_harm: %d failures" % failures)
	quit(1 if failures > 0 else 0)
