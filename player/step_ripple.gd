class_name StepRipple
extends RefCounted
## Walking or running through water on the ground (a puddle, rain or a storm pool: a "wet" patch,
## world/zone.gd) leaves a ring of ripples where each step lands (run 263): a pale ring spreading
## out and fading, drawn with the bursts' ring (spells/fx/ring.gdshader).

const REACH := 0.7           ## metres the ripple spreads to
const TIME := 0.7            ## seconds it takes
const TINT := Color(0.85, 0.93, 1.0, 0.75)
const LIFT := 0.1            ## metres above the feet, over the patch
const RING := preload("res://spells/fx/ring.gdshader")


## The wet patch under `point`, or null.
static func wet_at(tree: SceneTree, point: Vector3) -> Node3D:
	for zone in tree.get_nodes_in_group("zone"):
		if not Zone.KINDS.get(zone.kind, {}).get("wet", false):
			continue
		var flat := Vector2(point.x - zone.global_position.x, point.z - zone.global_position.z).length()
		if flat < zone.radius and absf(point.y - zone.global_position.y) < 1.5:
			return zone
	return null


## A step at `feet`: a ripple there if it is in water. Returns the ripple, or null.
static func step(parent: Node, feet: Vector3) -> MeshInstance3D:
	if wet_at(parent.get_tree(), feet) == null:
		return null
	var ring := MeshInstance3D.new()
	ring.name = "StepRipple"
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * REACH * 2.0
	ring.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = RING
	material.set_shader_parameter("tint", TINT)
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = feet + Vector3.UP * LIFT
	var tween := ring.create_tween()
	tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(ring.queue_free)
	return ring
