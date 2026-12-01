extends SceneTree
# Checks the Knight's shield bash (run 211, player/knight.gd): with the shield up, a left click
# thrusts it out instead of swinging the sword; what is in front is stunned for BASH_STUN, hurt a
# little and shoved back, what is behind is not; the shield is down during the bash and up again
# after it while right click is still held; and the next bash waits BASH_REST.
#   godot --headless --path . -s tests/test_shield_bash.gd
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
	check("the bash has an animation", RigAnims.library(RigAnims.KNIGHT).has_animation("Shield_Bash"))
	check("...and its own sound (run 227)", Sound.FILES.has("bash") and Sound.FILES["bash"].get_length() > 0.2)
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	var k: Knight = p.knight
	var skeletons: Array = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)
	var ahead: Vector3 = p.facing()
	var front = skeletons[0]
	var back = skeletons[1]
	for s in [front, back]:
		s.walk_speed = 0.0
		s.set_physics_process(false)
		s._health_left = 50
	front.global_position = p.global_position + ahead * 1.4
	back.global_position = p.global_position - ahead * 1.4
	k.shield_held = true
	await frames(3)
	check("the shield is up", k.blocking)
	check("a click with the shield up bashes", k.swing() and k.bashing and not k.swinging)
	check("...and the shield is down for it", not k.blocking)
	await create_timer(KnightShield.BASH_HIT_AT + 0.1, false).timeout
	var status = front.get_node("Status")
	check("what is in front is stunned", status.stunned > 0.0 and not status.can_move(), str(status.stunned))
	check("...hurt a little", front._health_left == 50 - KnightShield.BASH_DAMAGE, str(front._health_left))
	check("...what is behind is not", back._health_left == 50 and back.get_node("Status").stunned <= 0.0)
	check("no second bash while it rests", not k.swing())
	await create_timer(Knight.BASH_TIME, false).timeout
	await frames(2)
	check("after the bash the shield is up again (right click still held)", k.blocking and not k.bashing)
	check("...and still no bash before BASH_REST", not k.swing())
	await create_timer(Knight.BASH_REST, false).timeout
	check("after the rest it bashes again", k.swing())
	await create_timer(Knight.BASH_TIME + 0.1, false).timeout
	k.shield_held = false
	await frames(3)
	check("with the shield down a click swings the sword", k.swing() and k.swinging and not k.bashing)
	check("the key sheet lists the bash", HudKeys.SHEET.any(func(r): return "bash" in r[1]))
	Settings.hero = "mage"
	scene.queue_free()
	await frames(5)
	print("shield_bash: %d failures" % failures)
	quit(1 if failures > 0 else 0)
