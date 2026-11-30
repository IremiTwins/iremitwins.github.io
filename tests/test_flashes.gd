extends SceneTree
# Checks the Bright flashes setting (ui/settings.gd): a bar from FLASHES_MIN to full, saved
# like the others, and it tones down a hit's flash and a burst's light.
#   godot --headless --path . -s tests/test_flashes.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	check("Bright flashes is a bar in the settings", "flashes" in Settings.ROWS and "flashes" in Settings.BARS)
	check("...full by default", Settings.flashes == Settings.FLASHES_DEFAULT and Settings.FLASHES_DEFAULT == 1.0)
	Settings.set_value("flashes", 0.0)
	check("...never quite none", Settings.flashes == Settings.FLASHES_MIN, str(Settings.flashes))
	check("...and Left at the bottom changes nothing", not Settings.step(self, "flashes", -1))
	check("...Right turns it up a step", Settings.step(self, "flashes", 1) and is_equal_approx(Settings.flashes, Settings.FLASHES_MIN + Settings.FLASHES_STEP))
	check("its value reads as a share", Settings.value_text(self, "flashes") == "%d%%" % roundi(Settings.flashes * 100.0))

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var s = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	Settings.set_value("flashes", 1.0)
	s.status.flash()
	var full: float = s.status._flash.albedo_color.a
	await create_timer(Status.FLASH_TIME + 0.1, false).timeout
	Settings.set_value("flashes", 0.25)
	s.status.flash()
	var soft: float = s.status._flash.albedo_color.a
	check("a hit's flash is a quarter as strong at 25%", is_equal_approx(soft, full * 0.25), "%.2f vs %.2f" % [soft, full])
	check("a light is toned down too", is_equal_approx(Settings.flash(4.0), 1.0))
	Settings.set_value("flashes", 1.0)
	scene.queue_free()
	await frames(5)
	print("flashes: %d failures" % failures)
	quit(1 if failures > 0 else 0)
