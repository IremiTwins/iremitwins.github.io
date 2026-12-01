extends SceneTree
# Checks hit-stop (player/hit_stop.gd, run 172): a big hit slows the world to SCALE for SECONDS
# of real time and puts the time scale back as it was; a hit meanwhile does not stack; small hits
# and a paused game do nothing; headless (tests, the simulator) it is off unless asked.
#   godot --headless --path . -s tests/test_hit_stop.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	await process_frame
	check("headless, a big hit does not stop the world (tests count frames)", not HitStop.hit(self) and Engine.time_scale == 1.0)
	Engine.time_scale = 0.5   # as the simulator or the picture tool might set it
	check("a big hit stops the world", HitStop.hit(self, true) and is_equal_approx(Engine.time_scale, 0.5 * HitStop.SCALE))
	check("...a second hit meanwhile does not stack", not HitStop.hit(self, true) and is_equal_approx(Engine.time_scale, 0.5 * HitStop.SCALE))
	await create_timer(HitStop.SECONDS + 0.1, true, false, true).timeout
	check("...and after SECONDS the time scale is back as it was", is_equal_approx(Engine.time_scale, 0.5) and not HitStop.stopping, str(Engine.time_scale))
	Engine.time_scale = 1.0
	paused = true
	check("a paused game is not stopped", not HitStop.hit(self, true) and Engine.time_scale == 1.0)
	paused = false
	check("a stop is short: under a tenth of a second", HitStop.SECONDS > 0.0 and HitStop.SECONDS < 0.1)
	check("a shield bash's stop is shorter still (run 242)", HitStop.hit(self, true, HitStop.BASH_SECONDS) and HitStop.BASH_SECONDS < HitStop.SECONDS)
	await create_timer(HitStop.BASH_SECONDS + 0.1, true, false, true).timeout
	check("...and ends", not HitStop.stopping and is_equal_approx(Engine.time_scale, 1.0))
	check("the Knight's bash asks for it", FileAccess.get_file_as_string("res://player/knight_shield.gd").contains("HitStop.BASH_SECONDS"))
	check("only big hits stop it (the player asks at CameraShake.BIG_HIT)", FileAccess.get_file_as_string("res://player/player.gd").contains("HitStop.hit(get_tree())"))
	quit(1 if failures > 0 else 0)
