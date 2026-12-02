extends SceneTree
# Checks that hits land visibly on a skeleton: the hit flash (creatures/status.gd), the
# jolt, and the fall into scattered bones (creatures/bone_burst.gd).
#   godot --headless --path . -s tests/test_hits.gd
const Skeleton = preload("res://creatures/skeleton.gd")
const BoneBurst = preload("res://creatures/bone_burst.gd")
var failures := 0
var player: Node3D
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame
func overlays(s: Node) -> Array:
	return s.status._meshes.map(func(m): return m.material_overlay)
func bone_bursts() -> Array:
	return player.get_parent().get_children().filter(func(c): return c.get_script() == BoneBurst)
func nearest() -> Node3D:
	var all: Array = get_nodes_in_group("creature").filter(func(c): return c != player)
	all.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	return all[0]

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	player = get_first_node_in_group("player")
	var s: Node3D = nearest()
	check("a training skeleton is there to hit", s.get_script() == Skeleton)
	check("the tunable feel numbers are named constants", SkeletonLook.KNOCK_DISTANCE > 0.0 and Skeleton.CRUMBLE_DELAY > 0.0
		and Status.FLASH_TIME > 0.0 and Status.FLASH_COLOR.a > 0.0)

	# The flash.
	var home: Vector3 = s.visual.position
	s.status.hurt(1)
	await frames(1)
	check("a hit flashes the skeleton", s.status.flashing())
	check("...over every mesh of its model", overlays(s).all(func(o): return o == s.status._flash), str(overlays(s)))
	check("...and jolts the body back from the mage",
		s.visual.global_position.distance_to(player.global_position) > s.global_position.distance_to(player.global_position) + 0.02
		or (s.visual.position - home).length() > 0.02, str(s.visual.position - home))
	await create_timer(Status.FLASH_TIME + 0.15).timeout
	check("the flash fades away by itself", not s.status.flashing())
	check("...leaving no colour on a skeleton in no state", overlays(s).all(func(o): return o == null), str(overlays(s)))
	await create_timer(SkeletonLook.KNOCK_TIME + 0.1).timeout
	check("the body settles back where it was", (s.visual.position - home).length() < 0.01, str(s.visual.position - home))

	# A flash over a state gives the state's tint back afterwards.
	s.status.wet = 5.0
	await frames(2)
	check("a wet skeleton is tinted wet", overlays(s).all(func(o): return o == s.status._overlay))
	s.status.hurt(1)
	await frames(1)
	check("...a hit flashes over the wet tint", overlays(s).all(func(o): return o == s.status._flash))
	await create_timer(Status.FLASH_TIME + 0.15).timeout
	check("...and the wet tint comes back after", overlays(s).all(func(o): return o == s.status._overlay))
	s.status.clear()

	# The fall.
	s.respawn_delay = 3.5
	var before := bone_bursts().size()
	s._health_left = 1
	s.status.hurt(1)   # a small felling hit: a big one throws the bones further (run 269, tests/test_bone_fling.gd)
	await frames(2)
	check("a fallen skeleton keeps its body while it falls", s.visual.visible and bone_bursts().size() == before)
	await create_timer(Skeleton.CRUMBLE_DELAY + 0.1).timeout
	check("...then comes apart: the body is gone", not s.visual.visible)
	check("...and bones are scattered in its place", bone_bursts().size() == before + 1)
	if bone_bursts().size() > before:
		var bones: Node3D = bone_bursts()[-1]
		check("...where it fell", bones.global_position.distance_to(s.global_position) < 0.5)
		check("...drawn as one multimesh and a skull", bones._bones.multimesh.instance_count == BoneBurst.PIECES)
		await create_timer(1.2).timeout
		var lying: Array = bones._pieces.map(func(p): return p["pos"].y)
		check("the bones come to rest on the ground", bones._pieces.all(func(p): return p["resting"]), str(lying))
		check("...near where it fell, not flung away", bones._pieces.all(func(p): return Vector2(p["pos"].x, p["pos"].z).length() < 3.6))   # run 275: 3.0 failed now and then (a bone bounces on at random)
	await create_timer(BoneBurst.REST + BoneBurst.SINK_TIME + 1.0).timeout
	check("the bones sink away and are cleared", bone_bursts().size() == before)
	check("the training skeleton gets back up whole", s.visual.visible and s._health_left == s.health)

	# Damage that armour stops does not flash.
	var brute := s
	brute.armour = 5
	brute.status.hurt(1)
	await frames(1)
	check("a hit that bounces off armour does not flash", not brute.status.flashing())
	brute.armour = 0

	# A kind with headgear drops it among its bones (run 37); a plain skeleton has none.
	check("a plain skeleton wears nothing on its head", SkeletonLook.headgear(s.visual) == null)
	var hexer: Node3D = load("res://creatures/skeleton.tscn").instantiate()
	hexer.kind = "hexer"
	player.get_parent().add_child(hexer)
	hexer.global_position = player.global_position + Vector3(4, 0, -4)
	await frames(3)
	check("a hexer wears a hat", SkeletonLook.headgear(hexer.visual) != null and String(SkeletonLook.headgear(hexer.visual).name).ends_with("_Hat"))
	var count := bone_bursts().size()
	hexer.hurt(99)
	await create_timer(Skeleton.CRUMBLE_DELAY + 0.1).timeout
	var after := bone_bursts()
	check("...and its hat falls among its bones", after.size() == count + 1 and after[-1]._prop != null and after[-1]._prop.mesh != null)
	if after.size() == count + 1:
		await create_timer(2.0).timeout
		if is_instance_valid(after[-1]):
			var hat: Dictionary = after[-1]._pieces[-1]
			check("...and comes to rest near where it fell", hat["resting"] and Vector2(hat["pos"].x, hat["pos"].z).length() < 3.6, str(hat["pos"]))   # run 275: as the bones, 3.0 failed now and then

	# Kinds with their own look (run 44): embers and frost carry particles, a burster a core; a minion nothing.
	for kind_name in ["ember", "frost", "burster", "minion"]:
		var one: Node3D = load("res://creatures/skeleton.tscn").instantiate()
		one.kind = kind_name
		player.get_parent().add_child(one)
		one.global_position = player.global_position + Vector3(-6, 0, -6)
		await frames(2)
		var fx: Node = one.visual.get_node_or_null("KindFx")
		if kind_name == "minion":
			check("a minion has no kind effect", fx == null)
		else:
			check("a %s has its own look" % kind_name, fx != null and (fx is CPUParticles3D) == (kind_name != "burster"))
		# Run 209: an ember lights the ground under it (a flickering glow); run 219: a frost
		# skeleton a fainter cold one; no other kind does.
		var pool: Node3D = one.visual.get_node_or_null("KindPool")
		var glows: bool = kind_name in ["ember", "frost"]
		check("a %s lays %s glow on the ground" % [kind_name, "a" if glows else "no"], (pool != null) == glows)
		if kind_name == "frost" and pool != null:
			check("...a fainter one than an ember's", pool.material_override.get_shader_parameter("strength") < KindFx.POOL_STRENGTH)
		if pool != null and kind_name == "ember":
			var sizes := []
			for i in 6:
				sizes.append(pool.scale.x)
				await create_timer(0.08).timeout
			check("...that flickers, within POOL_FLICKER", sizes.any(func(x): return absf(x - sizes[0]) > 0.001) and sizes.all(func(x): return absf(x - 1.0) <= KindFx.POOL_FLICKER + 0.001), str(sizes))
			check("...flat on the ground, casting no shadow", pool.position.y < 0.2 and pool.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		one.queue_free()

	# Run 233: a stunned skeleton has sparks circling its head; not when it is not stunned.
	var dazed: Node3D = load("res://creatures/skeleton.tscn").instantiate()
	dazed.kind = "minion"
	player.get_parent().add_child(dazed)
	dazed.global_position = player.global_position + Vector3(-6, 0, 6)
	await frames(2)
	var stars: Node3D = dazed.get_children().filter(func(c): return c is StunStars).front() if dazed.get_children().any(func(c): return c is StunStars) else null
	check("a skeleton has stun sparks, hidden while it is not stunned", stars != null and not stars.visible)
	dazed.status.stun(2.0)
	await frames(2)
	check("...shown, circling, while it is stunned", stars != null and stars.visible and stars.get_child_count() == StunStars.COUNT)
	# Run 241: a frozen skeleton glints; not when it is not frozen.
	var glint: CPUParticles3D = dazed.get_children().filter(func(c): return c is FrostGlint).front() if dazed.get_children().any(func(c): return c is FrostGlint) else null
	check("a skeleton has frost glints, not glinting while it is not frozen", glint != null and not glint.emitting)
	dazed.status.freeze()
	await frames(2)
	check("...glinting while it is frozen", glint != null and glint.emitting)
	dazed.queue_free()
	print("DONE failures=", failures)
	quit(1 if failures > 0 else 0)
