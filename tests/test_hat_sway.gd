extends SceneTree
# Checks the mage's hat sway (player/hat_sway.gd, run 253): the hat is hung from the head
# where the skin had it, it is upright standing still, leans back and swings side to side
# running, springs back on stopping, and the Knight has none.
#   godot --headless --path . -s tests/test_hat_sway.gd
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	Settings.hero = "mage"
	check("the tunables are named and small", HatSway.LEAN > 0.0 and HatSway.LEAN <= 12.0 and HatSway.FLUTTER > 0.0 and HatSway.FLUTTER <= HatSway.LEAN and HatSway.SPRING > 0.0)
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var player = get_first_node_in_group("player")
	var sway: HatSway = player.hat
	check("the mage's hat sways", sway != null and is_instance_valid(sway))
	if sway == null:
		quit(1)
		return
	var hat := sway.pivot.get_node_or_null(HatSway.HAT) as MeshInstance3D
	check("the hat hangs from the head, off the skin", hat != null and hat.skin == null and sway.pivot.get_parent() is BoneAttachment3D and sway.pivot.get_parent().bone_name == HatSway.HEAD)
	# Where the skin would put it: the head's pose times the head's bind pose.
	var skeleton: Skeleton3D = player.get_node("Visual/Mage").find_child("Skeleton3D", true, false)
	var model: MeshInstance3D = load("res://characters/mage2/Mage.glb").instantiate().find_child(HatSway.HAT, true, false)
	var bind := Transform3D.IDENTITY
	for i in model.skin.get_bind_count():
		if model.skin.get_bind_name(i) == HatSway.HEAD:
			bind = model.skin.get_bind_pose(i)
	var tip_local := Vector3(0.0, hat.mesh.get_aabb().end.y, 0.0)
	var skinned: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(HatSway.HEAD)) * bind * tip_local
	check("standing, the hat is where the skin had it", (hat.global_transform * tip_local).distance_to(skinned) < 0.03, "%.3f m" % (hat.global_transform * tip_local).distance_to(skinned))
	check("...and upright", absf(sway.lean) < 0.5 and absf(sway.flutter) < 0.5, "%.2f, %.2f" % [sway.lean, sway.flutter])
	# Run forwards.
	Input.action_press("move_forward"); Input.action_press("run")
	var most_side := 0.0
	var least_side := 0.0
	for i in 90:
		await frames(1)
		most_side = maxf(most_side, sway.flutter)
		least_side = minf(least_side, sway.flutter)
	check("running, the hat leans back", sway.lean > HatSway.LEAN * 0.6, "%.2f" % sway.lean)
	check("...no further than LEAN", sway.lean <= HatSway.LEAN + 0.01)
	check("...and its tip swings both ways", most_side > HatSway.FLUTTER * 0.3 and least_side < -HatSway.FLUTTER * 0.3, "%.2f / %.2f" % [least_side, most_side])
	var tip_back: Vector3 = hat.global_transform * tip_local
	var tip_up: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(HatSway.HEAD)) * bind * tip_local
	var facing: Vector3 = -player.visual.global_basis.z.normalized()   # the model faces its -z (MageMove turns it so)
	check("...back means behind the mage, not ahead", (tip_back - tip_up).dot(facing) < 0.0, str((tip_back - tip_up).dot(facing)))
	Input.action_release("move_forward"); Input.action_release("run")
	await frames(90)
	check("stopped, it springs upright again", absf(sway.lean) < 0.5 and absf(sway.flutter) < 0.5, "%.2f, %.2f" % [sway.lean, sway.flutter])
	scene.queue_free()
	await frames(2)
	# The Knight wears no hat.
	Settings.hero = "knight"
	var again: Node = load("res://forest.tscn").instantiate()
	root.add_child(again)
	await frames(20)
	var knight = get_first_node_in_group("player")
	check("the Knight has no hat to sway", knight.knight != null and knight.hat == null)
	Settings.hero = "mage"
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
