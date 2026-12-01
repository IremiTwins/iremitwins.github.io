extends SceneTree
# Checks the HUD size setting (Settings.hud, ui/hud.gd _fit_scale, run 206): at its smallest and
# largest the wave-run HUD is scaled, still fills the screen, and nothing it draws crosses or
# leaves it; the setting is a bar row on the settings panel and is saved.
#   godot --headless --path . -s tests/test_hud_size.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

static func problems(parts: Array, canvas: Rect2) -> Array:
	var found: Array = []
	for i in parts.size():
		var a: Rect2 = parts[i][1]
		if not canvas.grow(0.5).encloses(a):
			found.append("%s off the screen %s" % [parts[i][0], a])
		for j in range(i + 1, parts.size()):
			var b: Rect2 = parts[j][1]
			if a.intersects(b) and not a.encloses(b) and not b.encloses(a):
				found.append("'%s' crosses '%s'" % [parts[i][0], parts[j][0]])
	return found

func _initialize() -> void:
	Spellbook.use_saves = false
	await load("res://tests/window.gd").size_to(self, Vector2i(1280, 720))
	check("HUD size is a bar on the settings panel", "hud" in Settings.ROWS and "hud" in Settings.BARS and Settings.HUD_MIN < 1.0 and Settings.HUD_MAX > 1.0)
	Game.mode = "waves"
	Settings.seen = ["waves_intro"]
	var run: Node = load("res://forest.tscn").instantiate()
	root.add_child(run)
	await frames(20)
	var hud: Control = run.get_node("HUD/Status")
	var p: Node = run.get_node("Player")
	for s in [Settings.HUD_MAX, Settings.HUD_MIN]:
		Settings.hud = s
		p.say("Skeletons are coming.", 6.0)
		await frames(3)
		var screen: Vector2 = hud.get_viewport_rect().size
		check("at %d%% the HUD is scaled and still fills the screen" % roundi(s * 100), is_equal_approx(hud.scale.x, s) and (hud.size * s).is_equal_approx(screen), "%s %s" % [hud.scale, hud.size])
		var drawn: Array = hud.parts.duplicate()
		var bad := problems(drawn, Rect2(Vector2.ZERO, hud.size))
		check("...nothing it draws crosses or leaves the screen", bad.is_empty() and drawn.size() > 4, str(bad))
	Settings.hud = Settings.HUD_DEFAULT
	await frames(2)
	check("back at 100%: as made", is_equal_approx(hud.scale.x, 1.0))
	print("hud_size: %d failures" % failures)
	quit(1 if failures > 0 else 0)
