class_name RingBursts
extends RefCounted
## What the casting ring does when a beat lands, drawn by ui/hud.gd: the gem that was hit
## bursts (a flash, a ring racing out and sparks thrown outward, in green; a perfect is
## gold and bigger), and a flawless cast (every beat of two or more hit, so it is cast
## twice) sends two gold rings out from the whole ring, one after the other: the two casts.
## It keeps its own list, so a burst plays out after the cast has gone.

const LIFE := 0.45             ## seconds a gem's burst lasts
const REACH := 26.0            ## pixels its ring races out to (a perfect: times PERFECT_SCALE)
const PERFECT_SCALE := 1.5
const SPARKS := 10             ## sparks thrown out of a hit gem
const HIT := Color(0.45, 0.95, 0.55)
const PERFECT := Color(1.0, 0.85, 0.3)
const TWICE_LIFE := 0.8        ## seconds each of the flawless cast's two rings lasts
const TWICE_GAP := 0.18        ## seconds between the two
const TWICE_REACH := 46.0      ## pixels past the ring they spread to

var bursts: Array = []         ## {angle, color, age, scale}
var twice_age := -1.0          ## seconds since the flawless rings began (-1: none)
var _beats = null              ## the beats of the cast being watched (a new cast is a new array)
var _seen := {}                ## beat index -> its state last time


## Called every frame with the player's cast_view() ({} when nothing is being cast).
func update(cast: Dictionary, delta: float) -> void:
	for burst in bursts:
		burst["age"] += delta
	bursts = bursts.filter(func(b): return b["age"] < LIFE)
	if twice_age >= 0.0:
		twice_age += delta
		if twice_age > TWICE_LIFE + TWICE_GAP:
			twice_age = -1.0
	if cast.is_empty():
		return
	if not is_same(cast["beats"], _beats):
		_beats = cast["beats"]
		_seen = {}
	var hits := 0
	for i in _beats.size():
		var beat: Dictionary = _beats[i]
		if beat["state"] == "hit" and _seen.get(i, "") != "hit":
			var perfect: bool = String(beat["label"]).begins_with("perfect")
			bursts.append({"angle": -PI / 2.0 + TAU * beat["at"] / cast["length"], "age": 0.0,
				"color": PERFECT if perfect else HIT, "scale": PERFECT_SCALE if perfect else 1.0})
		_seen[i] = beat["state"]
		hits += 1 if beat["state"] == "hit" else 0
	if _beats.size() >= 2 and hits == _beats.size() and _seen.get(-1, "") != "twice":
		_seen[-1] = "twice"
		twice_age = 0.0


## Draws the bursts on `canvas` for a ring of `radius` round `center`.
func draw(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	for burst in bursts:
		var t: float = burst["age"] / LIFE
		var fade := 1.0 - t
		var color: Color = burst["color"]
		var scale: float = burst["scale"]
		var along := Vector2.from_angle(burst["angle"])
		var spot := center + along * radius
		var out := 1.0 - pow(1.0 - t, 3.0)   # fast out, slow to finish
		if t < 0.3:   # a white-hot flash on the gem
			canvas.draw_circle(spot, (9.0 + 6.0 * t) * scale, Color(1.0, 1.0, 0.95, (1.0 - t / 0.3) * 0.9))
		canvas.draw_arc(spot, 6.0 + REACH * scale * out, 0.0, TAU, 32, Color(color, fade * 0.9), 3.0 * fade + 1.0, true)
		for k in SPARKS:
			var dir := Vector2.from_angle(burst["angle"] + TAU * k / SPARKS + 0.3)
			var near := spot + dir * (6.0 + REACH * 0.6 * scale * out)
			var far := spot + dir * (10.0 + REACH * 1.2 * scale * out)
			canvas.draw_line(near, far, Color(color.lightened(0.3), fade), 2.0, true)
	if twice_age >= 0.0:
		for n in 2:
			var age := twice_age - n * TWICE_GAP
			if age < 0.0 or age > TWICE_LIFE:
				continue
			var t := age / TWICE_LIFE
			var out := 1.0 - pow(1.0 - t, 3.0)
			canvas.draw_arc(center, radius + 8.0 + TWICE_REACH * out, 0.0, TAU, 96, Color(PERFECT, (1.0 - t) * 0.95), 4.0 * (1.0 - t) + 1.0, true)
