class_name OverlayMenus
extends RefCounted
## What keys and clicks do on two of the overlay's screens (run 255, out of ui/overlay.gd,
## which keeps what is on show, opening and closing them): the settings panel (rows, bars,
## switches, the bottom buttons; ui/settings.gd and ui/settings_panel.gd) and the grimoire
## (ui/grimoire.gd). Each takes the overlay (`ov`).


## Keys and clicks on the settings panel: Up and Down choose a row, Left and Right change it,
## Enter or a click works a row with no bar, a bar can be clicked or dragged, Esc goes back.
static func settings_input(ov: Node, event: InputEvent) -> void:
	var rows := Settings.ROWS
	if event is InputEventMouseMotion:
		ov._mouse = event.position
		if ov._dragging != "":
			Settings.set_value(ov._dragging, Settings.value_at(ov._dragging, ov._mouse.x))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if ov._dragging != "":
				Sound.ui(ov, "ui_click", -6.0)   # so the new volume is heard
			ov._dragging = ""
			return
		for i in rows.size():
			var id: String = rows[i]
			if id in Settings.BARS and SettingsPanel.bar_hit(i).has_point(event.position):
				ov._row = i
				ov._dragging = id
				Settings.set_value(id, Settings.value_at(id, event.position.x))
			elif SettingsPanel.row_rect(i).has_point(event.position):
				ov._row = i
				activate(ov, id)
	elif event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_ESCAPE:
				ov.close_settings()
			KEY_UP:
				ov._row = posmod(ov._row - 1, rows.size())
			KEY_DOWN:
				ov._row = posmod(ov._row + 1, rows.size())
			KEY_LEFT, KEY_RIGHT:
				if Settings.step(ov.get_tree(), rows[ov._row], 1 if event.physical_keycode == KEY_RIGHT else -1):
					Sound.ui(ov, "ui_click", -6.0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				activate(ov, rows[ov._row])
	ov.queue_redraw()


## Enter, or a click on a row that has no bar.
static func activate(ov: Node, id: String) -> void:
	match id:
		"back":
			ov.close_settings()
		"reset":
			if not Settings.at_defaults():
				Settings.reset()
				Sound.ui(ov, "ui_click", -6.0)
		"sound":
			Settings.toggle_sound()
			Sound.ui(ov, "ui_click", -6.0)   # heard only when it comes back on
		"fullscreen":
			Settings.toggle_fullscreen(ov.get_tree())
			Sound.ui(ov, "ui_click", -6.0)


## Keys and clicks on the grimoire: Esc, G or Back close it, Tab or a tab turns the page.
static func grimoire_input(ov: Node, event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		ov._mouse = event.position
		ov.queue_redraw()
	elif ov._pressed(event, KEY_ESCAPE) or ov._pressed(event, Grimoire.KEY) or ov._clicked(event, Grimoire.back_rect()):
		ov.show_grimoire(false)
	elif ov._pressed(event, Grimoire.PAGE_KEY):
		ov.grimoire_page = 1 - ov.grimoire_page
		Sound.ui(ov, "ui_click", -6.0)
		ov.queue_redraw()
	else:
		for page in Grimoire.TABS.size():
			if ov._clicked(event, Grimoire.tab_rect(page)):
				ov.grimoire_page = page
				Sound.ui(ov, "ui_click", -6.0)
				ov.queue_redraw()
