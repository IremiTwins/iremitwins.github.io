class_name MageBeats
extends RefCounted
## The beats of a cast, split out of player/player.gd: while the cast bar fills, beats pass
## along it, and a key pressed on one changes the spell that is about to leave. The mage
## owns the cast itself (its time, length, recipe) and the tuning numbers (beat_window,
## perfect_refund, beat_surge, in the Inspector); this keeps the beats and what a press does.

## How many beats a cast gets, by its length: [up to this many seconds, where along the bar].
## Longer casts have more beats: more chances to change the spell on its way out.
const BEATS_BY_LENGTH := [
	[1.0, [0.55]],
	[1.8, [0.4, 0.75]],
	[INF, [0.3, 0.55, 0.8]],
]

## The beats of this cast: {"at": seconds, "state": "open" | "hit" | "missed", "label": text}.
## A new cast makes a new array (ui/ring_bursts.gd tells casts apart by that).
var list: Array = []
var flawless := false   ## every beat of this cast was hit: it is cast twice
var _mage: Node


func _init(mage: Node) -> void:
	_mage = mage


## A new cast of this many seconds: lays out its beats.
func start(length: float) -> void:
	list = []
	flawless = false
	for row in BEATS_BY_LENGTH:
		if length < row[0]:
			for share in row[1]:
				list.append({"at": length * share, "state": "open", "label": ""})
			return


## Each frame of a cast: a beat nobody pressed for simply goes by.
func pass_by(cast_time: float) -> void:
	for beat in list:
		if beat["state"] == "open" and cast_time > beat["at"] + _window():
			beat["state"] = "missed"


## A key pressed during a cast. If it lands on a beat, the spell changes:
##   "perfect"  (the cast button again) some mana back, and the rest of the cast goes twice as fast
##   "essence"  one more mark of that essence: bigger, or a blend if it is a second kind
##   "more"     two more bolts (or, for a spell that does not fly, one bolt: it flies)
##   "bigger"   one more mark of what it already holds
##   "self"     no bolts: it goes off around the mage
## Each beat takes one press. A press off the beat wastes the next beat, so
## mashing does not work. Doing nothing costs nothing.
func press(kind: String, value = null) -> void:
	var m := _mage
	if not m._casting or m._fired:
		return
	var beat: Dictionary = {}
	for candidate in list:
		if candidate["state"] == "open":
			beat = candidate
			break
	if beat.is_empty():
		return
	if absf(m._cast_time - beat["at"]) > _window():
		beat["state"] = "missed"
		beat["label"] = "early" if m._cast_time < beat["at"] else "late"
		Sound.ui(m, "ui_error", -10.0)
		return
	var result := change(kind, value)
	beat["state"] = "hit" if result[0] else "missed"
	beat["label"] = result[1]
	if not result[0]:
		Sound.ui(m, "ui_error", -10.0)
		return
	# A beat that lands is worth something every time: the change is free, the
	# surge fills, and the screen says so. Each one in a row rings higher.
	var hits := list.filter(func(b): return b["state"] == "hit").size()
	m.gain_surge(m.beat_surge)
	m.shaker.kick("beat")
	Sound.ui(m, "ui_seal", -3.0, 1.1 + 0.25 * hits)
	m._pop(result[1].to_upper() + "!", Color(1.0, 0.88, 0.4))
	# Every beat of a cast with two or more: the whole spell is cast a second time, for nothing.
	if list.size() >= 2 and hits == list.size():
		flawless = true
		m._pop("FLAWLESS!  CAST TWICE", Color(0.6, 1.0, 0.7))
		Sound.ui(m, "chime_lesson", -3.0, 1.3)


## Applies one change to the spell being cast. Returns [did it work, a word or two for the cast bar].
func change(kind: String, value) -> Array:
	var m := _mage
	var book: Spellbook = m.spellbook
	if kind == "perfect":
		if not book.unlimited and not m._surging:
			book.mana = minf(book.mana + m._cast_cost * m.perfect_refund, book.mana_max)
		# The spell is also one size bigger, if it can be.
		var bigger := CastChange.grown(m._cast_recipe)
		var grown: bool = bigger != m._cast_recipe
		if grown:
			m._cast_recipe = bigger
			m._cast_changed = true
		# Everything still to come happens in half the time.
		var now: float = m._cast_time
		for beat in list:
			if beat["at"] > now:
				beat["at"] = now + (beat["at"] - now) * 0.5
		m._cast_length = now + (m._cast_length - now) * 0.5
		m._cooldown = (m._cast_length - now) + m.cast_recovery
		return [true, "perfect, bigger" if grown else "perfect"]
	var result := CastChange.apply(m._cast_recipe, kind, value, book)
	if not result[0]:
		return [false, result[1]]
	# A change made on a beat costs nothing: hitting the beat is the price.
	m._cast_recipe = result[2]
	m._cast_changed = true
	return [true, result[1]]


## How close to a beat a press must be (seconds either side), with any boon that eases it.
func _window() -> float:
	return _mage.beat_window * _mage.spellbook.beat_ease
