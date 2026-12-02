extends Node3D
## The bones of a fallen skeleton: they fly apart, bounce once, lie on the ground a
## moment, then sink away. Made in code (no model), drawn as one MultiMesh of bones
## plus a skull, so a fall costs two draw calls for as long as it lasts.
##
##   var bones := BoneBurst.new(); bones.tint = ...; bones.size = ...
##   Elements.place(world, bones, feet)

const PIECES := 8           ## how many long bones fly off (the skull comes as well)
const SPREAD := 2.6         ## how fast they fly apart sideways, metres per second
const LIFT := 3.4           ## how fast they fly up
const GRAVITY := 14.0
const FLING_PER_HIT := 0.9  ## run 269: metres a second more, away from the hero, per point of the felling hit past 1
const FLING_MOST := 5.0     ## ...at most (a huge hit throws the bones well clear)
const BOUNCE := 0.3         ## how much of its fall speed a bone keeps when it bounces
const REST := 1.5           ## seconds the bones lie on the ground before they sink
const SINK_TIME := 0.7      ## seconds they take to sink out of sight
const BONE_COLOR := Color(0.92, 0.89, 0.8)
const DUST_COLOR := Color(0.72, 0.66, 0.55, 0.5)

var tint := Color.WHITE     ## the skeleton's colour; multiplies the bone colour
var size := 1.0             ## the skeleton's size
var prop_mesh: Mesh         ## something it wore on its head (a helmet, hat or hood), or null
var prop_material: Material
var prop_start := Transform3D.IDENTITY   ## where that was when it fell (world space)
var fling := Vector3.ZERO   ## a push carried into every bone (the felling hit's: `fling_for`), flat

var _bones: MultiMeshInstance3D
var _skull: MeshInstance3D
var _prop: MeshInstance3D   ## the headgear, if any: tumbles off and lands like the skull
var _prop_scale := Vector3.ONE
var _pieces: Array = []     ## {pos, vel, axis, spin, angle, length, resting, floor}
var _age := 0.0
var _landed_by := 0.0       ## when the last piece came to rest (seconds)


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(BONE_COLOR.r * minf(tint.r, 1.3), BONE_COLOR.g * minf(tint.g, 1.3), BONE_COLOR.b * minf(tint.b, 1.3))
	material.roughness = 0.8
	var bone := CapsuleMesh.new()
	bone.radius = 0.045 * size
	bone.height = 0.36 * size
	bone.radial_segments = 6
	bone.rings = 1
	bone.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = bone
	multimesh.instance_count = PIECES
	_bones = MultiMeshInstance3D.new()
	_bones.multimesh = multimesh
	add_child(_bones)
	var head := SphereMesh.new()
	head.radius = 0.13 * size
	head.height = 0.24 * size
	head.radial_segments = 8
	head.rings = 4
	head.material = material
	_skull = MeshInstance3D.new()
	_skull.mesh = head
	add_child(_skull)
	if prop_mesh != null:
		_prop = MeshInstance3D.new()
		_prop.mesh = prop_mesh
		_prop.material_override = prop_material
		add_child(_prop)
		_prop_scale = prop_start.basis.get_scale()
	var floor_y := global_position.y
	for i in PIECES + (2 if _prop != null else 1):   # then the skull, then the headgear
		var away := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * SPREAD * randf_range(0.4, 1.0)
		var start := Vector3(randf_range(-0.2, 0.2), randf_range(0.3, 1.2), randf_range(-0.2, 0.2)) * size
		if i == PIECES:
			start.y = 1.4 * size
		if i == PIECES + 1:   # the headgear starts where it was worn, and flies a little higher
			start = prop_start.origin - global_position
			away *= 0.8
		away += fling * randf_range(0.6, 1.0)
		_pieces.append({"pos": start, "vel": away + Vector3.UP * LIFT * randf_range(0.6, 1.0),
			"axis": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(),
			"spin": randf_range(6.0, 14.0), "angle": randf() * TAU, "length": randf_range(0.6, 1.2),
			"resting": false, "floor": _floor_under(start + away * 0.7, floor_y)})
	_dust()
	_place()


## The push a felling hit of `amount` carries into the bones, away from `from` (the hero) toward `at`.
static func fling_for(amount: int, from: Vector3, at: Vector3) -> Vector3:
	var away := Vector3(at.x - from.x, 0.0, at.z - from.z)
	if away.length() < 0.01 or amount <= 1:
		return Vector3.ZERO
	return away.normalized() * minf((amount - 1) * FLING_PER_HIT, FLING_MOST)


## The ground's height (relative to the burst) near where a bone will land.
func _floor_under(local: Vector3, floor_y: float) -> float:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return 0.0
	var ground = Elements.ground_below(player, global_position + Vector3(local.x, 1.0, local.z))
	if ground == null:
		return 0.0
	return clampf(ground.y - floor_y, -0.6, 0.6)


func _physics_process(delta: float) -> void:
	_age += delta
	var still := true
	for p in _pieces:
		if p["resting"]:
			continue
		still = false
		p["vel"].y -= GRAVITY * delta
		p["pos"] += p["vel"] * delta
		p["angle"] += p["spin"] * delta
		var lie: float = p["floor"] + 0.05 * size
		if p["pos"].y <= lie and p["vel"].y < 0.0:
			p["pos"].y = lie
			if -p["vel"].y > 2.0:   # one bounce, losing most of its speed
				p["vel"] = Vector3(p["vel"].x * 0.4, -p["vel"].y * BOUNCE, p["vel"].z * 0.4)
				p["spin"] *= 0.5
			else:
				p["resting"] = true
	if still and _landed_by == 0.0:
		_landed_by = _age
	if _landed_by > 0.0 and _age > _landed_by + REST:
		position.y -= delta * 0.4 * size / SINK_TIME
		if _age > _landed_by + REST + SINK_TIME:
			queue_free()
	_place()


func _place() -> void:
	for i in _pieces.size():
		var p: Dictionary = _pieces[i]
		var basis: Basis
		if p["resting"]:   # lying flat, pointing whichever way it was turned
			basis = Basis(Vector3.UP, p["angle"]) * Basis(Vector3.RIGHT, PI / 2.0)
		else:
			basis = Basis(p["axis"], p["angle"])
		if i < PIECES:
			_bones.multimesh.set_instance_transform(i, Transform3D(basis * Basis.from_scale(Vector3(1.0, p["length"], 1.0)), p["pos"]))
		elif i == PIECES:
			_skull.transform = Transform3D(Basis(p["axis"], p["angle"]), p["pos"])
		else:   # headgear lands upright-ish (a hat on its brim), spun round
			var tilt := Basis(p["axis"], p["angle"]) if not p["resting"] else Basis(Vector3.UP, p["angle"]) * Basis(Vector3.RIGHT, 0.35)
			_prop.transform = Transform3D(tilt.scaled(_prop_scale), p["pos"])


## A low puff of dust where it fell.
func _dust() -> void:
	var dust := CPUParticles3D.new()
	dust.amount = 14
	dust.lifetime = 0.9
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.lifetime_randomness = 0.4
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.4 * size
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.6
	dust.gravity = Vector3(0, -0.6, 0)
	dust.damping_min = 1.5
	dust.damping_max = 2.5
	var ball := SphereMesh.new()
	ball.radius = 0.16 * size
	ball.height = 0.32 * size
	ball.radial_segments = 6
	ball.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	ball.material = material
	dust.mesh = ball
	var fade := Gradient.new()
	fade.set_color(0, DUST_COLOR)
	fade.set_color(1, Color(DUST_COLOR.r, DUST_COLOR.g, DUST_COLOR.b, 0.0))
	dust.color_ramp = fade
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.5))
	swell.add_point(Vector2(1.0, 1.6))
	dust.scale_amount_curve = swell
	dust.position.y = 0.3 * size
	add_child(dust)
	dust.emitting = true
