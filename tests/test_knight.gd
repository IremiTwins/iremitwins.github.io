extends SceneTree
# Checks the Knight, first slice (player/knight.gd): with Settings.hero "knight" the player is
# the Adventurers 2.0 Knight with sword and shield, moving with the shared animations; a left
# click swings the sword instead of casting, three swings make a combo, the third hardest, and
# a swing hits what is in front within reach, not what is behind.
#   godot --headless --path . -s tests/test_knight.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Settings.hero = "knight"
	check("every swing of the combo has an animation", Knight.SWINGS.all(func(n): return RigAnims.library(RigAnims.KNIGHT).has_animation(n)))
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	check("the player is the Knight", p.knight != null and p.get_node("Visual/Mage").scene_file_path.ends_with("knight/Knight.glb"))
	check("...with a sword in the right hand and a shield on the left", p.staff_hand.name == "handslot_r" and p.staff_hand.get_child_count() > 0
		and p.get_node("Visual/Mage").find_child("handslot_l", true, false) != null)
	check("...and it moves (an animation playing)", p.anim.is_playing())
	# A skeleton just in front, and one behind.
	var skeletons: Array = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)
	var ahead: Vector3 = p.facing()
	var front = skeletons[0]
	var back = skeletons[1]
	for s in [front, back]:
		s.walk_speed = 0.0
		s.set_physics_process(false)
		s._health_left = 50
	front.global_position = p.global_position + ahead * 1.6
	back.global_position = p.global_position - ahead * 1.6
	var mana_before: float = p.spellbook.mana
	check("a click swings", p.knight.swing())
	check("...and casts nothing", not p._casting and is_equal_approx(p.spellbook.mana, mana_before))
	await create_timer(Knight.HIT_AT + 0.1, false).timeout
	check("the blade hits what is in front", front._health_left == 50 - Knight.DAMAGE[0], str(front._health_left))
	check("...not what is behind", back._health_left == 50, str(back._health_left))
	check("no second swing before the first is over", not p.knight.swing())
	await create_timer(Knight.SWING_TIME, false).timeout
	p.knight.swing()
	await create_timer(Knight.SWING_TIME + 0.05, false).timeout
	front._health_left = 50
	p.knight.swing()
	await create_timer(Knight.HIT_AT + 0.1, false).timeout
	check("the third swing of a combo hits hardest", front._health_left == 50 - Knight.DAMAGE[2], str(front._health_left))
	Settings.hero = "mage"
	scene.queue_free()
	await frames(5)
	print("knight: %d failures" % failures)
	quit(1 if failures > 0 else 0)
