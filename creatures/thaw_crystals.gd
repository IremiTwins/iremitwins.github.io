class_name ThawCrystals
extends MultiMeshInstance3D
## A frozen creature that thaws leaves a few small ice crystals on the ground where it stood
## (run 276): pale shards, leaning every which way, that shrink away over LIFE. One MultiMesh, so
## one draw call. Left by the frozen glint (creatures/frost_glint.gd) when the ice goes.

const COUNT := 9             ## crystals left
const SPREAD := 0.55         ## metres round the feet they lie within
const SIZE := 0.36           ## metres tall, the biggest
const LIFE := 3.0            ## seconds before they are gone
const COLOR := Color(0.8, 0.92, 1.0)

var _age := 0.0
var _places: Array[Transform3D] = []


## Crystals on the ground at `feet` (on `parent`, the level).
static func leave(parent: Node, feet: Vector3) -> ThawCrystals:
	var crystals := ThawCrystals.new()
	crystals.name = "ThawCrystals"
	Elements.place(parent, crystals, feet)   # placed before it enters the level, never at its centre
	return crystals


func _ready() -> void:
	var shard := PrismMesh.new()
	shard.size = Vector3(SIZE * 0.4, SIZE, SIZE * 0.4)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = COLOR
	ice.roughness = 0.15
	ice.metallic_specular = 0.9
	ice.emission_enabled = true   # a little light of its own, so it reads on dark ground and on snow
	ice.emission = COLOR
	ice.emission_energy_multiplier = 0.35
	shard.material = ice
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = shard
	multimesh.instance_count = COUNT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in COUNT:
		var at := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * SPREAD * sqrt(randf())
		var lean := Basis(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), randf_range(0.2, 0.9))
		var size := randf_range(0.5, 1.0)
		_places.append(Transform3D(lean.scaled(Vector3.ONE * size), at + Vector3.UP * SIZE * size * 0.35))
	_show(1.0)


## How big they are now, 1 to 0.
func _show(scale_now: float) -> void:
	for i in COUNT:
		var place := _places[i]
		multimesh.set_instance_transform(i, Transform3D(place.basis.scaled(Vector3.ONE * maxf(scale_now, 0.001)), place.origin * Vector3(1, scale_now, 1)))


func _process(delta: float) -> void:
	_age += delta
	var left := 1.0 - _age / LIFE
	if left <= 0.0:
		queue_free()
		return
	_show(minf(left * 3.0, 1.0))   # full size for most of their life, then they melt away
