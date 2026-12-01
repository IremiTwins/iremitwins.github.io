class_name HudCleared
extends RefCounted
## A wave cleared (run 201): behind the big gold words a soft band of light, with a brighter
## stripe sweeping across it left to right, and a gold line opening out under the words; all
## gone in TIME. World/waves.gd tells the HUD (`wave_cleared`); the HUD draws this before the words.

const TIME := 1.1                  ## seconds it lasts
const COLOR := Look.GOLD
const BAND_HEIGHT := 96.0          ## the soft band behind the words, in pixels
const BAND_ALPHA := 0.3            ## its strength at the start, in the middle (the screen stays readable)
const SWEEP_WIDTH := 240.0         ## the bright stripe crossing the band
const SWEEP_ALPHA := 0.6
const STEPS := 10                  ## steps of each soft edge (more = smoother)
const LINE_REACH := 300.0          ## how far each half of the line under the words opens out
const WORDS_Y := 0.5               ## where the words sit, as a share of the screen's height (less WORDS_UP)
const WORDS_UP := 106.0


## Draws it on `hud`, `age` seconds after the wave was cleared (nothing once TIME has passed).
static func draw(hud: Control, age: float) -> void:
	if age < 0.0 or age >= TIME:
		return
	var t := age / TIME
	var fade := 1.0 - t * t
	var mid := hud.size.y * WORDS_Y - WORDS_UP
	var band := Rect2(0.0, mid - BAND_HEIGHT / 2.0, hud.size.x, BAND_HEIGHT)
	# The band: strongest in the middle, softer towards its top and bottom.
	for i in STEPS:
		var inset := BAND_HEIGHT * 0.5 * i / STEPS
		hud.draw_rect(Rect2(band.position.x, band.position.y + inset, band.size.x, band.size.y - inset * 2.0), Color(COLOR, BAND_ALPHA / STEPS * fade))
	# The stripe sweeps from off the left edge to off the right in the first two thirds.
	var sweep := clampf(t / 0.66, 0.0, 1.0)
	var x := lerpf(-SWEEP_WIDTH, hud.size.x, ease(sweep, 0.6))
	for i in STEPS:
		var w := SWEEP_WIDTH * (1.0 - float(i) / STEPS)
		var h := band.size.y * (1.0 - 0.5 * float(i) / STEPS)
		hud.draw_rect(Rect2(x + (SWEEP_WIDTH - w) / 2.0, band.position.y + (band.size.y - h) / 2.0, w, h), Color(COLOR, SWEEP_ALPHA / STEPS * fade))
	# The line under the words opens out from the middle.
	var reach := LINE_REACH * ease(minf(t * 2.0, 1.0), 0.4)
	var line_y := mid + BAND_HEIGHT * 0.28
	hud.draw_line(Vector2(hud.size.x / 2.0 - reach, line_y), Vector2(hud.size.x / 2.0 + reach, line_y), Color(COLOR, 0.9 * fade), 2.0, true)
