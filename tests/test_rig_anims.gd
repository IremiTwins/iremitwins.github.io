extends SceneTree
# Checks the move to the newer KayKit models (loop/CHARACTERS_PLAN.md): a plain skeleton wears
# the Skeletons 1.1 minion, which has no animations of its own, and gets every animation the
# game plays under the game's own names from the shared files (characters/rig_anims.gd), each
# as long as before; the library is built once and shared.
#   godot --headless --path . -s tests/test_rig_anims.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	var lib := RigAnims.library(RigAnims.SKELETON)
	var missing: Array = RigAnims.SKELETON.keys().filter(func(n): return not lib.has_animation(n))
	check("every skeleton animation the game plays is there", missing.is_empty(), str(missing))
	check("the library is built once and shared", RigAnims.library(RigAnims.SKELETON) == lib)
	check("rising out of the ground takes as long as before (the skeleton's stagger counts on it)",
		is_equal_approx(lib.get_animation("Spawn_Ground").length, 1.3))
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(20)
	var s = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)[0]
	var model: Node = s.get_node("Visual/Model")
	check("a plain skeleton wears the newer minion", model.scene_file_path.ends_with("skeleton11/Skeleton_Minion.glb"), model.scene_file_path)
	check("...with an animation player given to it", s.anim != null and s.anim.get_parent() == model and s.anim.has_animation("Walking_A"))
	check("...and it is moving", s.anim.is_playing(), s.anim.current_animation)
	scene.queue_free()
	await frames(5)
	print("rig_anims: %d failures" % failures)
	quit(1 if failures > 0 else 0)
