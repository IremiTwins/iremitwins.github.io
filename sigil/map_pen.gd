class_name MapPen
extends RefCounted
## Draws onto a canvas in metres (ahead is up, you at 0, 0), or with no canvas only
## measures what would be drawn: its bounds and how many bursts and arcs.
## (Run 240: out of sigil/seal_map.gd, where it was the inner class SealMap.Pen.)

var item: CanvasItem      ## null: measure only
var font: Font
var at := Vector2.ZERO    ## where you are, in pixels
var scale := 8.5          ## pixels per metre (SealMap.SCALE until fitted)
var fade := 1.0           ## the copy being drawn: 1, or SealMap.COPY_FADE
var low := Vector2(INF, INF)    ## the bounds of everything drawn, in metres
var high := Vector2(-INF, -INF)
var bursts: Array = []    ## [centre, radius] of every burst, in metres
var steps: Array = []     ## what the spell does, for playing it: ["fly", tail, tip, bend, drops, beat] or ["burst", centre, radius, colour, beat]
var beat := 0             ## when the next step happens: steps on the same beat play together (run 169)
var last := 0             ## the latest beat used
var drops := 0            ## Trail's bursts drawn along the way (they play with the flight they fall from)
var arcs := 0             ## Comet paths drawn

func _init(canvas: CanvasItem, text_font: Font) -> void:
	item = canvas
	font = text_font

func px(m: Vector2) -> Vector2:
	return at + m * scale

## A length in pixels, in metres.
func metres(pixels: float) -> float:
	return pixels / scale

func tint(color: Color) -> Color:
	return Color(color, color.a * fade)

func _on_beat() -> int:
	last = maxi(last, beat)
	return beat

func _grow(m: Vector2, r: float) -> void:
	low = low.min(m - Vector2(r, r))
	high = high.max(m + Vector2(r, r))

## A burst: a filled circle, or dashed for a ward (it only happens if something steps in).
func disc(m: Vector2, r: float, color: Color, dashed: bool) -> void:
	_grow(m, r)
	bursts.append([m, r])
	steps.append(["burst", m, r, color, _on_beat()])
	if item == null:
		return
	if dashed:
		SealArt.dashed_circle(item, px(m), r * scale, tint(color), 1.5)
	else:
		item.draw_circle(px(m), r * scale, tint(Color(color, 0.16)))
		item.draw_arc(px(m), r * scale, 0.0, TAU, 40, tint(color), 1.6, true)

func ring(m: Vector2, r: float, color: Color, width: float, fill := 0.0) -> void:
	_grow(m, r)
	if item == null:
		return
	if fill > 0.0:
		item.draw_circle(px(m), r * scale, tint(Color(color, fill)))
	item.draw_arc(px(m), r * scale, 0.0, TAU, 48, tint(color), width, true)

## One of Trail's bursts, dropped along the flight just drawn: fainter, and played as the bolt passes.
func drop(m: Vector2, r: float, color: Color) -> void:
	_grow(m, r)
	drops += 1
	if not steps.is_empty() and steps.back()[0] == "fly":
		var fly: Array = steps.back()
		var line: Vector2 = fly[2] - fly[1]
		fly[4].append([clampf((m - fly[1]).dot(line) / line.length_squared(), 0.0, 1.0), m, r, color])
	if item == null:
		return
	item.draw_circle(px(m), r * scale, tint(Color(color, 0.1 * SealMap.TRAIL_FADE * 2.0)))
	item.draw_arc(px(m), r * scale, 0.0, TAU, 32, tint(Color(color, SealMap.TRAIL_FADE)), 1.2, true)

## A mark of a fixed size in pixels (the eye), wherever the seal is drawn.
func dot(m: Vector2, radius_px: float, color: Color) -> void:
	_grow(m, metres(radius_px))
	if item != null:
		item.draw_arc(px(m), radius_px, 0.0, TAU, 16, tint(color), 1.5, true)
		item.draw_circle(px(m), 2.0, tint(color))

func arrow(tail: Vector2, tip: Vector2, color: Color, width: float) -> void:
	_grow(tail, 0.0)
	_grow(tip, 0.0)
	if tail.distance_to(tip) > 0.01:
		steps.append(["fly", tail, tip, 0.0, [], _on_beat()])
	if item != null and tail.distance_to(tip) > 0.01:
		SealArt.arrow(item, px(tail), px(tip), tint(color), width)

## A path bent aside (Comet's arc, seen from above), with an arrowhead.
func curve(tail: Vector2, tip: Vector2, color: Color, width: float, bend: float) -> void:
	arcs += 1
	steps.append(["fly", tail, tip, bend, [], _on_beat()])
	var side := (tip - tail).orthogonal() * bend
	var points := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var m := tail.lerp(tip, t) + side * 4.0 * t * (1.0 - t)
		_grow(m, 0.0)
		points.append(px(m))
	if item == null:
		return
	item.draw_polyline(points, tint(color), width, true)
	var back := (points[11] - points[12]).normalized() * 7.0
	item.draw_polyline(PackedVector2Array([points[12] + back.rotated(0.5), points[12], points[12] + back.rotated(-0.5)]), tint(color), width, true)

## A short line near a point, in pixels from it (Grow's little arrows).
func line_px(m: Vector2, from_px: Vector2, to_px: Vector2, color: Color) -> void:
	if item != null:
		item.draw_line(px(m) + from_px, px(m) + to_px, tint(color), 1.4, true)

func text(m: Vector2, offset: Vector2, words: String, color: Color) -> void:
	if item != null:
		item.draw_string(font, px(m) + offset, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint(color))
