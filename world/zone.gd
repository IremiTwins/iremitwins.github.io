class_name Zone
extends Area3D
## A patch of ground that an element left behind and that keeps acting on
## whoever stands in it. What each kind does is in KINDS below.
##
## Zones are what later spells react with: frost turns a puddle to ice, fire
## turns it to steam, lightning runs through water, wind fans flames wider.
## Those reactions are decided in elements.gd, which calls become(), grow()
## and expire() here.

const TICK := 0.4   ## seconds between acting on the creatures inside
const MAX_RADIUS := 8.0

## Every kind of zone.
##   life      seconds it lasts
##   color     the patch on the ground
##   flecks    "" | "up" | "down": particles rising from it or falling onto it, and their colour
##   wet       creatures inside are kept wet        ignite   ...are kept burning
##   slide     ...slide as on ice                    mire     ...can barely walk
##   chill_every / hurt_every / zap_every   every this many ticks, chill / hurt (1) / shock them
##   scald     hurt each creature once, when it first comes in
##   look      how the patch is drawn (one of LOOKS; world/patch.gdshader says what each looks like)
const KINDS := {
	"puddle": {"look": "water", "life": 16.0, "color": Color(0.2, 0.45, 0.95, 0.5), "wet": true},
	"ice": {"look": "ice", "life": 14.0, "color": Color(0.8, 0.93, 1.0, 0.75), "slide": true},
	"flames": {"look": "fire", "life": 4.5, "color": Color(1.0, 0.42, 0.08, 0.4), "flecks": "up", "fleck_color": Color(1.0, 0.6, 0.2, 0.8), "ignite": true},
	"steam": {"look": "mist", "life": 6.0, "color": Color(0.95, 0.95, 1.0, 0.22), "flecks": "up", "fleck_color": Color(1, 1, 1, 0.35), "scald": true, "hurt_every": 5},
	"magma": {"look": "magma", "life": 9.0, "color": Color(1.0, 0.3, 0.05, 0.85), "flecks": "up", "fleck_color": Color(1.0, 0.75, 0.2, 0.9), "ignite": true, "mire": true, "hurt_every": 3},
	"rain": {"look": "rain", "life": 10.0, "color": Color(0.22, 0.38, 0.78, 0.45), "flecks": "down", "fleck_color": Color(0.5, 0.7, 1.0, 0.7), "wet": true},
	"stormpool": {"look": "charged", "life": 5.0, "color": Color(0.35, 0.5, 1.0, 0.6), "flecks": "up", "fleck_color": Color(1.0, 0.95, 0.5, 0.9), "wet": true, "zap_every": 3},
	"mud": {"look": "mud", "life": 12.0, "color": Color(0.36, 0.25, 0.14, 0.9), "mire": true},
	"blizzard": {"look": "mist", "life": 7.0, "color": Color(0.85, 0.93, 1.0, 0.3), "flecks": "down", "fleck_color": Color(1, 1, 1, 0.85), "chill_every": 4},
}
## The looks world/patch.gdshader can draw, in the order of its `look` numbers.
const LOOKS := ["water", "rain", "charged", "ice", "fire", "magma", "mist", "mud"]
const PATCH_SIZE := 2.3   ## the patch's square, times the radius (its soft, wandering edge sits near the radius)

## Zones that lightning runs through to everyone standing in them.
const CONDUCTORS := ["puddle", "steam", "rain", "stormpool"]

var kind := "puddle"
var radius := 2.0
var life := 0.0

var _clock := 0.0
var _ticks := 0
var _scalded: Array = []      ## creatures this zone has already scalded
var _shape := CylinderShape3D.new()
var _disc := MeshInstance3D.new()
var _material := ShaderMaterial.new()   ## world/patch.gdshader: lifted so the ground never hides it
var _flecks := CPUParticles3D.new()


func _ready() -> void:
	add_to_group("zone")
	var collider := CollisionShape3D.new()
	collider.shape = _shape
	collider.position.y = 1.0
	add_child(collider)

	_material.shader = preload("res://world/patch.gdshader")
	_material.set_shader_parameter("seed", randf() * 10.0)
	_disc.mesh = PlaneMesh.new()
	_disc.mesh.material = _material
	_disc.position.y = 0.04
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_disc)

	var fleck := SphereMesh.new()
	fleck.radius = 0.12
	fleck.height = 0.24
	fleck.radial_segments = 6
	fleck.rings = 3
	var fleck_material := StandardMaterial3D.new()
	fleck_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fleck_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fleck_material.vertex_color_use_as_albedo = true
	fleck.material = fleck_material
	_flecks.mesh = fleck
	_flecks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_flecks.local_coords = true   # they belong to the patch, wherever it is
	_flecks.lifetime = 1.1
	_flecks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flecks.emitting = false
	add_child(_flecks)

	become(kind)
	# Lie along the slope rather than cutting into a hillside (16 = the level's own ground).
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.DOWN * 2.0, 16)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit["normal"].y > 0.5 and hit["normal"].y < 0.999:
		var up: Vector3 = hit["normal"]
		var side := up.cross(Vector3.FORWARD).normalized()
		_disc.basis = Basis(side, up, side.cross(up))
		_disc.position = up * 0.06


## Turns this zone into another kind, in place, and restarts its clock.
func become(new_kind: String) -> void:
	kind = new_kind
	life = KINDS[kind]["life"]
	_scalded.clear()
	_refresh_look()


## Makes the zone bigger (wind fanning flames) and restarts its clock.
func grow(factor: float) -> void:
	radius = minf(radius * factor, MAX_RADIUS)
	life = KINDS[kind]["life"]
	_refresh_look()


func expire() -> void:
	remove_from_group("zone")
	queue_free()


## The creatures standing in the zone right now.
func creatures() -> Array:
	return get_overlapping_bodies().filter(func(body): return body.is_in_group("creature"))


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		expire()
		return
	var rules: Dictionary = KINDS[kind]
	_material.set_shader_parameter("tint", Color(rules["color"], rules["color"].a * clampf(life / 1.5, 0.0, 1.0)))  # fade out at the end
	_clock += delta
	if _clock < TICK:
		return
	_clock = 0.0
	_ticks += 1
	var hurts := _every(rules, "hurt_every") or _every(rules, "zap_every")
	for creature in creatures():
		var status := creature.get_node_or_null("Status") as Status
		if status == null:
			if hurts or (rules.get("scald", false) and not creature in _scalded):   # the hero: immune unless world/self_harm.gd says otherwise
				if not creature in _scalded:
					_scalded.append(creature)
				SelfHarm.patch(creature)
			continue
		if rules.get("wet", false):
			status.soak()
		if rules.get("ignite", false):
			status.ignite()
		if rules.get("slide", false):
			status.on_ice = TICK * 2.0
		if rules.get("mire", false):
			status.mire(TICK * 2.0)
		status.hit_tint = rules.get("fleck_color", rules["color"])   # a hurt from it flashes its colour
		if rules.get("scald", false) and not creature in _scalded:
			_scalded.append(creature)
			status.hurt(1)
		if _every(rules, "chill_every"):
			status.chill()
		if _every(rules, "hurt_every"):
			status.hurt(1)
		if _every(rules, "zap_every"):
			status.stun(Status.STUN_TIME)
			status.hurt(1)


func _every(rules: Dictionary, key: String) -> bool:
	return rules.has(key) and _ticks % int(rules[key]) == 0


func _refresh_look() -> void:
	var rules: Dictionary = KINDS[kind]
	_shape.radius = radius
	_shape.height = 2.0
	_disc.mesh.size = Vector2.ONE * radius * PATCH_SIZE
	_material.set_shader_parameter("tint", rules["color"])
	_material.set_shader_parameter("look", LOOKS.find(rules["look"]))
	var flecks: String = rules.get("flecks", "")
	_flecks.emitting = flecks != ""
	_flecks.visible = flecks != ""
	if flecks == "":
		return
	_flecks.color = rules["fleck_color"]
	_flecks.amount = clampi(int(radius * radius * 5.0), 8, 90)
	if flecks == "up":
		_flecks.position.y = 0.2
		_flecks.emission_sphere_radius = radius * 0.8
		_flecks.direction = Vector3.UP
		_flecks.spread = 25.0
		_flecks.gravity = Vector3(0, 1.5, 0)
		_flecks.initial_velocity_min = 0.6
		_flecks.initial_velocity_max = 1.6
		_flecks.scale_amount_min = 0.6 if kind != "steam" else 1.5
		_flecks.scale_amount_max = 1.4 if kind != "steam" else 3.5
	else:
		_flecks.position.y = 3.2
		_flecks.emission_sphere_radius = radius * 0.9
		_flecks.direction = Vector3.DOWN
		_flecks.spread = 8.0
		_flecks.gravity = Vector3(0, -9.0, 0)
		_flecks.initial_velocity_min = 2.0
		_flecks.initial_velocity_max = 4.0
		_flecks.scale_amount_min = 0.3
		_flecks.scale_amount_max = 0.6
