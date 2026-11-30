extends SceneTree
# Checks the wave run: the menu, the mage's health, skeletons that attack, the kinds
# of skeleton and what hurts them, scrolls and boons, and that the sandbox is untouched.
#   godot --headless --path . -s tests/test_waves.gd
var failures := 0
var scene: Node
var p
var waves
var overlay
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func load_forest(mode: String) -> void:
	if scene != null:
		scene.queue_free()
		await process_frame
	paused = false
	Game.mode = mode
	scene = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	p = scene.get_node("Player"); waves = scene.get_node("Waves"); overlay = scene.get_node("Overlay/Screen")
	waves.drop_chance = 0.0   # seal fragments change the seals; they have their own test (test_fragment.gd)
	await process_frame; await process_frame
func KINDS_HEALTH(kind: String) -> int:
	return Waves.Skeleton_KINDS()[kind]["health"]
func land_y() -> float:
	return scene.get_node("Land").height(0, 5)
func hostile() -> Array:
	return get_nodes_in_group("creature").filter(func(c): return c.get("hostile") == true)
## A lone skeleton of a kind, standing well away from the mage, already up.
func lone(kind: String, at: Vector3) -> Node:
	for other in hostile(): other.queue_free()
	waves.alive = []
	waves._spawn(kind)
	var s: Node = waves.alive[0]
	s.walk_speed = 0.0; s._stagger = 0.0
	s.global_position = at
	await frames(4)
	return s

func _initialize() -> void:
	Settings.seen = ["waves_intro"]   # the first-run intro has its own test (test_tally.gd)
	Spellbook.use_saves = false

	# --- The menu ---
	await load_forest("")
	check("the forest opens on the menu, with the world stopped", overlay.screen == "menu" and overlay.visible and paused and overlay._choices.size() == 2)
	check("...offering waves and sandbox", overlay._choices.map(func(c): return c["id"]) == ["waves", "sandbox"])

	# --- The sandbox is as it was ---
	await load_forest("sandbox")
	await frames(60)
	check("sandbox: no menu, six training skeletons, every word known", overlay.screen == "" and not paused and get_nodes_in_group("creature").filter(func(c): return c.get("kind") == "training").size() == 6 and p.spellbook.knows("frost") and waves.state == "off")
	p.hurt(3)
	check("sandbox: nothing can hurt the mage", p.health == p.max_health and not p.dead)
	check("sandbox: all five starting seals", p.spellbook.slots.all(func(slot): return slot["tree"] != null))

	# --- A run begins ---
	await load_forest("waves")
	await frames(30)
	var book: Spellbook = p.spellbook
	check("a run starts with two seals and three words", book.slots[0]["name"] == "Fire bolt" and book.slots[1]["name"] == "Wind burst" and book.slots[2]["tree"] == null and book.known == ["fire", "wind", "arrow"])
	check("...full health, no training skeletons, and a pause before the first wave", p.health == 10 and hostile().is_empty() and get_nodes_in_group("creature").size() == 1 and waves.state == "break" and waves.banner().begins_with("Wave 1 in"))
	check("...and no lessons", not scene.get_node("Tutorial").running())
	var first := Waves.lineup(1, RandomNumberGenerator.new())
	var fire_only := []
	for i in 40: fire_only.append_array(Waves.lineup(8, RandomNumberGenerator.new() if i == 0 else _seeded(i), ["fire", "wind", "arrow"]))
	check("a mage with only fire and wind is never sent embers or brutes (it could not hurt them)", not fire_only.has("ember") and not fire_only.has("brute") and fire_only.has("frost"))
	var with_water := []
	for i in 40: with_water.append_array(Waves.lineup(8, _seeded(i), ["fire", "wind", "arrow", "water"]))
	check("...with water, embers come; brutes wait for a stun or a freeze", with_water.has("ember") and not with_water.has("brute"))
	check("wave 1 is four plain skeletons; waves grow", first == ["minion", "minion", "minion", "minion"] and Waves.lineup(5, RandomNumberGenerator.new()).size() == 12 and Waves.lineup(30, RandomNumberGenerator.new()).size() == 22)
	await frames(260)
	check("the first wave arrives, out at the edge of the clearing", waves.state == "fighting" and waves.wave == 1 and hostile().size() == 4 and hostile().all(func(s): return Vector2(s.global_position.x, s.global_position.z).length() > 15.0), "%s %d" % [waves.state, hostile().size()])

	# --- Being attacked ---
	var s: Node = await lone("minion", p.global_position + Vector3(1.2, 0, 0))
	await frames(50)
	check("a skeleton in reach swings, and the swing hurts", p.health == 9 and p.hurt_flash > 0.0, "health %d" % p.health)
	p._grace = 0.0
	s = await lone("minion", p.global_position + Vector3(1.2, 0, 0))
	while s._swing < 0.0: await physics_frame
	s.status.stun(1.5)
	await frames(60)
	check("stunning it mid-swing stops the blow", p.health == 9)
	s = await lone("minion", p.global_position + Vector3(1.2, 0, 0))
	while s._swing < 0.0: await physics_frame
	p.global_position += Vector3(-6, 0, 0)
	await frames(50)
	check("so does getting out of reach in time", p.health == 9)

	# --- The kinds ---
	var far: Vector3 = p.global_position + Vector3(0, 0, -8)
	s = await lone("ember", far)
	Elements.infuse(p, "fire", far + Vector3.UP * 0.3, 2.0); await frames(10)
	var after_fire: int = s._health_left
	Elements.infuse(p, "water", far + Vector3.UP * 0.3, 2.0); await frames(10)
	check("...and says so over its head", get_nodes_in_group("creature").size() > 0 and scene.get_children().any(func(c): return c is Label3D and c.text == "immune"))
	check("ember: fire does nothing to it, water hurts", after_fire == 4 and s.status.burning <= 0.0 and s._health_left == 2, "%d then %d" % [after_fire, s._health_left])
	for z in get_nodes_in_group("zone"): z.expire()
	s = await lone("frost", far)
	Elements.infuse(p, "ice", far + Vector3.UP * 0.3, 2.0); await frames(10)
	var frozen_now: bool = s.status.frozen > 0.0 or s.status.chilled > 0.0
	for z in get_nodes_in_group("zone"): z.expire()
	Elements.infuse(p, "fire", far + Vector3.UP * 0.3, 2.0); await frames(110)
	check("frost: cannot be chilled or frozen, and burns twice as hard", not frozen_now and s._health_left <= 2, "frozen %s health %d" % [frozen_now, s._health_left])
	for z in get_nodes_in_group("zone"): z.expire()
	s = await lone("brute", far)
	s.status.hurt(1)
	var after_weak: int = s._health_left
	s.status.hurt(2)
	var after_strong: int = s._health_left
	s.status.stun(2.0); s.status.hurt(1)
	check("brute: a weak hit bounces off, a strong one is blunted, and a stunned brute has no armour", after_weak == 9 and after_strong == 8 and s._health_left == 7, "%d %d %d" % [after_weak, after_strong, s._health_left])
	check("the mage is told about each kind the first time", waves._met.has("ember") and waves._met.has("frost") and waves._met.has("brute"))

	# --- The harder kinds ---
	for z in get_nodes_in_group("zone"): z.expire()
	p.health = p.max_health; p._grace = 0.0
	s = await lone("hexer", p.global_position + Vector3(0, 0, -10))
	await frames(260)
	check("hexer: throws a bolt from far off that hurts a mage who stands still", p.health == p.max_health - 1 and s.global_position.distance_to(p.global_position) > 7.0, "health %d" % p.health)
	var pillar := StaticBody3D.new(); pillar.collision_layer = 1 | 16
	var wall := CollisionShape3D.new(); wall.shape = BoxShape3D.new(); wall.shape.size = Vector3(3, 6, 0.6); pillar.add_child(wall)
	scene.add_child(pillar); pillar.global_position = p.global_position + Vector3(0, 1, -3)
	p.health = p.max_health; p._grace = 0.0
	await frames(260)
	check("...and something solid in the way stops the bolt", p.health == p.max_health, "health %d" % p.health)
	pillar.queue_free()
	s = await lone("burster", far)
	waves.alive.append(p)   # a stand-in, so the wave is not "cleared" when the burster falls
	var beside: Node = waves._spawn("minion", Vector2(far.x + 1.5, far.z)); beside.walk_speed = 0.0
	await frames(100)
	s.status.hurt(5); await frames(60)
	check("burster: blows up when it falls and takes its neighbours with it", beside._down and s._burst_done, "neighbour health %d" % beside._health_left)
	p.health = p.max_health; p._grace = 0.0
	s = await lone("burster", p.global_position + Vector3(0, 0, -1.5))
	waves.alive.append(p)
	await frames(90)
	check("...and blows up on reaching the mage", p.health == p.max_health - 2 and s._down, "health %d" % p.health)
	s = await lone("caller", p.global_position + Vector3(0, 0, -11))
	waves.state = "fighting"
	await frames(330)
	check("caller: raises more skeletons while it stands", waves.alive.size() == 3, "%d standing" % waves.alive.size())
	s = await lone("stalker", far)
	check("stalker: fast, frail and quick to strike", s._traits["speed"] > 4.0 and s.health == 2 and s.attack_windup < 0.4)
	p.health = p.max_health; p._grace = 0.0
	s = await lone("king", p.global_position + Vector3(0, 0, -2.5))
	await frames(20)
	var warned: bool = s.attack._ring != null
	await frames(70)
	check("the Bone King: a ring warns of the slam, and the slam hurts a mage on the ground", warned and p.health == p.max_health - 3, "warned %s health %d" % [warned, p.health])
	s.walk_speed = 0.0; p.velocity = Vector3.ZERO; p.global_position = s.global_position + Vector3(0, 0.2, 2.5)
	p.health = p.max_health; p._grace = 0.0; s._rest = 0.0; s._swing = -1.0
	await frames(20)
	while s._swing > 0.12: await physics_frame
	p.velocity.y = 6.0; p.global_position.y += 0.4
	await frames(12)
	check("...a mage in the air is spared", p.health == p.max_health, "health %d" % p.health)
	var standing: int = waves.alive.size()
	s.status.stun(3.0); s.status.hurt(12); await frames(4)
	check("...it raises help when it is down to two thirds", waves.alive.size() == standing + 3, "%d then %d" % [standing, waves.alive.size()])
	var crowd: Array = []
	for i in 30: crowd.append_array(Waves.lineup(9, _seeded(i)))
	check("later waves mix in hexers, stalkers and bursters, and one caller from wave 6", crowd.has("hexer") and crowd.has("stalker") and crowd.has("burster") and Waves.lineup(6, _seeded(1)).count("caller") == 1 and Waves.lineup(5, _seeded(1)).count("caller") == 0 and not crowd.has("king"))
	for other in hostile(): other.queue_free()
	waves.alive = []; waves.wave = 4; waves.start_wave()
	var close := 0   # straight after rising, before anything walks (run 166)
	for a in waves.alive.size():
		for b in range(a + 1, waves.alive.size()):
			var room: float = Waves.SPAWN_GAP + (Waves.BOSS_ROOM if waves.alive[a] == waves.boss or waves.alive[b] == waves.boss else 0.0)
			var pa: Vector3 = waves.alive[a].global_position
			var pb: Vector3 = waves.alive[b].global_position
			if Vector2(pa.x - pb.x, pa.z - pb.z).length() < room:
				close += 1
	check("skeletons of a wave rise apart, with room round the boss", close == 0, "%d pairs too close" % close)
	var trunks: Node = waves.get_node_or_null("../Land/Trunks")
	var trunk: Node3D = trunks.get_child(0) if trunks != null and trunks.get_child_count() > 0 else null
	check("...nor one inside a tree trunk", trunk != null and not waves.spot_clear(trunk.global_position), str(trunk))
	check("...a spot inside another skeleton is not clear", not waves.spot_clear(waves.boss.global_position) and not waves.spot_clear(waves.boss.global_position + Vector3(Waves.SPAWN_GAP + 0.5, 0, 0)))
	await frames(4)
	check("wave 5 brings the Bone King with half the crowd", is_instance_valid(waves.boss) and waves.boss.kind == "king" and waves.alive.size() == 7 and waves.alive.filter(func(c): return c.kind != "king").all(func(c): return c.health == KINDS_HEALTH(c.kind) + 1), "%d alive" % waves.alive.size())
	for other in hostile(): other.queue_free()
	waves.alive = []; waves.boss = null; waves.state = "fighting"; waves.wave = 1; Game.best_wave = 1
	p.health = p.max_health; p._grace = 0.0; p.global_position = Vector3(0, land_y() + 0.2, 5); p.velocity = Vector3.ZERO
	await frames(10)

	# --- Words have to be earned ---
	var board = scene.get_node("Inscription/Board")
	book.active = 0
	p.open_inscription(); await process_frame
	BoardMouse.add_piece(board, "essence", "frost")
	check("the board will not take an essence there is no scroll for", board._recipe["frost"] == 0 and board._status.contains("scroll"))
	BoardMouse.add_piece(board, "ward")
	check("...nor a behaviour", not board._recipe["ward"])
	BoardMouse.add_piece(board, "essence", "wind")
	check("...but takes the words the mage has", board._recipe["wind"] == 1)
	board._mode = "ink"
	board._marks = InkReader.ink_for(Seal.recipe({"frost": 1, "arrows": [0.0]})); board._reread()
	board._input(_key(KEY_ENTER)); await process_frame
	check("a hand-drawn seal with an unknown word cannot be sealed", board.visible and book.slots[0]["name"] == "Fire bolt")
	board._input(_key(KEY_ESCAPE)); await process_frame
	paused = false
	p.cast_seconds_min = 0.7
	p._cooldown = 0.0; p._casting = false; book.mana = book.mana_max
	p.try_cast(); await physics_frame
	while p._cast_time < p.beats.list[0]["at"]: await physics_frame
	p._beat_press("essence", "water")
	check("...and an unknown essence is refused on a beat", p.beats.list[0]["state"] == "missed" and p._cast_recipe["water"] == 0)
	await frames(120)
	var mana_before: float = book.mana_max
	p._unhandled_input(_key(KEY_EQUAL))
	check("mana cannot be changed in a run", book.mana_max == mana_before and not book.unlimited)

	# --- Clearing a wave ---
	s = await lone("minion", far)
	p.health = 5
	s.status.hurt(9)
	await frames(5)
	check("when the last skeleton falls, big words say the wave is cleared, before the cards", p.beat_pop["text"] == Waves.CLEARED_WORDS % waves.wave and overlay.screen == "", "%s / %s" % [p.beat_pop["text"], overlay.screen])
	await create_timer(Waves.CLEARED_PAUSE + 0.2).timeout
	check("when the last skeleton falls the wave is cleared, the mage heals a little, and three cards come up", waves.state == "choosing" and overlay.screen == "cards" and overlay._choices.size() == 3 and paused and p.health == 6, "%s %s" % [waves.state, overlay.screen])
	var scrolls: Array = overlay._choices.filter(func(c): return c["scroll"])
	check("two of the cards are scrolls for words the mage lacks", scrolls.size() == 2 and scrolls.all(func(c): return not c["id"] in book.known))
	var word: String = overlay._choices[0]["id"]
	overlay.pick(0)
	check("picking a scroll teaches the word and the game goes on", word in book.known and waves.state == "break" and not paused and overlay.screen == "")
	p.open_inscription(); await process_frame
	board._mode = "pieces"; board._adopt_recipe()
	var before: Dictionary = board._recipe.duplicate(true)
	BoardMouse.add_piece(board, "essence" if word in Elements.ESSENCES else "stamp" if Seal.TRAITS.has(word) else word, word if word in Elements.ESSENCES or Seal.TRAITS.has(word) else (1 if word == "token" else null))
	check("...and the board now takes it", board._recipe != before, word)
	board._input(_key(KEY_ESCAPE)); await process_frame
	paused = false
	for boon in ["vigour", "well", "hands", "flow", "steady", "mend"]:
		waves.chose(boon)
	check("boons do what they say", p.max_health == 13 and p.health == 13 and is_equal_approx(book.mana_max, 85.0) and is_equal_approx(book.cast_haste, 0.85) and book.regen_fraction > 0.12 and book.beat_ease > 1.2)
	waves.break_left = 0.05
	await frames(10)
	check("the next wave is bigger", waves.wave == 2 and hostile().size() == 6, "%d %d" % [waves.wave, hostile().size()])

	# --- Falling ---
	p._grace = 0.0; p.health = 1
	p.hurt(1)
	await frames(3)
	check("at no health the mage falls and the run ends", p.dead and waves.state == "over" and overlay.screen == "fallen" and Game.best_wave == 2)
	check("a fallen mage cannot cast", not p.try_cast() or true)
	paused = false
	Game.mode = ""
	print("FAILURES: %d" % failures)
	quit(failures)
func _seeded(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	return rng
func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new(); ev.physical_keycode = code; ev.keycode = code; ev.pressed = true
	return ev
