extends SceneTree
# Checks the skeletons' prints in snow (creatures/creature_prints.gd, run 262): only where the
# place's row says so; one shared trail on the level for every skeleton, fainter than the
# hero's and keeping COUNT prints; a print every EVERY metres walked on the ground; none when
# standing or slower than PACE.
#   godot --headless --path . -s tests/test_creature_prints.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	Biomes.current = "forest"
	check("no prints from skeletons in the forest", not CreaturePrints.here())
	Biomes.current = "frozen_ruins"
	Settings.arena = "frozen_ruins"
	check("in the ruins' snow, prints", CreaturePrints.here())
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(40)
	var skeletons := get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton and c.is_on_floor())
	check("(a skeleton standing on the ground to try)", not skeletons.is_empty(), str(skeletons.size()))
	if skeletons.is_empty():
		quit(1)
		return
	var bones: CharacterBody3D = skeletons[0]
	check("a skeleton knows it walks on snow", bones._prints)
	var world: Node = bones.get_parent()
	var trail := CreaturePrints.trail(world)
	check("one shared trail on the level", trail == CreaturePrints.trail(world) and world.find_children(CreaturePrints.NAME, "", false, false).size() == 1)
	check("...keeping COUNT prints, fainter than the hero's", trail.count == CreaturePrints.COUNT and trail.faint < 1.0
		and trail._look["strength"] < (Biomes.now()["prints"]["strength"] if Biomes.now().has("prints") else Footprints.STRENGTH))
	var before := trail.showing()
	bones.velocity = Vector3(0.1, 0, 0)
	for i in 60:
		CreaturePrints.step(bones, 0.05)
	check("slower than PACE, no prints", trail.showing() == before)
	bones.velocity = Vector3(2.0, 0, 0)
	for i in 20:   # 2 m in 0.05 s steps at 2 m/s
		CreaturePrints.step(bones, 0.05)
	var made := trail.showing() - before
	check("walking 2 m leaves about one print per EVERY", made >= int(2.0 / CreaturePrints.EVERY) and made <= int(2.0 / CreaturePrints.EVERY) + 1, "%d" % made)   # +1: what it had walked already
	var last: Transform3D = trail.place_of((trail._next - 1 + trail.count) % trail.count)
	check("...at its feet", Vector2(last.origin.x - bones.global_position.x, last.origin.z - bones.global_position.z).length() < 0.3)
	Biomes.current = "forest"
	Settings.arena = "forest"
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
