class_name SkeletonAttack
extends RefCounted
## A skeleton's attacks, split out of creatures/skeleton.gd: whether this kind would attack
## from where it stands, the wind-up (animation, a burster's blink, a slam's warning ring),
## and the attack landing (a swing, a hex, a summons, a burst, a slam). The skeleton keeps
## the timing (`_swing`) and its numbers (`damage`, `attack_reach`, `attack_windup`); a burster's
## blowing up is here too (`burst`, run 265).

var _body: Node
var _ring: MeshInstance3D   ## the warning ring of a slam in progress
var _sweeping := false      ## the attack winding up is a sweep, not a slam (a boss with both takes turns)
var _attacks := 0           ## how many attacks it has started (a boss with both: odd slam, even sweep)
## A sweep's warning: red, not the slam's orange-gold, so the two read apart at a glance.
const SWEEP_TINT := Color(0.95, 0.1, 0.15, 1.0)
const SWEEP_HOT := Color(1.0, 0.45, 0.45, 1.0)
const SLAM_RING := preload("res://creatures/slam_ring.gdshader")


func _init(body: Node) -> void:
	_body = body


## Whether this kind would start its attack with the mage this far away.
func may(distance: float) -> bool:
	var b := _body
	if b._traits.has("ranged"):
		return distance < 18.0
	if b._traits.has("calls"):
		var waves := b.get_tree().get_first_node_in_group("waves")
		return waves != null and waves.has_room()
	if b._traits.has("bursts"):
		return distance < 2.0
	return b.damage > 0 and distance < b.attack_reach


## The wind-up begins: the animation, and a burster's blink or a slam's ring.
func start() -> void:
	var b := _body
	b._swing = b.attack_windup
	EyeGlow.flare(b.visual, b.kind, b.attack_windup)   # the eyes brighten as it winds up (run 273)
	if b._traits.has("ranged"):
		b.anim.play("Spellcast_Shoot", 0.05, 1.3)
	elif b._traits.has("calls"):
		b.anim.play("Spellcast_Summon", 0.05)
	elif b._traits.has("bursts"):
		b.anim.play("Hit_B", 0.05)
		_flash_fuse()
	elif b._traits.has("slam"):
		_attacks += 1
		_sweeping = b._traits.has("sweep") and _attacks % 2 == 0   # a boss with both: slam, sweep, slam...
		if _sweeping:
			b.anim.play("2H_Melee_Attack_Spin", 0.05, 1.0)
			_show_ring(b._traits["sweep"], SWEEP_TINT, SWEEP_HOT)
		else:
			b.anim.play("2H_Melee_Attack_Chop", 0.05, 1.0)
			_show_ring(b._traits["slam"])
	else:
		b.anim.play("1H_Melee_Attack_Chop", 0.05, 1.6)


## The wind-up is over: the attack happens now.
func land(target: Node3D, to_target: Vector3) -> void:
	var b := _body
	if b._traits.has("ranged"):
		var hex = b.HEX.new()
		var from: Vector3 = b.global_position + Vector3.UP * 1.3 * b.scale.y
		hex.velocity = (target.global_position + Vector3.UP * 0.9 - from).normalized() * b.HEX_SPEED
		hex.damage = b.damage
		hex.kind = b.kind
		Elements.place(b.get_parent(), hex, from)
		Sound.at(b.get_parent(), "cast_bolt", from, -6.0, 0.7)
	elif b._traits.has("calls"):
		for i in int(b._traits["calls"]):
			var beside: Vector3 = b.global_position + Vector3(randf_range(-2.5, 2.5), 0.0, randf_range(-2.5, 2.5))
			b.get_tree().call_group("waves", "summon", "minion", beside)
		Sound.at(b.get_parent(), "earth", b.global_position, -4.0, 1.3)
	elif b._traits.has("bursts"):
		b.burst()
	elif _sweeping:
		# The axe swings round: everyone within its reach is hit, in the air or not.
		var sweep: float = b._traits["sweep"]
		clear_ring()
		Elements._show_burst(b.get_parent(), "wind", b.global_position + Vector3.UP * 1.0, sweep)
		if to_target.length() < sweep and target.has_method("hurt"):
			target.hurt(b.damage, b)
			target.apply_push(to_target.normalized() * 9.0 + Vector3.UP * 2.0)
	elif b._traits.has("slam"):
		var reach: float = b._traits["slam"]
		clear_ring()
		Elements._show_burst(b.get_parent(), "earth", b.global_position + Vector3.UP * 0.3, reach)
		# The shock runs along the ground: a mage in the air is spared.
		if to_target.length() < reach and target.is_on_floor() and target.has_method("hurt"):
			target.hurt(b.damage, b)
			target.apply_push(to_target.normalized() * 7.0 + Vector3.UP * 4.0)
	elif to_target.length() < b.attack_reach + 0.5 and target.has_method("hurt"):
		target.hurt(b.damage, b)


## A burster about to blow: it blinks bright.
func _flash_fuse() -> void:
	var b := _body
	var tween := b.create_tween().set_loops(4)
	tween.tween_property(b.visual, "scale", Vector3.ONE * 1.25, 0.1)
	tween.tween_property(b.visual, "scale", Vector3.ONE, 0.1)


## The slam's warning on the ground (creatures/slam_ring.gdshader): a solid edge at its reach,
## cracks glowing brighter and a fill spreading out to the edge as the slam comes.
func _show_ring(reach: float, tint := Color(), hot := Color()) -> void:
	var b := _body
	clear_ring()
	var material := ShaderMaterial.new()
	material.shader = SLAM_RING
	material.set_shader_parameter("seed", randf() * 10.0)
	if tint.a > 0.0:   # a sweep's red, else the shader's own slam colours
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("hot", hot)
	var square := PlaneMesh.new()
	square.size = Vector2.ONE * reach * 2.0 / b.scale.x   # the skeleton is scaled up, and the ring with it
	square.material = material
	_ring = MeshInstance3D.new()
	_ring.mesh = square
	_ring.position.y = 0.06
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(_ring)
	b.create_tween().tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, b.attack_windup)


func clear_ring() -> void:
	if _ring != null:
		_ring.queue_free()
		_ring = null


## A burster blows up (run 265, from creatures/skeleton.gd): hurts the mage and every creature
## close by, once, and falls if it was still standing.
func burst() -> void:
	var b := _body
	if b._burst_done:
		return
	b._burst_done = true
	var center: Vector3 = b.global_position + Vector3.UP * 0.6
	Elements._show_burst(b.get_parent(), "fire", center, b.BURST_RADIUS)
	for creature in b.get_tree().get_nodes_in_group("creature"):
		if creature == b or creature.global_position.distance_to(b.global_position) > b.BURST_RADIUS:
			continue
		if creature.is_in_group("player"):
			creature.hurt(b.damage, b)
		elif creature.get("status") != null:
			creature.status.hurt(3)
			creature.apply_push((creature.global_position - b.global_position).normalized() * 6.0 + Vector3.UP * 3.0)
	if not b._down:
		b._health_left = 0
		b._fall()
