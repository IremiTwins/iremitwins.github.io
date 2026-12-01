class_name HudBoss
extends RefCounted
## A boss rises (run 207): the screen's edges darken for a moment, closing in and letting go,
## with a low horn (creatures/king_events.gd says so, through the HUD's `boss_arrives`).

const TIME := 1.4                    ## seconds it lasts
const RISE := 0.25                   ## seconds it takes to close in
const STRENGTH := 0.55               ## how dark at the very edge, at its darkest (0 to 1)
const WIDTH := 220.0                 ## how far in from the edges it reaches, in pixels
const BANDS := 12                    ## steps from the edge inwards (more = softer)


## How dark the edge is `age` seconds after a boss rose (0 = not at all).
static func strength(age: float) -> float:
	if age < 0.0 or age >= TIME:
		return 0.0
	return STRENGTH * minf(age / RISE, 1.0) * (1.0 - maxf(age - RISE, 0.0) / (TIME - RISE))


## Draws the darkened edges on `hud`.
static func draw(hud: Control, age: float) -> void:
	var s := strength(age)
	if s <= 0.0:
		return
	var size := hud.size
	var step := WIDTH / BANDS
	for band in BANDS:
		var a := s * pow(1.0 - float(band) / BANDS, 2.0) / 2.0   # bands overlap at the corners, so each is half
		var inset := band * step
		var c := Color(0.0, 0.0, 0.02, a)
		hud.draw_rect(Rect2(inset, inset, size.x - inset * 2.0, step), c)
		hud.draw_rect(Rect2(inset, size.y - inset - step, size.x - inset * 2.0, step), c)
		hud.draw_rect(Rect2(inset, inset + step, step, size.y - (inset + step) * 2.0), c)
		hud.draw_rect(Rect2(size.x - inset - step, inset + step, step, size.y - (inset + step) * 2.0), c)
