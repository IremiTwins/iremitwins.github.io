class_name HudDanger
extends RefCounted
## Low health in a wave run (run 196): at AT health or less the screen's edges pulse a dim red,
## slowly, so the danger shows without looking at the bar. Soft: a few bands fading inwards.
## The HUD calls draw() under everything else in a wave run.

const AT := 2                           ## health at or below which the edges pulse (0 = never)
const COLOR := Color(0.75, 0.05, 0.05)  ## the pulse's red
const STRENGTH := 0.45                  ## how strong it gets at its peak, at the very edge (0 to 1)
const RISE := 0.35                      ## how much stronger at 1 health than at AT, as a share
const PULSE := 0.9                      ## pulses a second: slow, like a heartbeat at rest
const WIDTH := 110.0                    ## how far in from the edges it reaches, in pixels
const BANDS := 10                       ## steps from the edge inwards (more = softer)


## How strong the edge is now (0 = not shown), for `health` at `seconds`.
static func strength(health: int, seconds: float) -> float:
	if health > AT or health <= 0:
		return 0.0
	var worse := 1.0 + RISE * float(AT - health) / maxf(AT - 1, 1)
	var beat := 0.5 + 0.5 * sin(seconds * TAU * PULSE)
	return STRENGTH * worse * (0.35 + 0.65 * beat)


## Draws the pulsing edge on `hud` (a Control as big as the screen).
static func draw(hud: Control, health: int, seconds: float) -> void:
	var s := strength(health, seconds)
	if s <= 0.0:
		return
	var size := hud.size
	var step := WIDTH / BANDS
	for band in BANDS:
		var a := s * pow(1.0 - float(band) / BANDS, 2.0) / 2.0   # bands overlap at the corners, so each is half
		var inset := band * step
		var c := Color(COLOR, a)
		hud.draw_rect(Rect2(inset, inset, size.x - inset * 2.0, step), c)
		hud.draw_rect(Rect2(inset, size.y - inset - step, size.x - inset * 2.0, step), c)
		hud.draw_rect(Rect2(inset, inset + step, step, size.y - (inset + step) * 2.0), c)
		hud.draw_rect(Rect2(size.x - inset - step, inset + step, step, size.y - (inset + step) * 2.0), c)
