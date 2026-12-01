extends SceneTree
# Checks a boss's arrival (ui/hud_boss.gd, run 207): its rise darkens the screen's edges for a
# moment (closing in, then letting go) and sounds a horn.
#   godot --headless --path . -s tests/test_hud_boss.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	check("nothing before and after", HudBoss.strength(-0.1) == 0.0 and HudBoss.strength(HudBoss.TIME) == 0.0)
	check("it closes in, then lets go", HudBoss.strength(HudBoss.RISE * 0.5) < HudBoss.strength(HudBoss.RISE) and HudBoss.strength(HudBoss.TIME * 0.9) < HudBoss.strength(HudBoss.RISE)
		and is_equal_approx(HudBoss.strength(HudBoss.RISE), HudBoss.STRENGTH))
	check("the horn is one of the game's sounds", Sound.FILES.has("horn"))
	Spellbook.use_saves = false
	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var hud: Node = get_first_node_in_group("hud")
	var mage: Node = scene.get_node("Player")
	check("at first no darkening", hud._boss_age >= HudBoss.TIME)
	KingEvents.rise(scene, mage.global_position + Vector3(6, 0, 0), mage)
	check("a boss rising darkens the edges", hud._boss_age < 0.1)
	print("hud_boss: %d failures" % failures)
	quit(1 if failures > 0 else 0)
