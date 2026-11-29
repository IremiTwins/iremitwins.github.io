class_name HudRing
extends RefCounted
## The HUD's casting ring round the crosshair, split out of ui/hud.gd: the ring drawing
## itself as the cast runs, the beats as gems set in it (the next one swells and glows),
## the words beside a missed gem, the cast's name and the two key lines under it, and the
## bursts a hit leaves (ui/ring_bursts.gd). The HUD calls update() each frame and draw()
## when it draws, passing itself for fonts, text and the parts list.

const RING_RADIUS := 54.0   ## the casting ring round the crosshair, in pixels
const GEM_SIZE := 9.0       ## a beat's gem on the ring, half its length in pixels
const GEM_SWELL := 6.0      ## how much bigger the next gem grows as the bright point comes up to it
const GEM_NEAR := 0.35      ## seconds before (and after) a beat in which its gem swells and glows
const GEM_HALO := 13.0      ## the glow round the next gem at its brightest, in pixels
const GEM_LATER := 0.6      ## how solid the gems after the next one are (they wait their turn)
const RING_SHADE := 0.3     ## how dark the soft band under the ring is, so it reads over the mage's hat or bright sky (0 = none)
const RING_SHADE_WIDTH := 30.0   ## that band's width in pixels; the middle, where you aim, stays clear
## The two lines under the casting ring (K has the full list); on a dark backing, at this size.
const RING_KEYS := ["On a gem (free):   click = perfect    E more bolts    R bigger    G on yourself", "add   Z fire    X frost    C water    V wind    B lightning    N earth"]
const RING_KEYS_SIZE := 14
const RING_KEYS_MOST := 560.0   ## the widest a line may be, so the lines stay close under the ring

var _bursts := RingBursts.new()


## Each frame: lets a hit's burst and the "cast twice" rings play out.
func update(cast: Dictionary, delta: float) -> void:
	_bursts.update(cast, delta)


## Round the crosshair while a spell is being cast: the bar filling, the beats
## along it, and which keys do what on a beat.
func draw(hud: Control, cast: Dictionary) -> void:
	var center: Vector2 = hud.size / 2.0
	var radius := RING_RADIUS
	if cast.is_empty():
		_bursts.draw(hud, center, radius)   # a hit's burst and the "cast twice" rings play out after the cast
		return
	# The cast is a seal drawing itself around the crosshair: a ring that
	# closes clockwise from the top, in the colour of what is being cast.
	# Beats are gems set in the ring. Press as the bright point crosses one.
	var top := -PI / 2.0
	var color: Color = cast["color"]
	var gold := Color(0.87, 0.64, 0.23)
	var sweep: float = TAU * cast["progress"]
	if RING_SHADE > 0.0:   # a soft dark band under it all, so the ring reads whatever is behind it
		hud.draw_arc(center, radius, 0.0, TAU, 72, Color(0, 0, 0, RING_SHADE * 0.5), RING_SHADE_WIDTH + 8.0, true)
		hud.draw_arc(center, radius, 0.0, TAU, 72, Color(0, 0, 0, RING_SHADE), RING_SHADE_WIDTH, true)
	hud.draw_arc(center, radius, 0.0, TAU, 72, Color(0, 0, 0, 0.45), 9.0, true)        # the groove the ring runs in
	hud.draw_arc(center, radius + 6.5, 0.0, TAU, 72, Color(gold, 0.55), 1.2, true)       # fine gold rims, like a drawn seal
	hud.draw_arc(center, radius - 6.5, 0.0, TAU, 72, Color(gold, 0.55), 1.2, true)
	for tick in 24:                                                                  # small marks round the outside
		var out := Vector2.from_angle(top + TAU * tick / 24.0)
		hud.draw_line(center + out * (radius + 8.0), center + out * (radius + (12.0 if tick % 6 == 0 else 10.0)), Color(gold, 0.5), 1.0, true)
	if sweep > 0.01:
		hud.draw_arc(center, radius, top, top + sweep, maxi(int(sweep * 12.0), 4), Color(color, 0.95), 5.0, true)
	var next: int = cast["beats"].find_custom(func(b): return b["state"] == "open")
	for i in cast["beats"].size():
		var beat: Dictionary = cast["beats"][i]
		var at: float = top + TAU * beat["at"] / cast["length"]
		var half: float = TAU * cast["window"] / cast["length"]
		var open: bool = beat["state"] == "open"
		var is_next: bool = i == next
		var tone := Color(1.0, 0.85, 0.3) if open else Color(0.45, 0.95, 0.55) if beat["state"] == "hit" else Color(0.5, 0.5, 0.56)
		var near: float = 1.0 - clampf(absf(cast["progress"] * cast["length"] - beat["at"]) / GEM_NEAR, 0.0, 1.0) if is_next else 0.0
		# The stretch of ring where a press counts (lighting up as the point comes), and a
		# diamond-shaped gem in the middle of it. Gems after the next one wait, quieter.
		var solid := 1.0 if is_next or not open else GEM_LATER
		hud.draw_arc(center, radius, at - half, at + half, 10, Color(tone, (0.55 + 0.4 * near) * solid if open else 0.8), 9.0, true)
		var spot := center + Vector2.from_angle(at) * radius
		var gem := GEM_SIZE + GEM_SWELL * near
		if is_next and near > 0.0:
			hud.draw_circle(spot, GEM_HALO * (0.6 + 0.4 * near), Color(tone, 0.28 * near))
		var along := Vector2.from_angle(at)
		var across := along.orthogonal()
		var diamond := PackedVector2Array([spot + along * gem, spot + across * gem * 0.7, spot - along * gem, spot - across * gem * 0.7, spot + along * gem])
		hud.draw_colored_polygon(diamond.slice(0, 4), Color(tone, solid))
		hud.draw_polyline(diamond, Color(1, 1, 0.92, 0.5 + 0.5 * near) if is_next else Color(0, 0, 0, 0.6), 1.6 if is_next else 1.2, true)
		var note := beat_note(beat)
		if note != "":
			var label_at := center + along * (radius + 26.0)
			var label_width: float = hud._font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			hud._text(label_at + Vector2(-label_width / 2.0 + along.x * label_width / 2.0, 5.0), note, 13, tone)
	_bursts.draw(hud, center, radius)
	hud._part("casting ring", Rect2(center, Vector2.ZERO).grow(radius + maxf(15.0, (RING_SHADE_WIDTH + 8.0) / 2.0)))
	# The bright point drawing the ring.
	var head := center + Vector2.from_angle(top + sweep) * radius
	hud.draw_circle(head, 7.0, Color(color, 0.35))
	hud.draw_circle(head, 4.0, Color.WHITE)
	if cast["surging"]:
		hud.draw_arc(center, radius + 15.0, 0.0, TAU, 72, Color(1.0, 0.8, 0.3, 0.6 + 0.3 * sin(Time.get_ticks_msec() / 70.0)), 2.5, true)
	var title: String = cast["name"]
	var title_at := Vector2(center.x - hud._font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2.0, center.y + radius + 38.0)
	hud._text(title_at, title, 16, Color(0.6, 0.95, 0.65) if cast["changed"] else hud.INK)
	hud._part("cast name", hud.text_rect(title_at, title, 16))
	_draw_keys(hud, Vector2(center.x, center.y + radius + 62.0))


## The words beside a beat's gem: a miss says why ("early", "late", "no scroll for water");
## a hit says nothing there, since the big words above the ring already say what it did.
static func beat_note(beat: Dictionary) -> String:
	return "" if beat["state"] == "hit" else String(beat["label"])


## RING_KEYS, centred under `top_middle`, the two lines on one dark backing.
func _draw_keys(hud: Control, top_middle: Vector2) -> void:
	var line_height := RING_KEYS_SIZE * 1.35
	var widest := 0.0
	for line in RING_KEYS:
		widest = maxf(widest, hud._font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, RING_KEYS_SIZE).x)
	var backing := Rect2(top_middle - Vector2(widest / 2.0 + hud.LABEL_PAD.x * 1.5, RING_KEYS_SIZE + hud.LABEL_PAD.y), Vector2(widest + hud.LABEL_PAD.x * 3.0, line_height * RING_KEYS.size() + hud.LABEL_PAD.y * 2.0 - 2.0))
	hud._box(backing)
	hud._part("ring keys", backing)
	for n in RING_KEYS.size():
		var width: float = hud._font.get_string_size(RING_KEYS[n], HORIZONTAL_ALIGNMENT_LEFT, -1, RING_KEYS_SIZE).x
		hud._text(Vector2(top_middle.x - width / 2.0, top_middle.y + n * line_height), RING_KEYS[n], RING_KEYS_SIZE, hud.INK if n == 0 else hud.MUTED)
