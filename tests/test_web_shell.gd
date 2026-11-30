extends SceneTree
# Checks the web build's own loading page (web/shell.html, run 91): the Web preset uses it,
# it keeps every word Godot fills in when it exports, it shows the game's name and a tip,
# and the engine's boot screen after it is dark with no logo, so loading flows into the title.
#   godot --headless --path . -s tests/test_web_shell.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var shell_path := ""
	for section in presets.get_sections():
		if presets.get_value(section, "platform", "") == "Web":
			shell_path = presets.get_value(section + ".options", "html/custom_html_shell", "")
	check("the Web preset uses the game's own loading page", shell_path == "res://web/shell.html", shell_path)
	var page := FileAccess.get_file_as_string("res://web/shell.html")
	check("the loading page is there", page.length() > 1000)
	for word in ["$GODOT_URL", "$GODOT_CONFIG", "$GODOT_THREADS_ENABLED", "$GODOT_HEAD_INCLUDE", "$GODOT_PROJECT_NAME"]:
		check("the page keeps " + word + " for the export to fill in", page.contains(word))
	check("it starts the game and reports progress", page.contains("engine.startGame") and page.contains("onProgress"))
	check("it still shows a notice when the browser cannot run the game", page.contains("displayFailureNotice") and page.contains("getMissingFeatures"))
	check("in full screen it keeps Esc for the game (Keyboard Lock), so closing the board does not end full screen",
		page.contains("navigator.keyboard.lock(['Escape'])") and page.contains("fullscreenchange"))
	check("it has tips to show while it loads", page.contains("const TIPS") and page.contains("TIP_SECONDS"))
	var dark: Color = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.WHITE)
	check("the boot screen after it is dark, as the page is", dark.get_luminance() < 0.1, str(dark))
	check("...with no engine logo on it", ProjectSettings.get_setting("application/boot_splash/show_image", true) == false)
	print("FAILURES: ", failures)
	quit(failures)
