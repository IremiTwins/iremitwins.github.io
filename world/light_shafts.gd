class_name LightShafts
extends MultiMeshInstance3D
## Shafts of sunlight falling through gaps in the trees around the clearing: long, soft,
## slanted the way the sun shines, shimmering slowly. All of them are one draw call (a
## MultiMesh of crossed cards). The look is in world/light_shafts.gdshader.

const COUNT := 9              ## how many shafts
const NEAREST := 15.0         ## metres from the middle: just outside the clearing...
const FURTHEST := 32.0        ## ...out to here, among the trees
const LENGTH := 14.0          ## metres from the canopy to the ground
const WIDTH := 1.6
const STRENGTH := 0.35        ## how strong they are (0 hides them)
const SEED := 4417

var sun_direction := Vector3(-0.557, -0.5, -0.663)   ## where the sunlight goes (the Sun's -Z)


## Builds the shafts on `ground` (something with on_ground(x, z), the forest).
func build(ground: Node) -> void:
	var card := QuadMesh.new()
	card.size = Vector2(WIDTH, LENGTH)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/light_shafts.gdshader")
	material.set_shader_parameter("strength", STRENGTH)
	card.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = card
	many.instance_count = COUNT * 2   # two crossed cards a shaft
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var down := sun_direction.normalized()
	for i in COUNT:
		var angle := TAU * i / COUNT + rng.randf_range(-0.25, 0.25)
		var reach := rng.randf_range(NEAREST, FURTHEST)
		var foot: Vector3 = ground.on_ground(cos(angle) * reach, sin(angle) * reach)
		var middle := foot - down * LENGTH * 0.5   # back up the beam from where it lands
		for k in 2:
			many.set_instance_transform(i * 2 + k, Transform3D(card_basis(down, k), middle))
	multimesh = many
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How card `k` (0 or 1, at right angles) of a shaft lies: its length up the beam toward the sun.
static func card_basis(down: Vector3, k: int) -> Basis:
	var side := down.cross(Vector3.UP).normalized()
	var across := side.rotated(down, k * PI / 2.0)
	return Basis(across, -down, across.cross(down).normalized())
