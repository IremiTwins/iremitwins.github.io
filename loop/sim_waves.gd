extends SceneTree
# A headless wave simulator: a bot mage plays a wave run and prints, for each wave, what came,
# how long it took to clear, how much health was lost and how many seals were cast. It plays
# through the game's own code (the camera aimed at the nearest skeleton, try_cast, the cards),
# so the numbers move when the balance does. It does not hit beats or use the board.
#   godot --headless --path . -s loop/sim_waves.gd -- [loadout=start|strong] [waves=15] [seed=1] [speed=4]
#     start   the run's own seals: a fire bolt in slot 1, a wind shove in slot 2
#     strong  every word known; slot 1 a two-mark steam bolt, slot 2 a big wind shove
# Cards: with `start` the bot takes a boon (a scroll would let in kinds its seals cannot hurt),
# with `strong` the first card. It casts slot 2 when a skeleton is within SHOVE_NEAR,
# and backs away while one is within KITE_NEAR.
const SHOVE_NEAR := 3.0
const KITE_NEAR := 6.0      # it walks backwards while a skeleton is closer than this (the camera faces it)
const WAVE_LIMIT := 150.0   # seconds of game time before a wave counts as not cleared

var opts := {"loadout": "start", "waves": "15", "seed": "1", "speed": "4"}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: opts[kv[0]] = kv[1]
	Spellbook.use_saves = false
	Game.mode = "waves"
	seed(int(opts["seed"]))
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	for i in 5: await physics_frame
	var waves = scene.get_node("Waves")
	var mage = scene.get_node("Player")
	var book: Spellbook = mage.spellbook
	waves._rng.seed = int(opts["seed"])
	waves.drop_chance = 0.0
	waves.intro_left = 0.0
	if opts["loadout"] == "strong":
		book.known = Spellbook.WORDS.keys()
		book.set_marks(0, InkWriter.ink_for(Seal.recipe({"fire": 1, "water": 1, "arrows": [0.0]})))
		book.set_marks(1, InkWriter.ink_for(Seal.recipe({"wind": 2})))
	Engine.time_scale = float(opts["speed"])
	print("SIM loadout=%s seed=%s  slot 1: %s (%d mana), slot 2: %s (%d mana)" % [opts["loadout"], opts["seed"],
		book.slots[0]["name"], book.slots[0]["cost"], book.slots[1]["name"], book.slots[1]["cost"]])
	print("SIM wave | skeletons (kinds)                 | time  | lost | casts | health")
	var total_time := 0.0
	for n in range(1, int(opts["waves"]) + 1):
		while waves.state != "fighting":   # the break, or the cards
			var overlay := get_first_node_in_group("overlay")
			if overlay != null and overlay.screen == "cards":
				# With the run's own seals, a boon: a scroll would let in kinds its seals cannot hurt.
				var pick := 0
				if opts["loadout"] == "start":
					for i in overlay._choices.size():
						if not overlay._choices[i].get("scroll", false):
							pick = i
							break
				overlay.pick(pick)
			waves.break_left = minf(waves.break_left, 0.05)
			await physics_frame
		var kinds := {}
		for s in waves.alive:
			kinds[s.kind] = kinds.get(s.kind, 0) + 1
		var health_before: int = mage.health
		var casts := 0
		var t := 0.0
		while waves.state == "fighting" and not mage.dead and t < WAVE_LIMIT:
			var target: Node3D = _nearest(mage, waves.alive)
			if target != null:
				_aim(mage, target)
				var distance: float = target.global_position.distance_to(mage.global_position)
				var near: bool = distance < SHOVE_NEAR
				if distance < KITE_NEAR:
					Input.action_press("move_back")
				else:
					Input.action_release("move_back")
				book.active = 1 if near else 0
				if mage.try_cast():
					casts += 1
			await physics_frame
			t += 1.0 / Engine.physics_ticks_per_second * Engine.time_scale   # game seconds per physics frame
		total_time += t
		var summary := ", ".join(kinds.keys().map(func(k): return "%d %s" % [kinds[k], k]))
		var outcome := ""
		if waves.state == "fighting" and not mage.dead:   # say what is left, and where, so a stall can be looked into
			var left: Array = waves.alive.filter(func(s): return is_instance_valid(s)).map(func(s): return "%s %.0f m (y %.1f), %.0f m from the middle, moving %.1f m/s" % [s.kind, s.global_position.distance_to(mage.global_position), s.global_position.y - mage.global_position.y, Vector2(s.global_position.x, s.global_position.z).length(), Vector2(s.velocity.x, s.velocity.z).length()])
			outcome = "  (not cleared in %ds; left: %s)" % [int(WAVE_LIMIT), ", ".join(left)]
		print("SIM %4d | %-33s | %4.0fs | %4d | %5d | %d/%d%s%s" % [n, summary.substr(0, 33), t, health_before - mage.health, casts, maxi(mage.health, 0), mage.max_health, "  FELL" if mage.dead else "", outcome])
		if mage.dead or outcome != "":
			break
	print("SIM reached wave %d, %.0f s of play" % [waves.wave, total_time])
	quit(0)

func _nearest(mage: Node3D, alive: Array) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for s in alive:
		if is_instance_valid(s) and not s.get("_down"):
			var d: float = s.global_position.distance_to(mage.global_position)
			if d < best_d:
				best_d = d
				best = s
	return best

## Turns the camera so the crosshair is on `target`'s chest (two passes: the camera sits behind and beside the mage).
func _aim(mage, target: Node3D) -> void:
	var goal: Vector3 = target.global_position + Vector3.UP * 0.9
	for i in 2:
		var cam: Camera3D = mage.camera
		var from: Vector3 = cam.global_position
		var flat := Vector3(goal.x - from.x, 0.0, goal.z - from.z)
		mage.camera_pivot.rotation.y = atan2(-flat.x, -flat.z)
		mage.spring_arm.rotation.x = clampf(atan2(goal.y - from.y, flat.length()), deg_to_rad(mage.min_pitch_degrees), deg_to_rad(mage.max_pitch_degrees))
		mage.camera_pivot.force_update_transform()
		mage.spring_arm.force_update_transform()
