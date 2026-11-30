extends Node3D
## The training yard (main.tscn, F2 from the forest): flat, open ground for trying seals out.
## It shares the forest's sky, light and grade (world/atmosphere.gd on its WorldEnvironment)
## and gets a ring of the forest's trees and rocks round its edge here, so it looks like the
## same game, only cleared. The obstacles in the middle are in the scene.

const KAYKIT := "res://nature/kaykit/%s_Color1.gltf"
const TREE_MODELS := ["Tree_1_B", "Tree_2_C", "Tree_3_B", "Tree_4_B", "Tree_4_C", "Tree_Bare_1_C"]
const ROCK_MODELS := ["Rock_3_G", "Rock_3_K", "Rock_3_N", "Rock_1_J"]
const TREES := 26            ## round the edge
const ROCKS := 10
const RING_NEAR := 27.0      ## metres from the middle where the ring of trees starts
const RING_FAR := 37.0       ## ...and ends (the ground is 80 m across)
const SEED := 2611

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = SEED
	_ring("Trees", TREE_MODELS, TREES, 1.3, 1.9)
	_ring("Rocks", ROCK_MODELS, ROCKS, 0.8, 1.4)


## `count` copies of the models round the edge, between RING_NEAR and RING_FAR, spread
## evenly round with a little wander so it does not look planted.
func _ring(label: String, models: Array, count: int, smallest: float, biggest: float) -> void:
	var holder := Node3D.new()
	holder.name = label
	add_child(holder)
	for i in count:
		var angle := TAU * (i + _rng.randf_range(-0.35, 0.35)) / count
		var reach := _rng.randf_range(RING_NEAR, RING_FAR)
		var model: Node3D = load(KAYKIT % models[_rng.randi() % models.size()]).instantiate()
		model.position = Vector3(cos(angle) * reach, -0.1, sin(angle) * reach)
		model.rotation.y = _rng.randf() * TAU
		model.scale = Vector3.ONE * _rng.randf_range(smallest, biggest)
		holder.add_child(model)
