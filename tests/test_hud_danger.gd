extends SceneTree
# Checks the low-health warning (ui/hud_danger.gd, run 196): the edges pulse red only at AT
# health or less (not when well, not when fallen), stronger at 1 than at AT, rising and falling
# over a pulse, never past full strength; the HUD draws it in wave runs.
#   godot --headless --path . -s tests/test_hud_danger.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	check("well: no warning", HudDanger.strength(HudDanger.AT + 1, 0.3) == 0.0 and HudDanger.strength(10, 0.3) == 0.0)
	check("fallen: none either (the end screen is up)", HudDanger.strength(0, 0.3) == 0.0)
	var low := []
	for i in 40:
		low.append(HudDanger.strength(HudDanger.AT, i * 0.05))
	check("at AT health it pulses: it rises and falls over a second", low.max() > low.min() * 1.5 and low.min() > 0.0, str([low.min(), low.max()]))
	var peak := 1.0 / (4.0 * HudDanger.PULSE)   # the sine's top
	check("...stronger at 1 health than at AT", HudDanger.strength(1, peak) > HudDanger.strength(HudDanger.AT, peak))
	check("...and never past full strength", HudDanger.strength(1, peak) <= 1.0)
	check("the HUD draws it in wave runs", FileAccess.get_file_as_string("res://ui/hud.gd").contains("HudDanger.draw("))
	print("hud_danger: %d failures" % failures)
	quit(1 if failures > 0 else 0)
