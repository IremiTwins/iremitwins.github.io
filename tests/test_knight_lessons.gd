extends SceneTree
# Checks the Knight's own lessons (ui/tutorial.gd KNIGHT_LESSONS, run 167): playing the Knight in
# the sandbox shows them instead of the seal lessons, each is passed by doing it (a three-swing
# combo, the shield up, E charging the sword, a dash), in order, kept in their own note, and the
# board shows no seal lesson to the Knight. The mage's lessons are untouched.
#   godot --headless --path . -s tests/test_knight_lessons.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var was: String = Settings.hero
	Settings.hero = "knight"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var knight_player: Node = scene.get_node("Player")
	var tutorial: Tutorial = knight_player._tutorial()
	check("the Knight is shown its own lessons", tutorial.running() and tutorial.lessons() == Tutorial.KNIGHT_LESSONS and tutorial.current()["id"] == "combo")
	check("...its panel's keys say only T", tutorial.keys() == Tutorial.KNIGHT_KEYS and tutorial.instruction() == Tutorial.KNIGHT_LESSONS[0]["do"])
	check("...and the board shows it no seal lesson", tutorial.board_lesson() == -1)
	check("sealing a seal passes no Knight lesson", tutorial.seal_drawn(Seal.recipe({"fire": 1})) == "" and tutorial.index() == 0)
	check("doing the wrong thing passes nothing", tutorial.did("dash") == "" and tutorial.index() == 0)
	var k: Knight = knight_player.knight
	# A three-swing combo.
	for i in 3:
		k.swing()
		await create_timer(Knight.SWING_TIME + 0.05).timeout
	check("three swings in a row pass the first", tutorial.index() == 1, str(tutorial.index()))
	check("...kept in the Knight's own note", knight_player.spellbook.notes["knight_lesson"] == 1 and knight_player.spellbook.notes["lesson"] == 0)
	# The shield.
	k.shield_held = true
	await frames(3)
	k.shield_held = false
	check("raising the shield passes the second", tutorial.index() == 2, str(tutorial.index()))
	# The sword charged.
	check("charging the sword passes the third", k.charge() and tutorial.index() == 3, str(tutorial.index()))
	# A dash.
	k.dashed()
	check("a dash passes the fourth", tutorial.index() == 4 and not tutorial.finished(), str(tutorial.index()))
	# Run 226: the shield bash.
	await create_timer(Knight.BASH_REST).timeout
	k.shield_held = true
	await frames(3)
	check("a shield bash passes the last", k.swing() and k.bashing and tutorial.finished(), str(tutorial.index()))
	await create_timer(Knight.BASH_TIME + 0.1).timeout
	k.shield_held = false
	check("...and the panel goes", not tutorial.running())
	check("T starts the Knight's lessons again", tutorial.toggle() != "" and tutorial.index() == 0 and knight_player.spellbook.notes["lesson"] == 0)
	# The mage's lessons are as they were.
	Settings.hero = "mage"
	check("the mage still has the seal lessons", tutorial.lessons() == Tutorial.LESSONS and tutorial.current() == Tutorial.LESSONS[0] and tutorial.board_lesson() == 0)
	check("...and the Knight's actions pass none of them", tutorial.did("combo") == "" and tutorial.index() == 0)
	var font := ThemeDB.fallback_font
	var room := HudLesson.LESSON_WIDTH - 24.0
	var fits := true
	for i in Tutorial.KNIGHT_LESSONS.size():
		var lesson: Dictionary = Tutorial.KNIGHT_LESSONS[i]
		var title := "Lesson %d of %d: %s" % [i + 1, Tutorial.KNIGHT_LESSONS.size(), lesson["title"]]
		fits = fits and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= room
		fits = fits and font.get_multiline_string_size(lesson["do"], HORIZONTAL_ALIGNMENT_LEFT, room, 13).y <= font.get_multiline_string_size(lesson["do"], HORIZONTAL_ALIGNMENT_LEFT, room, 13, 3).y + 1.0
	check("every Knight lesson fits the lesson panel", fits)
	Settings.hero = was
	quit(1 if failures > 0 else 0)
