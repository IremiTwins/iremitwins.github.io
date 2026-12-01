class_name HitStop
extends RefCounted
## Hit-stop (run 172): a big hit (CameraShake.BIG_HIT damage or more in one blow: the third
## swing of the Knight's combo, a big seal landing) holds the world almost still for a moment,
## so the blow lands with weight. Engine.time_scale goes to SCALE for SECONDS of real time and
## back to what it was. One at a time: a hit during a stop does not lengthen it.
## Not when headless: the tests and the wave simulator count frames, and a stop would skew them.

const SECONDS := 0.06   ## real seconds the world holds still (0 = no hit-stop)
const BASH_SECONDS := 0.04   ## a shield bash that meets something holds the world this long (run 242; 0 = none)
const SCALE := 0.05     ## how fast the world runs meanwhile (0 would stop timers too)

static var stopping := false   ## a stop is on now


## A big hit landed: stop the world for a moment, in `tree`. `even_headless` is for the test.
## `seconds` for a stop of another length (the Knight's shield bash, run 242: BASH_SECONDS).
static func hit(tree: SceneTree, even_headless := false, seconds := SECONDS) -> bool:
	if seconds <= 0.0 or stopping or tree == null or tree.paused:
		return false
	if DisplayServer.get_name() == "headless" and not even_headless:
		return false
	stopping = true
	Engine.time_scale *= SCALE
	tree.create_timer(seconds, true, false, true).timeout.connect(_end)
	return true


static func _end() -> void:
	Engine.time_scale = snapped(Engine.time_scale / SCALE, 0.0001)   # divided back, so a board slowing the fight meanwhile (sigil/board_pause.gd) stays
	stopping = false
