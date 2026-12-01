class_name Tutorial
extends Node
## The lessons: ten small steps that teach the seal language by having the
## mage draw each idea once. A lesson is passed the moment a seal that shows
## its idea is sealed on the board.
##
## While a lesson is running the board shows the lesson's seal faintly to copy,
## whenever its circle is empty (X empties it). Progress is kept in the spellbook's notes, so it
## survives between sessions. T puts the lessons away or brings them back.

## Each lesson:
##   title   a few words          do    what to draw (ink)       place   what to click (pieces)
##   why     what that mark means
##   seal    an example that passes (drawn faintly on the board to trace)
const LESSONS := [
	{"title": "A circle with fire in it",
		"do": "Draw a circle. Inside it draw fire: a pointed hat, like ^",
		"place": "Click Fire on the left. That is the whole seal.",
		"why": "Every seal is a circle with an essence inside. With nothing else, it bursts around you.",
		"seal": {"fire": 1}},
	{"title": "A line out makes it fly",
		"do": "Circle, fire, then a straight line from inside the circle out through the top.",
		"place": "Fire, then click \"Line out\" on the right.",
		"why": "A line across the edge is a bolt. Up means where you look. More lines, more bolts.",
		"seal": {"fire": 1, "arrows": [0.0]}},
	{"title": "More marks, bigger burst",
		"do": "Draw the fire bolt again, but with two fire marks inside.",
		"place": "Fire twice, and a line out.",
		"why": "One mark is a small burst, two is wide, three is huge. Bigger costs more mana.",
		"seal": {"fire": 2, "arrows": [0.0]}},
	{"title": "Two essences blend",
		"do": "Circle, fire, and water (a wave, like ~). Add a line out.",
		"place": "Fire, then Water, and a line out.",
		"why": "Two different essences become a new element. Fire and water make steam. There are 15 blends to find.",
		"seal": {"fire": 1, "water": 1, "arrows": [0.0]}},
	{"title": "A ring inside makes it wait",
		"do": "Circle, a second smaller circle inside it, and frost (a v) in the middle.",
		"place": "Frost, then click \"Ring inside\".",
		"why": "A ward lies on the ground and goes off under the first three creatures to step in.",
		"seal": {"frost": 1, "ward": true}},
	{"title": "A line right through makes a row",
		"do": "Circle, earth (an M) inside, then one long line from outside, through the circle, and out the other side.",
		"place": "Earth, then click \"Line through\".",
		"why": "The burst is repeated five times along the line: a wall, a strip, a path.",
		"seal": {"earth": 1, "rows": [90.0], "arrows": [0.0]}},
	{"title": "Dots make it repeat",
		"do": "Circle, lightning (a zigzag) inside, two short taps for dots, and a line out.",
		"place": "Lightning, a line out, then click \"Dot\" twice.",
		"why": "Each dot is one more pulse in the same place, a beat apart.",
		"seal": {"lightning": 1, "dots": 2, "arrows": [0.0]}},
	{"title": "A small loop makes it seek",
		"do": "Circle, wind (a line with a curl in it) inside, and a tiny loop next to it.",
		"place": "Wind, then click \"Eye\".",
		"why": "An eye. The spell finds the nearest creature by itself.",
		"seal": {"wind": 1, "eye": true}},
	{"title": "Chain another seal",
		"do": "Circle, water, a line out. Then point inside the circle and press the number of another slot.",
		"place": "Water, a line out, then pick another slot's number next to \"Chain a slot\".",
		"why": "That slot's seal goes off from wherever this one does. Chains can run three deep.",
		"seal": {"water": 1, "arrows": [0.0], "tokens": [0]}},
	{"title": "Stamps: when and where",
		"do": "Circle and fire, then click Delay in the row of stamps under the behaviours (they are clicked on, not drawn).",
		"place": "Fire, then click Delay in the row of stamps under the behaviours.",
		"why": "Stamps change when or where a spell happens. Delay holds it a beat: cast it, step back, watch the ring close.",
		"seal": {"fire": 1, "delay": true}},
]

## The Knight's own lessons (run 167): it has no seals to draw, so each is passed by doing it once
## (Knight calls did() with the lesson's id). Kept in the spellbook's note "knight_lesson".
const KNIGHT_LESSONS := [
	{"id": "combo", "title": "Three swings make a combo",
		"do": "Left click three times in a row, quickly. The third swing hits hardest."},
	{"id": "block", "title": "Hold the shield up",
		"do": "Hold the right mouse button. Hits and hexes from in front do nothing; you walk slowly behind it."},
	{"id": "charge", "title": "A seal on the sword",
		"do": "Press E: the chosen seal's element goes on the sword for three swings. Then swing."},
	{"id": "dash", "title": "Dash, shield first",
		"do": "Tap Shift: the Knight dashes behind the shield and bowls over whatever it meets."},
	# Run 226: last, so a save's place in the lessons still means the same one.
	{"id": "bash", "title": "Shield bash",
		"do": "Hold the right mouse button, then left click: the shield thrusts out and stuns what is in front."},
]
const KEYS := "Q: open the board (the seal shows faintly)    T: hide lessons"   ## the lesson panel's last line
const KNIGHT_KEYS := "T: hide lessons"

var book: Spellbook


func _ready() -> void:
	add_to_group("tutorial")


## Whether the hero is the Knight, who has lessons of its own.
static func knight() -> bool:
	return Settings.hero == "knight"


## The lessons for the hero being played.
func lessons() -> Array:
	return KNIGHT_LESSONS if knight() else LESSONS


## The note that keeps how far through them the hero is.
func _note() -> String:
	return "knight_lesson" if knight() else "lesson"


## The lesson panel's line of keys.
func keys() -> String:
	return KNIGHT_KEYS if knight() else KEYS


## The number of the lesson the hero is on, counting from 0 (lessons().size() once they are all done).
func index() -> int:
	return clampi(book.notes[_note()], 0, lessons().size()) if book != null else 0


## The lesson the board shows (-1: none; the Knight's lessons are not about seals).
func board_lesson() -> int:
	return index() if running() and not knight() else -1


func finished() -> bool:
	return index() >= lessons().size()


## True while there is a lesson to show.
func running() -> bool:
	return book != null and not finished() and not book.notes["lessons_hidden"]


func current() -> Dictionary:
	return lessons()[index()]


## What the current lesson asks for, in terms of the way the mage makes seals.
func instruction() -> String:
	if knight():
		return current()["do"]
	return current()["place" if book.notes.get("board", "pieces") == "pieces" else "do"]


## The seal to trace for the current lesson, as a recipe. `slot` is the slot being drawn in.
func example(slot: int) -> Dictionary:
	var recipe := Seal.recipe(current()["seal"].duplicate(true))
	if not recipe["tokens"].is_empty():
		recipe["tokens"] = [(slot + 1) % Spellbook.SLOT_COUNT]   # chain some slot other than this one
	return recipe


## Does this recipe show the idea of lesson number `lesson`?
static func passes(lesson: int, recipe) -> bool:
	if not Seal.is_complete(recipe):
		return false
	var marks := Seal.essence_count(recipe)
	match lesson:
		0: return marks > 0 and recipe["arrows"].is_empty() and not recipe["ward"]
		1: return marks > 0 and not recipe["arrows"].is_empty()
		2: return marks >= 2 and Seal.essences_of(recipe).size() == 1
		3: return Seal.essences_of(recipe).size() == 2
		4: return marks > 0 and recipe["ward"]
		5: return marks > 0 and not recipe["rows"].is_empty()
		6: return marks > 0 and recipe["dots"] > 0
		7: return marks > 0 and recipe["eye"]
		8: return not recipe["tokens"].is_empty()
		9: return marks > 0 and Seal.TRAITS.keys().any(func(stamp): return recipe[stamp])
	return false


## Call when a seal has been sealed on the board. Returns what to tell the
## mage ("" if the seal did not pass the lesson, or no lesson is running).
func seal_drawn(recipe) -> String:
	if knight() or not running() or not passes(index(), recipe):
		return ""
	book.set_note("lesson", index() + 1)
	if finished():
		return "That was the last lesson. Left click to cast it. Now mix the ideas: the board shows what any seal will do."
	return "Lesson %d done. Left click to cast it. Press Q for the next: %s." % [index(), current()["title"].to_lower()]


## The Knight did `action` ("combo", "block", "charge", "dash"). Returns what to tell it ("" if
## that is not the lesson it is on).
func did(action: String) -> String:
	if not knight() or not running() or current()["id"] != action:
		return ""
	book.set_note(_note(), index() + 1)
	if finished():
		return "That was the Knight's last lesson. Now take the sword to the waves (F1, then 1)."
	return "Lesson %d done. Next: %s." % [index(), current()["title"].to_lower()]


## T: put the lessons away, bring them back, or (once finished) start them again.
## Returns what to tell the mage.
func toggle() -> String:
	if finished():
		book.set_note(_note(), 0)
		book.set_note("lessons_hidden", false)
		return "Lessons started again from the first."
	book.set_note("lessons_hidden", not book.notes["lessons_hidden"])
	return "Lessons put away. Press T to bring them back." if book.notes["lessons_hidden"] else "Lessons are back."
