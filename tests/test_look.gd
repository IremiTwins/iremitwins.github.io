extends SceneTree
# Checks the one look for every panel (ui/look.gd, loop/BOARD_PLAN.md slice F, run 158): the
# title, settings, grimoire, the cards and pause screens and the seal board take their colours
# and panels from Look, and no screen keeps a panel colour of its own.
#   godot --headless --path . -s tests/test_look.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

const SCREENS := ["ui/title.gd", "ui/settings_panel.gd", "ui/grimoire.gd", "ui/overlay.gd",
	"sigil/inscription.gd", "sigil/seal_card.gd", "sigil/seal_map.gd", "ui/hud.gd", "ui/hud_lesson.gd"]
## The panel fills and the full-screen dim these files each had before run 158.
const OLD_FILLS := ["Color(0.07, 0.08, 0.12", "Color(0.07, 0.08, 0.13", "Color(0.1, 0.12, 0.18", "Color(0.03, 0.04, 0.07",
	"Color(0.04, 0.05, 0.09", "Color(0.05, 0.06, 0.1", "Color(1.0, 0.85, 0.4"]   ## and the HUD's (run 159)

func _initialize() -> void:
	check("the title's colours are the look's", Title.GOLD == Look.GOLD and Title.EDGE == Look.EDGE and Title.CARD == Look.CARD and Title.INK == Look.INK)
	check("the settings' colours and heading are the look's", SettingsPanel.GOLD == Look.GOLD and SettingsPanel.CARD == Look.CARD and SettingsPanel.HEADING_SIZE == Look.HEADING_SIZE)
	var overlay = load("res://ui/overlay.gd").new()
	check("the cards and pause screens' colours are the look's", overlay.GOLD == Look.GOLD and overlay.INK == Look.INK and overlay.MUTED == Look.MUTED)
	overlay.free()
	check("the board's backdrop is the screens' dim, a little darker", Color(Look.DIM, 1.0) == Color(load("res://sigil/inscription.gd").BACKDROP, 1.0))
	check("the seal's card rests gold", Color(SealCard.EDGE, 1.0) == Color(Look.GOLD, 1.0))
	check("the map's title backing is the look's card", SealMap.PANEL == Look.CARD)
	check("the lesson panel is the look's card and edge, quieter", Color(HudLesson.LESSON_FILL, 1.0) == Color(Look.CARD, 1.0) and HudLesson.LESSON_FILL.a < Look.CARD.a
		and Color(HudLesson.LESSON_EDGE, 1.0) == Color(Look.EDGE, 1.0) and HudLesson.LESSON_EDGE.a < Look.EDGE.a)
	check("a lesson passed flares the look's gold", HudLesson.LESSON_PASS == Look.GOLD)
	for path in SCREENS:
		var text := FileAccess.get_file_as_string("res://" + path)
		var own := OLD_FILLS.filter(func(f): return text.contains(f))
		check("%s keeps no panel colour of its own" % path, own.is_empty(), str(own))
		check("%s draws with the look" % path, text.contains("Look."))
	check("the look keeps essences' colours out (they are Seal.COLORS)", not FileAccess.get_file_as_string("res://ui/look.gd").contains("COLORS :="))
	# The helpers: a panel is a shadow, a fill and an edge; lit, the edge is gold and thicker.
	var box := Rect2(10, 10, 100, 50)
	var drawn := Look.panel_rects(box)
	check("a panel draws a shadow, a fill and an edge", drawn.size() == 3, str(drawn.size()))
	check("...the shadow below it", drawn.size() == 3 and drawn[0][0].position.y == box.position.y + Look.SHADOW_DROP)
	check("...the edge at rest", drawn.size() == 3 and drawn[2][1] == Look.EDGE and drawn[2][3] == Look.EDGE_WIDTH and not drawn[2][2])
	drawn = Look.panel_rects(box, true)
	check("lit, the edge is gold and thicker", drawn.size() == 3 and drawn[2][1] == Look.GOLD and drawn[2][3] == Look.EDGE_LIT_WIDTH and drawn[1][1] == Look.CARD_LIT)
	check("a panel on a panel has no shadow", Look.panel_rects(box, false, Look.EDGE, false).size() == 2)
	quit(1 if failures > 0 else 0)
