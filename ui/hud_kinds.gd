class_name HudKinds
extends RefCounted
## Under the wave counter, top right (run 232): the awkward kinds in the fight now, each a
## dot in its eye colour (creatures/eye_glow.gd), its name and how many, so you can pick a
## seal for them. Plain skeletons and bosses are left out (the boss has its own bar).
## The HUD calls draw() in a wave run while a wave is being fought.

const SIZE := 14            ## the names' text size
const DOT := 5.0            ## the coloured dot's radius
const DOT_GAP := 13.0       ## from the dot's middle to its name
const GAP := 14.0           ## between one kind and the next
const TOP := 72.0           ## the row's baseline, from the top of the screen (under the wave counter)
const RIGHT := 24.0         ## from the right edge, as the wave counter
const MOST := 4             ## at most this many kinds shown (the most numerous first)
const LEAVE_OUT := ["training", "minion", "splitling", "king", "colossus"]
const FLASH_TIME := 1.6     ## run 277: seconds a kind that just arrived flashes (its name gold, a ring round its dot)
const FLASH_RING := 11.0    ## the ring's widest radius

static var _seen := {}      ## the kinds in the row last frame
static var arrived := {}    ## kind -> when it arrived (seconds), while it still flashes


## The kinds to show for `alive` (the skeletons standing): [[kind, count], ...], most first.
static func tally(alive: Array) -> Array:
	var counts := {}
	for s in alive:
		if not is_instance_valid(s):
			continue
		var kind = s.get("kind")
		if not kind is String or kind in LEAVE_OUT:
			continue
		counts[kind] = counts.get(kind, 0) + 1
	var rows: Array = []
	for kind in counts:
		rows.append([kind, counts[kind]])
	rows.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	return rows.slice(0, MOST)


## How a kind is named in the row: "ember", "2 embers".
static func label(kind: String, count: int) -> String:
	return kind if count == 1 else "%d %ss" % [count, kind]


## Notes which kinds in `rows` are new since last time (at `now` seconds), so they flash.
static func notice(rows: Array, now: float) -> void:
	var here := {}
	for row in rows:
		here[row[0]] = true
		if not _seen.has(row[0]):
			arrived[row[0]] = now
	for kind in arrived.keys():
		if now - arrived[kind] >= FLASH_TIME or not here.has(kind):
			arrived.erase(kind)
	_seen = here


## How far through its flash `kind` is (0 just arrived, 1 or more: not flashing).
static func flash_of(kind: String, now: float) -> float:
	return (now - arrived[kind]) / FLASH_TIME if arrived.has(kind) else 1.0


## Draws the row on `hud`, right-aligned under the wave counter.
static func draw(hud: Control, alive: Array) -> void:
	var rows := tally(alive)
	var now := Time.get_ticks_msec() / 1000.0
	notice(rows, now)
	if rows.is_empty():
		return
	var font: Font = hud._font
	var x: float = hud.size.x - RIGHT
	for i in range(rows.size() - 1, -1, -1):   # from the right
		var text := label(rows[i][0], rows[i][1])
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		x -= w
		var t := flash_of(rows[i][0], now)
		var fresh := t < 1.0 and fmod(t * 4.0, 1.0) < 0.6   # blinks gold a few times as it arrives
		hud.backed_text(Vector2(x, TOP), text, SIZE, Look.GOLD if fresh else Look.INK)
		var dot := Vector2(x - DOT_GAP, TOP - SIZE * 0.35)
		hud.draw_circle(dot, DOT, Color(EyeGlow.of(rows[i][0])[0], 1.0))
		if t < 1.0:   # a ring spreading from the dot
			hud.draw_arc(dot, DOT + (FLASH_RING - DOT) * t, 0.0, TAU, 24, Color(Look.GOLD, 1.0 - t), 2.0, true)
		x -= DOT_GAP + DOT + GAP
