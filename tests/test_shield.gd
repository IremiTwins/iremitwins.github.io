extends SceneTree
# Checks the shield skeleton (creatures/shield.gd, run 106): it carries a shield; a spell
# landing in front of it is blocked (no harm, no burning), but one landing behind it, beside
# it or on top of it gets through; a shove still moves it and drops its guard; lightning is
# never blocked; it comes in wave runs from wave 4 on.
#   godot --headless --path . -s tests/test_shield.gd
var failures := 0
var scene: Node
var mage: Node3D
var waves
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

## A shield skeleton standing 6 m from the mage, facing it, already up and still.
func shielder() -> Node:
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	await frames(2)
	var at: Vector3 = mage.global_position + Vector3(0, 0, -6)
	var s: Node = waves._spawn("shield", Vector2(at.x, at.z))
	s.walk_speed = 0.0
	s.global_position = Vector3(at.x, s.global_position.y, at.z)
	s._stagger = 0.0
	s.visual.rotation.y = PI    # its front (-Z of Visual) now points at the mage (+Z)
	await frames(2)
	s._stagger = 0.0
	return s

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "waves"
	scene = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	mage = scene.get_node("Player")
	waves = scene.get_node("Waves")
	waves.intro_left = 0.0
	waves.drop_chance = 0.0
	var s: Node = await shielder()
	check("a shield skeleton carries a shield", s.visual.has_node("Shield"))
	var toward_mage: Vector3 = (mage.global_position - s.global_position)
	toward_mage.y = 0.0
	toward_mage = toward_mage.normalized()
	var front: Vector3 = s.global_position + toward_mage * 1.8 + Vector3.UP * 0.3
	var behind: Vector3 = s.global_position - toward_mage * 1.8 + Vector3.UP * 0.3
	var side: Vector3 = s.global_position + toward_mage.cross(Vector3.UP) * 1.8 + Vector3.UP * 0.3
	check("its front is toward the mage (blocks() agrees)", SkeletonShield.blocks(s, front) and not SkeletonShield.blocks(s, behind))
	check("...a spell beside it gets through", not SkeletonShield.blocks(s, side))
	check("...one landing on it (from above) gets through", not SkeletonShield.blocks(s, s.global_position + toward_mage * 0.3))
	var status: Status = s.get_node("Status")
	var before: int = s.health
	Elements.infuse(mage, "fire", front, 2.0)
	await frames(2)
	check("fire in front of it is blocked: no harm, no burning", s.health == before and status.burning <= 0.0, "health %d of %d, burning %.1f" % [s.health, before, status.burning])
	s = await shielder()
	status = s.get_node("Status")
	before = s.health
	Elements.infuse(mage, "fire", s.global_position - (mage.global_position - s.global_position).normalized() * 1.8 + Vector3.UP * 0.3, 2.0)
	await frames(2)
	check("fire behind it gets through", s.health < before or status.burning > 0.0)
	# Run 127: a Comet brings its burst down from above, so even in front of it the shield does not help.
	s = await shielder()
	status = s.get_node("Status")
	before = s.health
	var ahead_of: Vector3 = s.global_position + (mage.global_position - s.global_position).normalized() * 1.8 + Vector3.UP * 0.3
	Elements.infuse(mage, "fire", ahead_of, 2.0, Vector3.FORWARD, false, true)
	await frames(2)
	check("fire in front of it, come down from above (Comet), gets through", s.health < before or status.burning > 0.0)
	s = await shielder()
	before = s.health
	Elements.infuse(mage, "lightning", s.global_position + (mage.global_position - s.global_position).normalized() * 1.8 + Vector3.UP * 0.3, 2.0)
	await frames(2)
	var zapped: Status = s.get_node("Status")
	check("lightning, from the sky, is never blocked: it is struck", s.health < before or zapped.stunned > 0.0, "health %d of %d, stunned %.1f" % [s.health, before, zapped.stunned])
	s = await shielder()
	var was: Vector3 = s.global_position
	Elements.infuse(mage, "wind", s.global_position + (mage.global_position - s.global_position).normalized() * 1.8 + Vector3.UP * 0.3, 2.5)
	await frames(6)
	check("wind in front still shoves it", s.global_position.distance_to(was) > 0.2 or s.velocity.length() > 0.5, str(s.global_position.distance_to(was)))
	check("...and while it staggers, its guard is down", s._stagger <= 0.0 or not SkeletonShield.blocks(s, s.global_position + (mage.global_position - s.global_position).normalized() * 1.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var early := 0
	var later := 0
	for i in 40:
		early += Waves.lineup(2, rng).count("shield")
		later += Waves.lineup(8, rng).count("shield")
	check("shield skeletons come from wave 4, not before", early == 0 and later > 0, "%d, %d" % [early, later])
	print("FAILURES: ", failures)
	quit(failures)
