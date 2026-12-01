extends SceneTree
# Checks the settings panel: the title screen's button opens it (click or S), its rows
# fit and do not overlap, the keys and the mouse change volume and mouse look speed
# within their ranges, the volume reaches the sound, look speed reaches the camera,
# sound on/off works from the panel and from M in play and is the same switch, Esc and
# Back return to the menu, and the values survive a restart (and a bad file), and an old
# spellbook save's sound-off note is carried over once.
#   godot --headless --path . -s tests/test_settings.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func key(overlay: Node, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	overlay._input(e)

func click(overlay: Node, at: Vector2, down := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	overlay._input(e)

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = ""
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var overlay = scene.get_node("Overlay/Screen")
	var view := Rect2(0, 0, 1280, 720)
	check("the forest opens on the title screen", overlay.screen == "menu")

	# The way in.
	var button := SettingsPanel.button_rect()
	check("the Settings button is on screen, under the footer", view.encloses(button) and button.position.y > Title.footer_y())
	check("...clear of both cards", not button.intersects(Title.card(0)) and not button.intersects(Title.card(1)))
	key(overlay, KEY_S)
	check("S opens the settings, the world still stopped", overlay.screen == "settings" and paused)
	key(overlay, KEY_ESCAPE)
	check("Esc goes back to the menu", overlay.screen == "menu")
	click(overlay, button.get_center())
	check("clicking the button opens the settings", overlay.screen == "settings")

	# Layout, in the 1280x720 canvas.
	var font := ThemeDB.fallback_font
	var panel := SettingsPanel.PANEL
	check("the panel is on screen", view.encloses(panel))
	for i in Settings.ROWS.size():
		var id: String = Settings.ROWS[i]
		var row := SettingsPanel.row_rect(i)
		check("row '%s' is inside the panel" % id, panel.encloses(row), str(row))
		for j in range(i + 1, Settings.ROWS.size()):
			check("rows '%s' and '%s' do not overlap" % [id, Settings.ROWS[j]], not row.intersects(SettingsPanel.row_rect(j)))
		if id in Settings.BUTTONS:
			continue
		var label_w := font.get_string_size(Settings.LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE).x
		if Settings.KEYS.has(id):
			label_w += 12.0 + font.get_string_size(Settings.KEYS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE - 3).x
		check("'%s' label ends before its control" % id, SettingsPanel.LABEL_X + label_w + 12.0 < SettingsPanel.CONTROL_X, "%.0f" % label_w)
		var widest := font.get_string_size("3.00x" if id == "look" else "muted" if id == "volume" else "100%", HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE).x
		check("'%s' value fits in the panel" % id, SettingsPanel.bar_rect(i).end.x + 22.0 + widest < panel.end.x)
	var hint_w := font.get_string_size(SettingsPanel.HINT, HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.HINT_SIZE).x
	check("the hint sits below the panel", SettingsPanel.hint_y() - SettingsPanel.HINT_SIZE > panel.end.y and SettingsPanel.hint_y() < view.size.y)
	check("the hint stays left of the mage", Title.LEFT + hint_w < view.size.x * 0.6, "%.0f" % hint_w)
	check("smallest settings text is at least 12 px in the 960x540 frame", minf(SettingsPanel.HINT_SIZE, SettingsPanel.LABEL_SIZE) * 0.75 >= 12.0)

	# Keys.
	check("volume starts at its default", is_equal_approx(Settings.volume, Settings.VOLUME_DEFAULT))
	check("the first row is chosen", overlay._row == 0)
	key(overlay, KEY_LEFT)
	check("Left lowers the volume one step", is_equal_approx(Settings.volume, Settings.VOLUME_DEFAULT - Settings.VOLUME_STEP), str(Settings.volume))
	check("...and the sound gets quieter", is_equal_approx(AudioServer.get_bus_volume_linear(0), Settings.volume), str(AudioServer.get_bus_volume_linear(0)))
	key(overlay, KEY_DOWN)
	check("Down chooses Sound, under Volume", Settings.ROWS[overlay._row] == "sound")
	check("sound starts on", Settings.sound and not AudioServer.is_bus_mute(0))
	key(overlay, KEY_RIGHT)
	check("Right on Sound turns every sound off", not Settings.sound and AudioServer.is_bus_mute(0))
	key(overlay, KEY_ENTER)
	check("Enter turns it back on", Settings.sound and not AudioServer.is_bus_mute(0))
	var switch := SettingsPanel.bar_rect(Settings.ROWS.find("sound"))
	check("the sound switch is a switch, not a bar", switch.size.x < SettingsPanel.BAR_WIDTH / 2.0)
	click(overlay, switch.get_center())
	click(overlay, switch.get_center(), false)
	check("clicking the switch turns the sound off", not Settings.sound and AudioServer.is_bus_mute(0))
	check("...and the panel says Off", Settings.value_text(self, "sound") == "Off")
	click(overlay, switch.get_center())
	click(overlay, switch.get_center(), false)
	check("...and on again", Settings.sound and Settings.value_text(self, "sound") == "On")
	key(overlay, KEY_DOWN)
	key(overlay, KEY_RIGHT)
	check("Down then Right raises mouse look speed", is_equal_approx(Settings.look, Settings.LOOK_DEFAULT + Settings.LOOK_STEP), str(Settings.look))
	for k in 20:
		key(overlay, KEY_RIGHT)
	check("...but not past its top", is_equal_approx(Settings.look, Settings.LOOK_MAX))
	key(overlay, KEY_UP)
	key(overlay, KEY_UP)
	for k in 20:
		key(overlay, KEY_LEFT)
	check("volume stops at silent", Settings.volume == 0.0)

	# The mouse: click on a bar, drag along it.
	var look_bar := SettingsPanel.bar_rect(Settings.ROWS.find("look"))
	click(overlay, look_bar.get_center())
	var middle := lerpf(Settings.LOOK_MIN, Settings.LOOK_MAX, 0.5)
	check("clicking the middle of the look bar sets the middle speed", absf(Settings.look - middle) < 0.051, str(Settings.look))
	var drag := InputEventMouseMotion.new()
	drag.position = look_bar.position + Vector2(-40, 0)
	overlay._input(drag)
	check("dragging off its left end gives the slowest", is_equal_approx(Settings.look, Settings.LOOK_MIN), str(Settings.look))
	click(overlay, drag.position, false)
	drag.position = look_bar.end
	overlay._input(drag)
	check("letting go stops the drag", is_equal_approx(Settings.look, Settings.LOOK_MIN))
	var vol_bar := SettingsPanel.bar_rect(Settings.ROWS.find("volume"))
	click(overlay, vol_bar.position + Vector2(vol_bar.size.x * 0.75, 0))
	click(overlay, Vector2.ZERO, false)
	check("clicking three quarters along the volume bar gives 75%", absf(Settings.volume - 0.75) < 0.011, str(Settings.volume))

	# Look speed reaches the camera.
	var p = scene.get_node("Player")
	Settings.set_value("look", 2.0)
	var pivot: Node3D = p.camera_pivot
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var before := pivot.rotation.y
		var turn := InputEventMouseMotion.new()
		turn.relative = Vector2(100, 0)
		p._unhandled_input(turn)
		check("look speed 2x turns the camera twice as far", is_equal_approx(before - pivot.rotation.y, 100.0 * p.mouse_sensitivity * 2.0), str(before - pivot.rotation.y))
	else:
		print("NOTE  the mouse cannot be captured headless; camera turn not checked")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Back.
	click(overlay, SettingsPanel.row_rect(Settings.ROWS.find("back")).get_center())
	check("Back returns to the menu", overlay.screen == "menu")
	key(overlay, KEY_S)
	for k in Settings.ROWS.size() - 1:
		key(overlay, KEY_DOWN)
	key(overlay, KEY_ENTER)
	check("Enter on Back returns to the menu", overlay.screen == "menu")

	# Reset to defaults (run 249): beside Back, dimmed while there is nothing to put back.
	var reset_i := Settings.ROWS.find("reset")
	var back_box := SettingsPanel.row_rect(Settings.ROWS.find("back"))
	var reset_box := SettingsPanel.row_rect(reset_i)
	check("Reset to defaults sits beside Back, on its line", reset_i >= 0 and is_equal_approx(reset_box.position.y, back_box.position.y) and reset_box.position.x > back_box.end.x)
	check("...and inside the panel", SettingsPanel.PANEL.encloses(reset_box), str(reset_box))
	var reset_w := ThemeDB.fallback_font.get_string_size("Reset to defaults", HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsPanel.LABEL_SIZE).x
	check("...wide enough for its words", reset_box.size.x > reset_w + 20.0, "%.0f" % reset_box.size.x)
	check("...and it is not on the pause screen's list of settings", not overlay._pause_choices()[1]["text"].to_lower().contains("reset"))
	Settings.reset()
	check("at the defaults, Reset has nothing to do", Settings.at_defaults())
	Settings.set_value("volume", 0.3)
	Settings.set_value("look", 2.5)
	Settings.set_value("hud", 1.2)
	Settings.sound = false
	Settings.apply_volume()
	var hero_before := Settings.hero
	check("changed values are not the defaults", not Settings.at_defaults())
	key(overlay, KEY_S)
	click(overlay, reset_box.get_center())
	check("a click on Reset puts every value back", Settings.volume == Settings.VOLUME_DEFAULT and Settings.look == Settings.LOOK_DEFAULT and Settings.hud == Settings.HUD_DEFAULT and Settings.sound and Settings.at_defaults())
	check("...the sound is back on at full volume", not AudioServer.is_bus_mute(0) and is_equal_approx(AudioServer.get_bus_volume_linear(0), Settings.VOLUME_DEFAULT))
	check("...the hero is not a setting it touches", Settings.hero == hero_before)
	check("...and the panel stays open", overlay.screen == "settings")
	Settings.set_value("shake", 0.25)
	key(overlay, KEY_ESCAPE)
	key(overlay, KEY_S)   # opens on the first row
	for k in reset_i:
		key(overlay, KEY_DOWN)
	key(overlay, KEY_ENTER)
	check("Down to Reset and Enter does the same", Settings.shake == Settings.SHAKE_DEFAULT and overlay.screen == "settings")
	key(overlay, KEY_ESCAPE)

	# Screen shake: a bar from off to full, and every shake in the game follows it.
	var shake_row := Settings.ROWS.find("shake")
	check("there is a Screen shake row, at full by default", shake_row >= 0 and Settings.shake == Settings.SHAKE_DEFAULT)
	Settings.set_value("shake", 0.0)
	var shaker := CameraShake.new()
	shaker.kick("hurt")
	shaker.burst(4.0, 1.0)
	Settings.sound = false
	check("while the sound is off the volume row is dimmed", Settings.dimmed("volume") and not Settings.dimmed("look"))
	Settings.sound = true
	check("...and not once it is back on", not Settings.dimmed("volume"))
	check("with it off, nothing shakes", shaker.amount == 0.0)
	check("...and the panel says Off", Settings.value_text(self, "shake") == "Off")
	Settings.set_value("shake", 0.5)
	shaker.kick("hurt")
	check("at half, a kick is half as hard", is_equal_approx(shaker.amount, CameraShake.KICKS["hurt"] * 0.5), str(shaker.amount))
	Settings.set_value("shake", Settings.SHAKE_DEFAULT)
	var big := CameraShake.new()
	big.kick("big_hit")
	check("a big hit gives a small kick", big.amount > 0.0 and big.amount < CameraShake.KICKS["surge"])
	check("...and the shake dies away", big.step(1.0).length() >= 0.0 and big.amount == 0.0)

	# M in play is the same switch: the panel shows what M did, and M undoes the panel.
	var m := InputEventAction.new()
	m.action = "mute"
	m.pressed = true
	p._unhandled_input(m)
	check("M in play turns the sound off", not Settings.sound and AudioServer.is_bus_mute(0))
	check("...and the settings panel shows it off", Settings.value_text(self, "sound") == "Off")
	p._unhandled_input(m)
	check("M again turns it back on", Settings.sound and not AudioServer.is_bus_mute(0))
	check("sound is not a spellbook note any more", not p.spellbook.notes.has("muted"))

	# Kept between sessions, in their own file (the spellbook's save is not touched).
	Spellbook.use_saves = true
	Settings.set_value("volume", 0.3)
	Settings.set_value("look", 1.5)
	Settings.toggle_sound()
	Settings.volume = 1.0
	Settings.look = 1.0
	Settings.sound = true
	Settings._loaded = false
	Settings.load_once()
	check("sound off is kept between sessions", not Settings.sound and AudioServer.is_bus_mute(0))
	check("volume is kept between sessions", is_equal_approx(Settings.volume, 0.3), str(Settings.volume))
	check("look speed is kept between sessions", is_equal_approx(Settings.look, 1.5), str(Settings.look))
	check("...and the kept volume is in effect at once", is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.3))
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "volume", 7.0)
	cfg.set_value("settings", "look", -2.0)
	cfg.save(Settings.PATH)
	Settings._loaded = false
	Settings.load_once()
	check("values out of range in the file are brought into range", Settings.volume == 1.0 and Settings.look == Settings.LOOK_MIN, "%s %s" % [Settings.volume, Settings.look])
	var junk := FileAccess.open(Settings.PATH, FileAccess.WRITE)
	junk.store_string("not a settings file {{{")
	junk = null
	Settings.volume = Settings.VOLUME_DEFAULT
	Settings.look = Settings.LOOK_DEFAULT
	Settings._loaded = false
	Settings.load_once()
	check("a broken file gives the defaults", Settings.volume == Settings.VOLUME_DEFAULT and Settings.look == Settings.LOOK_DEFAULT)
	check("...sound on, too", Settings.sound)

	# An old spellbook save that had the sound off: carried over once, then the settings decide.
	var old_save: PackedByteArray = FileAccess.get_file_as_bytes(Spellbook.SAVE_PATH) if FileAccess.file_exists(Spellbook.SAVE_PATH) else PackedByteArray()
	var book := FileAccess.open(Spellbook.SAVE_PATH, FileAccess.WRITE)
	book.store_var({"version": Spellbook.SAVE_VERSION, "notes": {"muted": true, "board": "pieces"}, "marks": []})
	book = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.sound = true
	Settings._loaded = false
	Settings.load_once()
	check("an old save's sound-off note is carried over", not Settings.sound and AudioServer.is_bus_mute(0))
	Settings.toggle_sound()
	Settings._loaded = false
	Settings.load_once()
	check("...once: after that the settings file decides", Settings.sound)
	var good_save := FileAccess.open(Spellbook.SAVE_PATH, FileAccess.WRITE)
	good_save.store_var({"version": Spellbook.SAVE_VERSION, "notes": {"muted": false}, "marks": []})
	good_save = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.sound = false
	Settings._loaded = false
	Settings.load_once()
	check("no settings file and no old note: sound on", Settings.sound)
	if old_save.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Spellbook.SAVE_PATH))
	else:
		var restore := FileAccess.open(Spellbook.SAVE_PATH, FileAccess.WRITE)
		restore.store_buffer(old_save)
		restore = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Spellbook.use_saves = false
	Settings.sound = true
	Settings.apply_volume()
	check("the settings are not in the spellbook's notes", not p.spellbook.notes.has("volume") and not p.spellbook.notes.has("look"))

	print("settings: %d failures" % failures)
	quit(1 if failures > 0 else 0)
