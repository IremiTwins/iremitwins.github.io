class_name LandRing
extends RefCounted
## Landing from a jump or a fall raises a small ring of dust round the hero's feet (run 274):
## a pale ring spreading (the bursts' ring shader) and a low puff of the ground's own dust (the
## place's "rise" row), both wider the harder the landing.

const MIN_FALL := 4.0        ## metres a second of fall: softer landings raise nothing
const HARD_FALL := 12.0      ## ...at this or more, the widest ring
const REACH_MIN := 0.7       ## metres the ring spreads to, softest to hardest
const REACH_MAX := 1.5
const TIME := 0.45           ## seconds the ring takes
const BITS := 12             ## bits of dust in the puff
const RING := preload("res://spells/fx/ring.gdshader")


## How far the ring spreads for a landing at `fall` metres a second (0 when too soft).
static func reach_for(fall: float) -> float:
	if fall < MIN_FALL:
		return 0.0
	return lerpf(REACH_MIN, REACH_MAX, clampf(inverse_lerp(MIN_FALL, HARD_FALL, fall), 0.0, 1.0))


## A landing at `feet` after falling at `fall` metres a second. Returns the ring, or null.
static func land(parent: Node, feet: Vector3, fall: float) -> MeshInstance3D:
	var reach := reach_for(fall)
	if reach <= 0.0:
		return null
	var dust: Color = Biomes.now()["rise"]["dust"]
	var ring := MeshInstance3D.new()
	ring.name = "LandRing"
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * reach * 2.0
	ring.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = RING
	material.set_shader_parameter("tint", Color(dust.lightened(0.35), 0.8))
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = feet + Vector3.UP * 0.08
	var tween := ring.create_tween()
	tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(ring.queue_free)
	# A low puff of dust thrown out sideways all round.
	var puff := DustTrail.emitter(parent, reach * 0.3, BITS, 0.5, SphereMesh.new(), 0.16, dust, Vector3(0, -1.5, 0), reach * 1.2, reach * 2.2, 80.0)
	puff.name = "LandPuff"
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.global_position = feet + Vector3.UP * 0.1
	puff.emitting = true
	puff.get_tree().create_timer(0.9, false).timeout.connect(puff.queue_free)
	return ring
