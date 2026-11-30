class_name SealPlay
extends RefCounted
## The board's map plays the spell in miniature, over and over (run 164; split out of
## sigil/seal_map.gd in run 170): a bright bolt flies each line, each burst flashes open as it
## goes off, Trail's bursts flash as the bolt passes, and what happens at the same moment plays
## together (run 169: the steps' beats). The map's Pen records the steps as it draws.

const FLY_TIME := 0.32        ## seconds a bolt takes along one line on the map
const BURST_TIME := 0.38      ## seconds a burst takes to flash open and fade
const REST_TIME := 0.7        ## seconds of stillness before it plays again
const HEAD := Color(1.0, 0.97, 0.85)   ## the flying bolt's head
const HEAD_RADIUS := 4.0      ## pixels
const TRAIL := 0.35           ## the bolt's trail, as a share of its line


## The beats these steps fall on, in order, each with its steps: [[beat, [step...]], ...].
static func beats(steps: Array) -> Array:
	var by := {}
	for step in steps:
		if not by.has(step.back()):
			by[step.back()] = []
		by[step.back()].append(step)
	var keys := by.keys()
	keys.sort()
	return keys.map(func(k): return [k, by[k]])


## How long a beat takes: its longest step (a flight, or a burst).
static func _beat_length(beat_steps: Array) -> float:
	return BURST_TIME if beat_steps.any(func(s): return s[0] == "burst") else FLY_TIME


## How long one playing of these steps takes, the rest after it included.
static func play_length(steps: Array) -> float:
	var length := REST_TIME
	for b in beats(steps):
		length += _beat_length(b[1])
	return length


## Which beat (its place in beats()) is playing `clock` seconds in (looping), and how far
## through it (0 to 1); [-1, 0] during the rest.
static func playing(steps: Array, clock: float) -> Array:
	var t := fmod(clock, play_length(steps))
	var all := beats(steps)
	for i in all.size():
		var length := _beat_length(all[i][1])
		if t < length:
			return [i, t / length]
		t -= length
	return [-1, 0.0]


## A point along a line on the map, bent aside as Pen.curve bends Comet's.
static func _along(tail: Vector2, tip: Vector2, bend: float, t: float) -> Vector2:
	return tail.lerp(tip, t) + (tip - tail).orthogonal() * bend * 4.0 * t * (1.0 - t)


## Over the drawn map: the steps playing now, at `clock` seconds.
static func play(pen: SealMap.Pen, clock: float) -> void:
	if pen.item == null or pen.steps.is_empty():
		return
	var now := playing(pen.steps, clock)
	if now[0] < 0:
		return
	for step in beats(pen.steps)[now[0]][1]:
		_play_step(pen, step, now[1])


## One step, `p` of the way through.
static func _play_step(pen: SealMap.Pen, step: Array, p: float) -> void:
	if step[0] == "fly":
		for drop in step[4]:   # Trail's bursts flash as the bolt passes them
			if drop[0] <= p:
				var q: float = clampf((p - drop[0]) / maxf(1.0 - drop[0], 0.25), 0.0, 1.0)
				var dr: float = drop[2] * pen.scale * lerpf(0.4, 1.0, sqrt(q))
				pen.item.draw_circle(pen.px(drop[1]), dr, Color(drop[3].lightened(0.35), 0.55 * (1.0 - q)))
		var head := _along(step[1], step[2], step[3], p)
		var tail := _along(step[1], step[2], step[3], maxf(p - TRAIL, 0.0))
		pen.item.draw_line(pen.px(tail), pen.px(head), Color(HEAD, 0.6), 3.0, true)
		pen.item.draw_circle(pen.px(head), HEAD_RADIUS, HEAD)
	else:
		var r: float = step[2] * pen.scale * lerpf(0.35, 1.0, sqrt(p))
		var color: Color = step[3]
		pen.item.draw_circle(pen.px(step[1]), r, Color(color.lightened(0.35), 0.7 * (1.0 - p)))
		pen.item.draw_arc(pen.px(step[1]), r, 0.0, TAU, 40, Color(HEAD, 1.0 - p), 2.5, true)
