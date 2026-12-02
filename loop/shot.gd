extends SceneTree
# Takes screenshots of the running game so a run can LOOK at what it changed.
# The sandbox keeps a save in the user dir (~/.local/share/First 3D Game/spellbook.save): a
# picture that changes a slot, the mana limit or passes a lesson changes it. Delete it to reset.
# Needs a display, so run it under xvfb (loop/shot.sh does that).
#
#   bash loop/shot.sh name=board mode=sandbox keys=1.0:Q at=2.0,3.0
#
#   name   file name stem; pictures land in loop/shots/<name>_<n>.png
#   mode   sandbox | waves | menu   (menu = the opening screen)
#   scene  scene to load (default res://forest.tscn)
#   (Each SHOT line ends with where the mage stands, mage=(x, z).)
#   keys   timed presses, comma separated: <seconds>:<key>. Key names are
#          Godot's (Q, F, F1, Tab, Space, Enter, 1...) plus LMB / RMB.
#          hold a key with <seconds>:<key>:<hold seconds>, e.g. 0.5:W:2.0
#          Frames are slow here (0.4 s or more), so times are rounded up to a frame. A picture
#          is never taken in the frame that sent a key, and nothing timed after a picture is sent
#          before it (run 193: an early key used to look lost when it shared the picture's frame).
#          Presses before about 1.7 s land with the scene's first frame; 2.0 or later is clearer.
#   at     seconds at which to take a picture (default 2.0)
#          The run ends at the last picture: a key timed after it never presses (run 85: a Tab
#          meant to switch the board back to pieces never came, and the save kept ink mode).
#   size   WxH (default 1280x720). loop/shot.sh makes the window this size; the game's
#          canvas is 1280x720 scaled to fit, as in the frame on the site (960x540)
#   fx     timed bursts, comma separated: <seconds>:<element>[:<radius>], set off on
#          the ground 8 m in front of the camera, e.g. fx=1.0:fire,1.0:frost:2.5
#   ahead  how far in front of the camera fx bursts go, in metres (default 8)
#   side   how far to the right of the crosshair they go, in metres (default 0; the mage
#          stands in front of the crosshair, so 3 or so keeps the burst in view)
#   screen opens an overlay screen at a time: <seconds>:cards (the wave's three cards)
#          or <seconds>:fallen (end of run) or <seconds>:paused, e.g. mode=waves screen=2.0:cards at=2.5
#   hit    timed hits on creatures, comma separated: <seconds>:<damage>[:<n>], hurting the
#          n-th nearest creature to the mage (0 = nearest, the default), e.g. hit=2.5:2,3.0:9
#   say    a spoken line from the mage at a time: <seconds>:<text> (no commas), e.g.
#          say=2.0:Skeletons are coming screen=2.2:cards
#   cast   the mage casts an example seal (Seal.EXAMPLES, by name) at a time, straight
#          through the spell caster, no board or mana: <seconds>:<name>, e.g. cast=3.0:Fuse
#          (no casting ring, as the beats are skipped; for the ring, keys=4.0:LMB slow=0.3)
#   castat as cast, but what the seal does where its bolt lands happens on the n-th nearest
#          creature (0 = nearest): <seconds>:<name>[:<n>], e.g. hit=3.0:5 castat=3.2:Domino:0
#   slow   game speed while the picture is taken, e.g. slow=0.2 so a cast or a bolt in flight
#          lasts five times as long (the times in keys, at, cast... stay in real seconds)
#   frag   drops a seal fragment (of an essence the mage knows) in a wave run, `ahead` metres
#          in front of the camera and `side` to the right, at these seconds, e.g. mode=waves frag=2.5
#   mouse  moves the mouse to a point at a time: <seconds>:<x>:<y>, comma separated, in the
#          game's 1280x720 canvas whatever the window size, e.g. mode=menu mouse=2.5:210:360 (a
#          title card's hover). The mouse stays there for the pictures after it, and LMB/RMB
#          in keys= press there (without mouse=, they press in the middle of the window).
#   zone   timed ground patches (world/zone.gd), comma separated: <seconds>:<kind>[:<radius>],
#          laid on the ground where fx bursts go (ahead, side), e.g. zone=2.5:puddle,2.5:ice:2.0
#          (two at once go side by side, 2.5 radius apart)
#   biome  the place the level is built as (world/biomes.gd), e.g. biome=frozen_ruins
#   hud    0 hides the HUD (health, slots, spoken lines) for a clean picture, e.g. the
#          menu's card pictures in ui/menu/
var opts := {"biome": "", "hit": "", "name": "shot", "mode": "sandbox", "scene": "res://forest.tscn", "keys": "", "at": "2.0", "size": "1280x720", "fx": "", "ahead": "8", "side": "0", "screen": "", "hud": "1", "say": "", "cast": "", "castat": "", "slow": "1", "frag": "", "mouse": "", "zone": ""}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: opts[kv[0]] = kv[1]
	# The window size itself comes from --resolution (loop/shot.sh reads size= for it).
	_run()

func _run() -> void:
	# Software rendering draws a frame in about 0.4 s, and Godot runs at most 8 physics steps a
	# frame by default, so the game ran at about a third of real time: a key held 2.5 s walked the
	# mage about a metre (run 119). Let physics keep up with the clock, so times here are real.
	Engine.max_physics_steps_per_frame = 60
	Engine.time_scale = clampf(float(opts["slow"]), 0.02, 1.0)
	if opts["mode"] != "menu":
		Game.mode = opts["mode"]
	# Run 260: a picture never changes the saved hero or place (biome=, or C and A pressed on the
	# menu, used to stay in the settings file and turn up in every picture after).
	Settings.load_once()
	var kept_hero := Settings.hero
	var kept_arena := Settings.arena
	if opts["biome"] != "":   # the place to build the level as (world/biomes.gd), e.g. biome=frozen_ruins
		Settings.arena = opts["biome"]
		Biomes.current = opts["biome"]
	var scene: Node = load(opts["scene"]).instantiate()
	root.add_child(scene)
	current_scene = scene   # run 265: so C or A on the menu, which build the level again, work in a picture too
	var events: Array = []   # {t, kind: "down"|"up", key}
	for part in String(opts["keys"]).split(",", false):
		var b := part.split(":")
		var t := float(b[0])
		var hold := float(b[2]) if b.size() > 2 else 0.08
		events.append({"t": t, "down": true, "key": b[1]})
		events.append({"t": t + hold, "down": false, "key": b[1]})
	var bursts: Array = []   # {t, element, radius}
	for part in String(opts["fx"]).split(",", false):
		var b := part.split(":")
		bursts.append({"t": float(b[0]), "element": b[1], "radius": float(b[2]) if b.size() > 2 else 3.0})
	var screens: Array = []   # {t, which}
	var zones: Array = []   # {t, kind, radius}
	for part in String(opts["zone"]).split(",", false):
		var b := part.split(":")
		zones.append({"t": float(b[0]), "kind": b[1], "radius": float(b[2]) if b.size() > 2 else 2.5})
	for part in String(opts["screen"]).split(",", false):
		var b := part.split(":")
		screens.append({"t": float(b[0]), "which": b[1]})
	var hits: Array = []   # {t, damage, n}
	for part in String(opts["hit"]).split(",", false):
		var b := part.split(":")
		hits.append({"t": float(b[0]), "damage": int(b[1]), "n": int(b[2]) if b.size() > 2 else 0})
	var casts: Array = []   # {t, name}
	for part in String(opts["cast"]).split(",", false):
		var b := part.split(":", true, 1)
		casts.append({"t": float(b[0]), "name": b[1]})
	for part in String(opts["castat"]).split(",", false):
		var b := part.split(":")
		casts.append({"t": float(b[0]), "name": b[1], "at": int(b[2]) if b.size() > 2 else 0})
	for part in String(opts["mouse"]).split(",", false):
		var b := part.split(":")
		events.append({"t": float(b[0]), "down": true, "key": "MOVE", "at": Vector2(float(b[1]), float(b[2]))})
	events.sort_custom(func(a, b): return a["t"] < b["t"])   # by time, so a mouse move goes before a press due after it in the same frame (run 197)
	var frags: Array = []   # seconds
	for part in String(opts["frag"]).split(",", false):
		frags.append(float(part))
	var says: Array = []   # {t, text}
	for part in String(opts["say"]).split(",", false):
		var b := part.split(":", true, 1)
		says.append({"t": float(b[0]), "text": b[1]})
	var shots: Array = []
	for s in String(opts["at"]).split(",", false): shots.append(float(s))
	shots.sort()
	var t := 0.0
	var n := 0
	var frame := 0
	var pressed_in := {}   # key -> the frame it went down in: it is not let go in that same frame
	var last := Time.get_ticks_msec()
	while not shots.is_empty():
		await process_frame
		frame += 1
		var now := Time.get_ticks_msec()
		t += (now - last) / 1000.0
		last = now
		# Software frames are slow (0.4 s or more), so a key and a picture can fall due in the same
		# frame. Something sent this frame is handled by the game in the next, so no picture is taken
		# in a frame that sent anything (run 193: a K at 2.0 s with a picture at 2.6 s, in one frame,
		# showed no key sheet); while a picture waits, nothing timed after it is sent; and a key is
		# never let go in the frame it went down in.
		var sent := false
		var upto: float = minf(t, shots[0])   # a picture that is due first: what comes after it waits for it
		for e in events.duplicate():
			if upto >= e["t"] and (e["down"] or pressed_in.get(e["key"], -1) < frame):
				if e["key"] == "MOVE":
					_move_mouse(e["at"])
				else:
					_send(e["key"], e["down"])
					if e["down"]:
						pressed_in[e["key"]] = frame
				events.erase(e)
				sent = true
		for b in bursts.duplicate():
			if upto >= b["t"]:
				_burst(scene, b["element"], b["radius"])
				bursts.erase(b)
				sent = true
		var laid := 0
		for z in zones.duplicate():
			if upto >= z["t"]:
				_zone(scene, z["kind"], z["radius"], laid)
				laid += 1
				zones.erase(z)
				sent = true
		for h in hits.duplicate():
			if upto >= h["t"]:
				_hit(h["damage"], h["n"])
				hits.erase(h)
				sent = true
		for c in casts.duplicate():
			if upto >= c["t"]:
				var found: Array = Seal.EXAMPLES.filter(func(ex): return ex["name"] == c["name"])
				var caster: Node = root.get_tree().get_first_node_in_group("player")
				if found.is_empty() or caster == null:
					print("ERROR shot: no example seal called ", c["name"])
				else:
					var tree = Seal.to_tree(Seal.recipe(found[0]["seal"].duplicate(true)))
					if c.has("at") and tree["r"] == "bolt":
						var target = _nth_creature(c["at"])
						if target != null:
							caster.spell_caster._run(tree["k"][1], {"aim": Vector3.FORWARD, "land": target.global_position + Vector3.UP * 0.3}, 0.0)
					else:
						caster.spell_caster.cast(tree)
				casts.erase(c)
				sent = true
		for f in frags.duplicate():
			if upto >= f:
				_fragment()
				frags.erase(f)
				sent = true
		for sy in says.duplicate():
			if upto >= sy["t"]:
				var mage: Node = root.get_tree().get_first_node_in_group("player")
				if mage != null:
					mage.say(sy["text"], 5.0)
				says.erase(sy)
				sent = true
		for sc in screens.duplicate():
			if upto >= sc["t"]:
				_screen(sc["which"])
				screens.erase(sc)
				sent = true
		if t >= shots[0] and not sent:
			shots.pop_front()
			if opts["hud"] == "0":
				var hud: Node = root.get_tree().get_first_node_in_group("hud")
				if hud != null:
					hud.get_parent().visible = false
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			DirAccess.make_dir_recursive_absolute("res://loop/shots")
			var path := "res://loop/shots/%s_%d.png" % [opts["name"], n]
			img.save_png(path)
			print("SHOT ", path, " at ", "%.1f" % t, "s",
				"  draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				" primitives=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				" objects=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
				_mage_at())
			n += 1
	Settings.hero = kept_hero
	Settings.arena = kept_arena
	Settings.save()
	quit(0)

## Where the mage stands, for the SHOT line (so a run can see whether held keys moved it).
func _mage_at() -> String:
	var mage: Node3D = root.get_tree().get_first_node_in_group("player")
	return "" if mage == null else "  mage=(%.1f, %.1f)" % [mage.global_position.x, mage.global_position.z]

## Sets off a burst on the ground in front of the camera (picture only, via Elements).
func _burst(scene: Node, element: String, radius: float) -> void:
	var cam := root.get_camera_3d()
	var forward := -cam.global_basis.z
	forward.y = 0.0
	var point := cam.global_position + forward.normalized() * float(opts["ahead"]) + cam.global_basis.x * float(opts["side"])
	var player: Node3D = root.get_tree().get_first_node_in_group("player")
	var ground = Elements.ground_below(player, point + Vector3.UP * 4.0)
	var center: Vector3 = (ground if ground != null else point) + Vector3.UP * 0.2
	var world: Node = player.get_parent() if player != null else scene
	Elements._show_burst(world, element, center, radius)

## Lays a ground patch where fx bursts go; the n-th laid in one frame goes n * 2.5 radii to the right.
func _zone(scene: Node, kind: String, radius: float, n: int) -> void:
	var cam := root.get_camera_3d()
	var forward := -cam.global_basis.z
	forward.y = 0.0
	var point := cam.global_position + forward.normalized() * float(opts["ahead"]) + cam.global_basis.x * (float(opts["side"]) + n * radius * 2.5)
	var player: Node3D = root.get_tree().get_first_node_in_group("player")
	var world: Node = player.get_parent() if player != null else scene
	Patches.lay(world, kind, Elements.ground_below(player, point + Vector3.UP * 4.0), radius)

## The n-th nearest creature to the mage (0 = nearest), or null.
func _nth_creature(n: int) -> Node3D:
	var player: Node3D = root.get_tree().get_first_node_in_group("player")
	var all: Array = root.get_tree().get_nodes_in_group("creature").filter(func(c): return c != player)
	all.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	return all[n] if n < all.size() else null

## Hurts the n-th nearest creature to the mage, the way a spell would (through its Status).
func _hit(damage: int, n: int) -> void:
	var player: Node3D = root.get_tree().get_first_node_in_group("player")
	var all: Array = root.get_tree().get_nodes_in_group("creature").filter(func(c): return c != player and c.get("status") != null)
	all.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	if n < all.size():
		all[n].status.hurt(damage)
	else:
		print("ERROR shot: no creature number ", n)

## Opens one of the overlay screens the way a wave run would.
func _screen(which: String) -> void:
	var overlay: Node = root.get_tree().get_first_node_in_group("overlay")
	var waves: Node = root.get_tree().get_first_node_in_group("waves")
	if overlay == null:
		print("ERROR shot: no overlay in this scene")
		return
	if which == "cards" and waves != null:
		overlay.offer_cards(waves.cards())
	elif which == "paused":
		overlay.pause()
	elif which == "fallen":
		var w: Node = root.get_tree().get_first_node_in_group("waves")
		if w != null:   # a run's worth of numbers to show
			w.tally = {"felled": 23, "cast": 41, "blends": ["steam", "magma", "boulder"], "best_hit": 9, "best_seal": "Wildfire"}
		overlay.show_fallen(3, 4, w.tally_lines() if w != null else [], "ember")
	else:
		print("ERROR shot: unknown screen ", which)

var _mouse_at := Vector2(-1, -1)   ## where mouse= last put the pointer, in window pixels (LMB/RMB press there)

## Moves the mouse to `at`, a point in the game's 1280x720 canvas.
func _move_mouse(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at * Vector2(root.size) / Vector2(1280.0, 720.0)
	_mouse_at = m.position
	Input.warp_mouse(m.position)
	Input.parse_input_event(m)


func _send(key: String, down: bool) -> void:
	if key == "LMB" or key == "RMB":
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT if key == "LMB" else MOUSE_BUTTON_RIGHT
		m.pressed = down
		m.position = _mouse_at if _mouse_at.x >= 0.0 else Vector2(root.size) / 2.0
		Input.parse_input_event(m)
		return
	var k := InputEventKey.new()
	k.keycode = OS.find_keycode_from_string(key)
	k.physical_keycode = k.keycode
	k.pressed = down
	Input.parse_input_event(k)

## A seal fragment on the ground in front of the camera (wave runs).
func _fragment() -> void:
	var waves = root.get_tree().get_first_node_in_group("waves")
	if waves == null:
		return
	var cam := root.get_camera_3d()
	var forward := -cam.global_basis.z
	forward.y = 0.0
	waves.drop_fragment(cam.global_position + forward.normalized() * float(opts["ahead"]) + cam.global_basis.x * float(opts["side"]))
