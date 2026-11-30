extends SceneTree
# Throws hundreds of random seals and random scribbles at the game and checks
# nothing breaks. Run from the project folder:
#   godot --headless --path . -s tests/test_fuzz.gd
# It passes if it prints "FUZZ DONE" and the output has no "SCRIPT ERROR" lines.
# (Run it with a window instead of --headless and the board is really drawn for every seal too.)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func random_recipe(rng: RandomNumberGenerator) -> Dictionary:
	var parts := {}
	var kinds: Array = Elements.ESSENCES.duplicate()
	for i in rng.randi_range(0, 2):
		parts[kinds.pop_at(rng.randi() % kinds.size())] = rng.randi_range(1, 3)
	for i in rng.randi_range(0, 3) if rng.randf() < 0.6 else 0:
		parts["arrows"] = parts.get("arrows", []) + [float(rng.randi_range(-180, 180))]
	if rng.randf() < 0.3:
		parts["rows"] = [float(rng.randi_range(-90, 90))]
	parts["ward"] = rng.randf() < 0.2
	parts["eye"] = rng.randf() < 0.25
	parts["dots"] = rng.randi_range(0, 2) if rng.randf() < 0.3 else 0
	if rng.randf() < 0.35:
		parts["tokens"] = [rng.randi() % 5]
		if rng.randf() < 0.3:
			parts["tokens"].append(rng.randi() % 5)
	for stamp in Seal.TRAITS:
		if rng.randf() < 0.25:
			parts[stamp] = true
	return Seal.recipe(parts)

func _initialize() -> void:
	Spellbook.use_saves = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261110

	# 1. Random scribbles must always read as something, never crash.
	var kinds := {}
	for i in 3000:
		var stroke: Array = []
		var at := Vector2(rng.randf() * 400.0, rng.randf() * 400.0)
		for j in rng.randi_range(1, 60):
			at += Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * rng.randf() * 80.0
			stroke.append(at)
		var mark := InkReader.classify(stroke)
		kinds[mark["k"]] = kinds.get(mark["k"], 0) + 1
	print("scribbles read as: ", kinds)
	for i in 400:
		var marks: Array = []
		for j in rng.randi_range(0, 14):
			match rng.randi() % 6:
				0: marks.append(InkReader.with_id({"k": "loop", "c": Vector2(rng.randf() * 400, rng.randf() * 400), "r": rng.randf() * 200}))
				1: marks.append(InkReader.with_id({"k": "line", "a": Vector2(rng.randf() * 400, rng.randf() * 400), "b": Vector2(rng.randf() * 400, rng.randf() * 400)}))
				2: marks.append(InkReader.with_id({"k": "dot", "c": Vector2(rng.randf() * 400, rng.randf() * 400)}))
				3: marks.append(InkReader.with_id({"k": "glyph", "rune": Elements.ESSENCES[rng.randi() % 6], "c": Vector2(rng.randf() * 400, rng.randf() * 400), "s": 10 + rng.randf() * 60}))
				4: marks.append(InkReader.token(rng.randi() % 5, Vector2(rng.randf() * 400, rng.randf() * 400)))
				5: marks.append(InkReader.with_id({"k": "smudge", "pts": [Vector2(1, 1), Vector2(30, 80)]}))
		var reading := InkReader.read(marks)
		SealWords.describe(reading["recipe"])
		SealWords.short_name(reading["recipe"])
		Seal.cost(reading["recipe"], [reading["recipe"], null, reading["recipe"], null, null], 0)

	# 2. Random seals, chained at random, cast in the real level.
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await frames(60)
	var p = scene.get_node("Player")
	var book: Spellbook = p.spellbook
	var board = scene.get_node("Inscription/Board")
	book.toggle_unlimited()
	book.notes["lessons_hidden"] = true
	p.cast_seconds_min = 0.25; p.cast_seconds_max = 0.25
	var casts := 0
	for round in 60:
		for slot in 5:
			book.set_marks(slot, InkWriter.ink_for(random_recipe(rng)))
		# Open and draw the board on every slot too: it has to cope with any seal.
		for slot in 5:
			book.active = slot
			p.open_inscription()
			await process_frame
			# Poke at the board with random pieces, in both modes.
			if rng.randf() < 0.5:
				board._input(_key(KEY_TAB))
			for poke in 8:
				var kind: String = ["essence", "arrow", "row", "ward", "eye", "dot", "token", "stamp"][rng.randi() % 8]
				var value = Elements.ESSENCES[rng.randi() % 6] if kind == "essence" else rng.randi() % 5 if kind == "token" else Seal.TRAITS.keys()[rng.randi() % Seal.TRAITS.size()] if kind == "stamp" else null
				if board._mode == "pieces":
					if rng.randf() < 0.7:
						BoardMouse.add_piece(board, kind, value, Vector2(rng.randf() * 400, rng.randf() * 400) if rng.randf() < 0.5 else null)
					else:
						BoardMouse.remove_mark_at(board, Vector2(rng.randf() * 400, rng.randf() * 400))
						BoardMouse.remove_piece(board, kind, value)
			if rng.randf() < 0.3:
				board._input(_key(KEY_Z))
			board._input(_key(KEY_ESCAPE))
			await process_frame
		for slot in 5:
			book.active = slot
			p._cooldown = 0.0
			p._casting = false
			p.global_position = Vector3(rng.randf_range(-6, 6), 0.1, rng.randf_range(-6, 6))
			if p.try_cast():
				casts += 1
			await frames(18)
		await frames(40)
		if round % 10 == 9:   # let the level empty out now and then
			await frames(400)
	# Wards wait up to a minute for someone to step in. Take them away, then give everything time to finish.
	for node in scene.get_children():
		if node.get_script() != null and node.get_script().resource_path.ends_with("ward.gd"):
			node.queue_free()
	await frames(1500)
	var left := scene.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.get_file() in ["bolt.gd", "explosion.gd", "boulder.gd", "arc.gd", "seal_flash.gd"])
	var zones_left := get_nodes_in_group("zone").size()
	print("casts: %d   zones left: %d   stray effects left: %d" % [casts, zones_left, left.size()])
	var clean := left.is_empty() and zones_left == 0
	print("FUZZ DONE" if clean else "FUZZ FAILED: never cleaned up: %s" % str(left.map(func(node): return node.get_script().resource_path.get_file())))
	quit(0 if clean else 1)

func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new(); ev.physical_keycode = code; ev.keycode = code; ev.pressed = true
	return ev
