class_name HudLesson
extends RefCounted
## The HUD's lesson panel, top right in the sandbox, split out of ui/hud.gd: the lesson's
## title, what to do, and its keys, on a quiet panel; when a lesson is passed, a gold flare
## spreads from it and the new title glows gold for a moment. The HUD calls update() each
## frame and draw() when it draws, passing itself for fonts and text.

const LESSON_WIDTH := 400.0   ## the lesson panel, top right
const LESSON_KEYS := "Q: open the board (the seal shows faintly)    T: hide lessons"
const LESSON_EDGE := Color(Look.EDGE, 0.3)   ## the lesson panel's edge: the game's edge (ui/look.gd), quiet, so the game stays in front
const LESSON_FILL := Color(Look.CARD, 0.72)  ## its fill: the game's card, see-through
const LESSON_TITLE := Color(0.72, 0.9, 0.72)       ## the lesson's title
const LESSON_PASS_TIME := 1.0   ## seconds a passed lesson's gold flare lasts round the panel
const LESSON_PASS := Look.GOLD

var _seen := -1        ## the lesson the panel showed last frame (-1 = none yet)
var _flash := 0.0      ## seconds of a passed lesson's flare left


## Each frame: notices a lesson passed (the one shown moved on) and runs the flare down.
func update(tutorial: Tutorial, delta: float) -> void:
	var lesson := tutorial.index() if tutorial != null and tutorial.running() else -1
	_flash = LESSON_PASS_TIME if lesson_passed(_seen, lesson) else maxf(_flash - delta, 0.0)
	_seen = lesson


## Top right: the lesson the mage is on. Draws the panel on `hud` (its fonts and text helpers), if a lesson is running.
func draw(hud: Control, tutorial: Tutorial) -> void:
	if tutorial == null or not tutorial.running():
		return
	var lesson := tutorial.current()
	var width := LESSON_WIDTH
	var box := Rect2(hud.size.x - width - 16.0, 12.0, width, 104.0)
	hud.draw_rect(box, LESSON_FILL)
	hud.draw_rect(box, LESSON_EDGE, false, 1.0)
	hud._part("lesson", box)
	# Just passed one: a gold flare spreads from the panel and fades, and the title glows gold.
	var t := 1.0 - _flash / LESSON_PASS_TIME
	if _flash > 0.0:
		hud.draw_rect(box.grow(2.0 + 10.0 * t), Color(LESSON_PASS, 1.0 - t), false, 3.0 * (1.0 - t) + 1.0)
	var at := box.position + Vector2(12.0, 22.0)
	var title_colour := LESSON_TITLE.lerp(LESSON_PASS, 1.0 - t) if _flash > 0.0 else LESSON_TITLE
	hud._text(at, "Lesson %d of %d: %s" % [tutorial.index() + 1, Tutorial.LESSONS.size(), lesson["title"]], 16, title_colour, width - 24.0)
	var instruction := tutorial.instruction()
	if hud._font.get_multiline_string_size(instruction, HORIZONTAL_ALIGNMENT_LEFT, width - 24.0, 13).y > hud._font.get_multiline_string_size(instruction, HORIZONTAL_ALIGNMENT_LEFT, width - 24.0, 13, 3).y + 1.0:
		hud.clipped.append(instruction)   # more than its three lines
	hud.draw_multiline_string(hud._font, at + Vector2(0, 20.0), instruction, HORIZONTAL_ALIGNMENT_LEFT, width - 24.0, 13, 3, hud.INK)
	hud._text(box.position + Vector2(12.0, box.size.y - 9.0), LESSON_KEYS, hud.LABEL_SIZE - 1, hud.MUTED, width - 24.0)


## Whether the lesson shown moved on to a later one (a pass), from `seen` last frame to `now`.
static func lesson_passed(seen: int, now: int) -> bool:
	return seen >= 0 and now > seen
