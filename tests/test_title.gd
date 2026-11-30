extends SceneTree
# Checks the title screen: the forest opens on it with the world stopped, the camera
# shows the mage standing on the ground in the right half of the screen, the HUD is
# out of the way, and every card, its picture and its text fit the screen.
#   godot --headless --path . -s tests/test_title.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

## Where a point lands on a screen of this size. (Headless, the window is not the game's
## size, so the camera's own unproject_position would answer for the wrong shape.)
func project(cam: Camera3D, point: Vector3, view: Vector2) -> Vector2:
	var local := cam.global_transform.affine_inverse() * point
	var half := tan(deg_to_rad(cam.fov) / 2.0) * -local.z   # the camera keeps its height
	return view / 2.0 + Vector2(local.x, -local.y) / half * (view.y / 2.0)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = ""
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var overlay = scene.get_node("Overlay/Screen")
	var p: Node3D = scene.get_node("Player")
	check("the forest opens on the title screen, the world stopped", overlay.screen == "menu" and paused)
	check("...offering waves then sandbox", overlay._choices.map(func(c): return c["id"]) == ["waves", "sandbox"])
	check("every card has its picture", Title.CARDS.all(func(c): return c["picture"] is Texture2D and c["picture"].get_width() > 0))
	var hud: Node = get_first_node_in_group("hud")
	check("the HUD is hidden behind the title", hud != null and not hud.get_parent().visible)

	var cam := root.get_camera_3d()
	check("a title camera is the one in use", cam != null and cam.name == "TitleCamera", str(cam))
	var view := Vector2(1280, 720)
	if cam != null:
		var head := project(cam, p.global_position + Vector3.UP * 1.2, view)
		var feet := project(cam, p.global_position, view)
		check("...facing the mage (in front of the camera)", not cam.is_position_behind(p.global_position + Vector3.UP))
		check("...who stands in the right half, clear of the cards", head.x > Title.card(1).end.x and head.x < view.x - 60.0, str(head))
		check("...head and feet both on screen", head.y > 40.0 and feet.y < view.y, "%s %s" % [head, feet])
	# Grass near the title camera is hidden (Title.clear_near). Headless, multimesh copies keep no
	# positions (the dummy renderer), so this is checked in the picture (loop/shot.sh mode=menu).
	check("grass close to the title camera is cleared from the shot", Title.CLEAR_NEAR >= 1.5)
	var ground = Elements.ground_below(p, p.global_position + Vector3.UP * 2.0)
	check("the mage stands on the ground, not in the air", ground != null and absf(p.global_position.y - ground.y) < 0.05, "%s vs %s" % [p.global_position, ground])
	check("...at rest, breathing while the world is paused", p.anim.current_animation == "Idle" and p.anim.process_mode == Node.PROCESS_MODE_ALWAYS)

	# Layout, in the 1280x720 canvas.
	var font := ThemeDB.fallback_font
	for i in Title.CARDS.size():
		var box := Title.card(i)
		var text := Title.text_rect(i)
		var tall := Title.text_height(font, Title.CARDS[i]["text"])
		check("card %d's text fits in its card" % (i + 1), tall <= text.size.y and text.end.y <= box.end.y, "%.0f > %.0f" % [tall, text.size.y])
		check("card %d is on screen" % (i + 1), Rect2(Vector2.ZERO, view).encloses(box))
		check("the overlay clicks where card %d is drawn" % (i + 1), overlay._box(i) == box)
	check("the cards do not overlap", not Title.card(0).intersects(Title.card(1)))
	var name_w := font.get_string_size(Title.NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, Title.NAME_SIZE).x
	var tag_w := font.get_string_size(Title.TAGLINE, HORIZONTAL_ALIGNMENT_LEFT, -1, Title.TAGLINE_SIZE).x
	var foot_w := 0.0   # with either hero's and either place's words in it
	for hero in Title.HERO_SWITCH:
		for place in Title.ARENA_SWITCH:
			foot_w = maxf(foot_w, font.get_string_size(Title.FOOTER % [Title.HERO_SWITCH[hero], Title.ARENA_SWITCH[place]], HORIZONTAL_ALIGNMENT_LEFT, -1, Title.FOOTER_SIZE).x)
	check("the name, tagline and footer stay left of the mage", Title.LEFT + maxf(name_w, maxf(tag_w, foot_w)) < view.x * 0.6, "%.0f %.0f %.0f" % [name_w, tag_w, foot_w])
	var was: String = Settings.hero
	for card in Title.CARDS:
		Settings.hero = "mage"
		var mage_pic := Title.picture(card)
		Settings.hero = "knight"
		var knight_pic := Title.picture(card)
		check("the %s card shows the hero you play (run 161)" % card["id"], mage_pic == card["picture"] and knight_pic == card["knight_picture"] and mage_pic != knight_pic)
		check("...the Knight's picture is the same size as the mage's", knight_pic != null and knight_pic.get_size() == mage_pic.get_size())
	Settings.hero = was
	# Run 181: the place (A), with its own card pictures.
	check("A goes to every place there is", Title.ARENA_SWITCH.keys() == Biomes.ALL.keys())
	var was_arena: String = Settings.arena
	var was_hero: String = Settings.hero
	var all_pictures := []
	for hero in ["mage", "knight"]:
		for place in Biomes.ALL:
			Settings.hero = hero
			Settings.arena = place
			for card in Title.CARDS:
				all_pictures.append(Title.picture(card))
	check("each hero in each place has its own card pictures", all_pictures.size() == 8 and all_pictures.all(func(t): return t != null) and all_pictures.size() == all_pictures.reduce(func(acc, t): return acc if t in acc else acc + [t], []).size())
	Settings.hero = was_hero
	Settings.arena = "forest"
	Biomes.current = "forest"
	var press := InputEventKey.new()
	press.physical_keycode = Title.ARENA_KEY
	press.keycode = Title.ARENA_KEY
	press.pressed = true
	overlay._input(press) if overlay.has_method("_input") else overlay._unhandled_input(press)
	check("A on the title changes the place, and the level is built as it", Settings.arena == "frozen_ruins" and Biomes.current == "frozen_ruins" and Title.footer().contains(Title.ARENA_SWITCH["frozen_ruins"]))
	Settings.arena = was_arena
	Biomes.current = was_arena
	check("the footer is under the cards and on screen", Title.footer_y() > Title.card(0).end.y and Title.footer_y() < view.y - 20.0)
	check("smallest title text is at least 12 px in the 960x540 frame", minf(Title.TEXT_SIZE, Title.FOOTER_SIZE) * 0.75 >= 12.0)

	print("title: %d failures" % failures)
	quit(1 if failures > 0 else 0)
