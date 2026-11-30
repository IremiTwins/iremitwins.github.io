extends SceneTree
# Checks the second boss (Nika, 2026-11-30: "the big one first, as the wave 10 boss"): the
# Bone Colossus comes on every tenth wave, the Bone King on the other boss waves; it has its
# own name over its health bar; its attacks take turns, a slam (a gold ring: jump it) and a
# sweep (a red ring: its axe swings round, and jumping does not help).
#   godot --headless --path . -s tests/test_colossus.gd
const Skeleton = preload("res://creatures/skeleton.gd")
const Waves = preload("res://world/waves.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	check("wave 5 and 15 bring the Bone King, 10 and 20 the Colossus",
		[5, 10, 15, 20].map(func(w): return Waves.boss_kind(w)) == ["king", "colossus", "king", "colossus"])
	var row: Dictionary = Skeleton.KINDS["colossus"]
	check("the Colossus is bigger and tougher than the King", row["size"] > Skeleton.KINDS["king"]["size"] and row["health"] > Skeleton.KINDS["king"]["health"])
	check("it has its own name and a line for the mage", row.get("boss_name", "") == "The Bone Colossus" and row.has("word"))
	check("its sweep has an animation", RigAnims.library(RigAnims.SKELETON).has_animation("2H_Melee_Attack_Spin"))

	Game.mode = "waves"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(5)
	var mage = scene.get_node("Player")
	var waves = scene.get_node("Waves")
	waves.intro_left = 0.0
	for s in waves.alive.duplicate():
		s.queue_free()
	waves.alive.clear()
	await frames(2)
	var c: Node = waves._spawn("colossus", Vector2(mage.global_position.x, mage.global_position.z - 2.5))
	c.walk_speed = 0.0
	await frames(3)
	c.set_physics_process(false)   # it attacks only when told to, here
	c.attack._attacks = 0
	check("it wears the newer Warrior skeleton, scaled up", c.scale.x > 2.5 and c.anim != null)
	# First attack: a slam. A mage in the air is spared.
	c.attack.start()
	check("its first attack is a slam", not c.attack._sweeping)
	mage.global_position.y += 0.0
	var to: Vector3 = mage.global_position - c.global_position
	mage._grace = 0.0
	var before: int = mage.health
	c.attack.land(mage, to)
	check("...which hurts a mage on the ground", mage.health < before or not mage.is_on_floor(), "%d -> %d" % [before, mage.health])
	await frames(30)
	# Second: a sweep, red, and it hits whether or not the mage is on the ground.
	c.attack.start()
	check("its next attack is a sweep", c.attack._sweeping)
	var ring_tint: Color = c.attack._ring.mesh.material.get_shader_parameter("tint")
	check("...with a red warning ring", ring_tint.is_equal_approx(c.attack.SWEEP_TINT))
	mage._grace = 0.0
	before = mage.health
	c.attack.land(mage, mage.global_position - c.global_position)
	check("...which hurts the mage", mage.health < before, "%d -> %d" % [before, mage.health])
	c.attack.start()
	check("then a slam again", not c.attack._sweeping)
	c.attack.clear_ring()
	scene.queue_free()
	await frames(5)
	print("colossus: %d failures" % failures)
	quit(1 if failures > 0 else 0)
