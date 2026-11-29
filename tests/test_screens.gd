extends SceneTree
# Checks that every HUD and overlay screen builds, stays on the canvas and that no two of its
# parts overlap, at the full size and in the site's 960x540 frame: the HUD in the sandbox
# (lesson, spoken line, a cast under way) and in a wave run (intro, health, fragment note,
# the Bone King), the cards between waves (every scroll and boon), the end of a run with the
# longest tally, the pause screen, the title screen (with a best wave), the settings panel
# (from the title and from a pause) and the grimoire (blends found, a tile hovered). A part inside another (a card's title in its card) is
# fine; two that cross are not. Parts are what ui/hud.gd and ui/overlay.gd (with ui/title.gd and
# ui/settings.gd) record as they draw.
#   godot --headless --path . -s tests/test_screens.gd
var failures := 0
const CANVAS := Rect2(0, 0, 1280, 720)
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

## Pairs of parts that cross (neither holds the other), and parts not wholly on the canvas.
static func problems(parts: Array) -> Array:
	var found: Array = []
	for i in parts.size():
		var a: Rect2 = parts[i][1]
		if not CANVAS.encloses(a):
			found.append("%s off the canvas %s" % [parts[i][0], a])
		for j in range(i + 1, parts.size()):
			var b: Rect2 = parts[j][1]
			if a.intersects(b) and not a.encloses(b) and not b.encloses(a):
				found.append("'%s' crosses '%s'" % [parts[i][0], parts[j][0]])
	return found

func names(parts: Array) -> Array:
	return parts.map(func(p): return p[0])

func start_cast(p: Node) -> void:
	p.spellbook.mana = p.spellbook.mana_max
	p._cooldown = 0.0; p._casting = false
	p.try_cast()
	await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	# Headless, the window starts at 100x100 (a square canvas, 1280x1280) and ignores the first
	# size it is given; give it one first so the sizes below take.
	root.size = Vector2i(1280, 720)
	await frames(2)
	for window in [Vector2i(960, 540), Vector2i(1280, 720)]:
		root.size = window
		await frames(2)   # the window takes the new size on the next frame
		var at := " (%dx%d)" % [window.x, window.y]
		# The title screen, with a best wave and blends found shown on the Waves card, and the
		# settings panel opened from it.
		Game.mode = ""
		Records.best_wave = 15
		Records.blends = Elements.BLENDS.values().slice(0, 14)
		var menu: Node = load("res://forest.tscn").instantiate()
		root.add_child(menu)
		await frames(30)
		var front = menu.get_node("Overlay/Screen")
		front.queue_redraw()
		await frames(2)
		check("title screen is up" + at, front.screen == "menu", front.screen)
		for part in ["name", "tagline", "Waves card", "Sandbox card", "Waves text", "best wave", "blends found", "footer", "settings button", "grimoire button"]:
			check("title screen draws its " + part + at, part in names(front.parts), str(names(front.parts)))
		check("title screen: nothing overlaps, all on screen, the cards' text fits" + at, problems(front.parts).is_empty() and front.clipped.is_empty(), str(problems(front.parts) + front.clipped))
		front.open_settings()
		await frames(2)
		check("settings from the title draws the panel, every row and the hint" + at, "settings panel" in names(front.parts) and "back row" in names(front.parts) and "settings hint" in names(front.parts)
			and Settings.ROWS.all(func(id): return (id + " row") in names(front.parts)), str(names(front.parts)))
		check("settings from the title: nothing overlaps, all on screen" + at, problems(front.parts).is_empty(), str(problems(front.parts)))
		front.close_settings()
		front.show_grimoire(true)
		front._mouse = Grimoire.tile_rect(4).get_center()   # a tile hovered: its line shows under the grid
		front.queue_redraw()
		await frames(2)
		check("grimoire draws every tile, the hovered tile's line and Back" + at, Grimoire.blends().all(func(b): return (b + " tile") in names(front.parts)) and "grimoire note" in names(front.parts) and "back row" in names(front.parts), str(names(front.parts)))
		check("grimoire: nothing overlaps, all on screen, names fit their tiles" + at, problems(front.parts).is_empty() and front.clipped.is_empty(), str(problems(front.parts) + front.clipped))
		front.grimoire_page = 1   # the reactions page, all seen, the longest names showing
		Records.reactions = Elements.reactions().map(func(r): return Records.key(r["from"], r["to"]))
		front._mouse = Grimoire.tile_rect(2, 1).get_center()
		front.queue_redraw()
		await frames(2)
		check("grimoire reactions page: nothing overlaps, all on screen, names fit their tiles" + at, problems(front.parts).is_empty() and front.clipped.is_empty() and "grimoire note" in names(front.parts), str(problems(front.parts) + front.clipped))
		Records.reactions = []
		front.grimoire_page = 0
		front.show_grimoire(false)
		front._mouse = Vector2(-1, -1)
		Records.best_wave = 0
		Records.blends = []
		menu.queue_free()
		paused = false   # the title screen pauses the world behind it
		await frames(5)

		# The HUD in the sandbox: a lesson, the longest spoken line, a cast under way.
		Game.mode = "sandbox"
		var scene: Node = load("res://forest.tscn").instantiate()
		root.add_child(scene)
		await frames(30)
		var hud = scene.get_node("HUD/Status")
		var p = scene.get_node("Player")
		check("the screens lay out in the 1280x720 canvas" + at, hud.size == CANVAS.size, str(hud.size))
		var book: Spellbook = p.spellbook
		book.set_note("lesson", 0)
		book.set_note("lessons_hidden", false)
		p.say("Surge is full. Right click casts the chosen seal for nothing, whatever it costs.", 6.0)
		await start_cast(p)
		await frames(2)
		var drawn: Array = hud.parts.duplicate()
		for part in ["lesson", "spoken line", "casting ring", "ring keys", "cast name", "seal slots", "mana bar", "surge bar", "keys hint"]:
			check("sandbox HUD draws its " + part + at, part in names(drawn), str(names(drawn)))
		check("sandbox HUD: nothing overlaps, all on screen" + at, problems(drawn).is_empty(), str(problems(drawn)))
		scene.queue_free()
		await frames(5)

		# The HUD in a wave run: the first run's intro, then a fragment near and the Bone King.
		Game.mode = "waves"
		Settings.seen = []
		var run: Node = load("res://forest.tscn").instantiate()
		root.add_child(run)
		await frames(30)
		hud = run.get_node("HUD/Status")
		p = run.get_node("Player")
		var waves = run.get_node("Waves")
		p.say("Skeletons are coming.", 6.0)
		await start_cast(p)
		await frames(2)
		drawn = hud.parts.duplicate()
		check("wave HUD shows the intro" + at, waves.intro_left > 0.0 and Waves.INTRO[0] in names(drawn), str(names(drawn)))
		for part in ["health bar", "spoken line", "ring keys", "seal slots"]:
			check("wave HUD draws its " + part + at, part in names(drawn), str(names(drawn)))
		check("wave HUD at the start: nothing overlaps, all on screen" + at, problems(drawn).is_empty(), str(problems(drawn)))
		waves.intro_left = 0.0
		var piece: Fragment = waves.drop_fragment(p.global_position + Vector3(4.0, 0, 0))
		waves.boss = waves._spawn("king")
		await frames(3)
		p.say("A fragment of fire. Walk into it.", 6.0)
		await start_cast(p)
		await frames(2)
		drawn = hud.parts.duplicate()
		for part in ["fragment note", "boss bar"]:
			check("wave HUD draws the " + part + at, part in names(drawn), str(names(drawn)))
		check("wave HUD with a fragment and the Bone King: nothing overlaps" + at, problems(drawn).is_empty(), str(problems(drawn)))
		if is_instance_valid(piece): piece.queue_free()

		# The cards between waves: every scroll and every boon, three at a time.
		var overlay = run.get_node("Overlay/Screen")
		var every: Array = []
		for word in Spellbook.WORDS:
			every.append({"id": word, "title": Spellbook.WORDS[word]["title"], "text": Spellbook.WORDS[word]["text"], "scroll": true})
		for boon in Waves.BOONS:
			every.append({"id": boon, "title": Waves.BOONS[boon]["title"], "text": Waves.BOONS[boon]["text"], "scroll": false})
		var card_problems: Array = []
		var shown := 0
		for i in range(0, every.size(), 3):
			overlay.offer_cards(every.slice(i, i + 3))
			overlay.queue_redraw()
			await frames(2)
			shown += overlay.parts.filter(func(part): return String(part[0]).ends_with("title")).size()
			card_problems += problems(overlay.parts) + overlay.clipped
		check("every card was drawn" + at, shown == every.size(), "%d of %d" % [shown, every.size()])
		check("cards: titles fit, clear of the pictures, nothing overlaps" + at, card_problems.is_empty(), str(card_problems))
		# The end of a run, with the longest tally (every blend cast).
		waves.tally["felled"] = 999
		waves.tally["cast"] = 999
		waves.tally["blends"] = Elements.INFO.keys().filter(func(e): return not Elements.parts_of(e).is_empty())
		overlay.show_fallen(12, 15, waves.tally_lines())
		overlay.queue_redraw()
		await frames(2)
		check("end of run: headline, tally, two cards and the keys line" + at, overlay.parts.size() >= 6, str(names(overlay.parts)))
		check("end of run with every blend: nothing overlaps, all on screen" + at, problems(overlay.parts).is_empty() and overlay.clipped.is_empty(), str(problems(overlay.parts) + overlay.clipped))
		overlay.pause()
		overlay.queue_redraw()
		await frames(2)
		check("pause screen: nothing overlaps, all on screen" + at, problems(overlay.parts).is_empty() and overlay.clipped.is_empty(), str(problems(overlay.parts) + overlay.clipped))
		overlay.open_settings()
		await frames(2)
		check("settings from a pause: nothing overlaps, all on screen" + at, "settings panel" in names(overlay.parts) and problems(overlay.parts).is_empty(), str(problems(overlay.parts)))
		overlay.close_settings()
		await frames(2)
		overlay.pick(0)
		paused = false
		run.queue_free()
		await frames(5)
	root.size = Vector2i(1280, 720)
	print("FAILURES: ", failures)
	quit(failures)
