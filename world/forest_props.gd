class_name ForestProps
extends RefCounted
## The places to find in the level (run 210, out of world/forest.gd): the mage's camp by the
## clearing, an old ring of stones in the woods, broken columns round the frozen ruins'
## clearing, and stumps and fallen logs here and there. Kenney's Nature Kit models (in
## res://nature/kenney, free to use for anything), each with a box to bump into; the ones
## used many times are drawn one MultiMesh per model (run 204: fewer draw calls).
## The level (`forest`) gives the ground, the random numbers and the places already taken.

const KENNEY := "res://nature/kenney/%s.glb"
const CAMP := Vector2(-9.5, 8.5)    ## where the tent and campfire stand (x, z)
const RUIN := Vector2(-30.0, -24.0) ## where the ring of old stones stands

var forest: Node3D   ## the level being built (world/forest.gd)
var _many := {}      ## model -> places of the props drawn together (_prop with `many`)


func _init(level: Node3D) -> void:
	forest = level


## Stands every prop in the level, in the same order (and so from the same random numbers) as before.
func build() -> void:
	var props := StaticBody3D.new()
	props.name = "Props"
	props.collision_layer = 1 | 16
	forest.add_child(props)
	# The mage's camp.
	_prop(props, "tent_detailedOpen", CAMP + Vector2(-2.2, 1.6), 4.0, 2.2)
	_prop(props, "log_large", CAMP + Vector2(2.4, 0.4), 2.6, 1.3)
	_prop(props, "log_stack", CAMP + Vector2(-0.2, 3.4), 3.0, 0.4)
	_prop(props, "pot_large", CAMP + Vector2(0.9, -1.1), 1.6, 0.0, false)
	_prop(props, "sign", CAMP + Vector2(4.0, -3.4), 3.2, 2.5 + PI, false)
	_prop(props, "campfire_stones", CAMP, 2.6, 0.0, false)
	_prop(props, "campfire_logs", CAMP, 2.6, 0.0, false)
	forest._taken.append([CAMP, 5.0])
	Ambience.campfire(forest, forest.on_ground(CAMP.x, CAMP.y))
	# The old stones.
	for i in 7:
		var around := RUIN + Vector2.from_angle(i * TAU / 7.0) * 6.0
		_prop(props, ["statue_column", "statue_column", "statue_columnDamaged"][i % 3], around, 4.5, i * 0.9, true, true)
	_prop(props, "statue_obelisk", RUIN, 5.5, 0.4)
	_prop(props, "statue_head", RUIN + Vector2(11.0, 3.0), 4.0, 2.4)
	forest._taken.append([RUIN, 8.0])
	forest._taken.append([RUIN + Vector2(11.0, 3.0), 2.5])
	# In the frozen ruins, broken columns and stone rings stand round the clearing's edge (run 202).
	var ruins: Array = ["statue_column", "statue_columnDamaged", "statue_columnDamaged", "statue_ring"]
	for i in forest._biome.get("edge_ruins", 0):
		var at: Vector2 = Vector2.from_angle(i * TAU / forest._biome["edge_ruins"] + forest._rng.randf_range(-0.12, 0.12)) * forest._rng.randf_range(forest.CLEARING + 3.0, forest.CLEARING + 11.0)
		if not forest._free(at, 2.0):
			continue
		forest._taken.append([at, 1.5])
		_prop(props, ruins[i % ruins.size()], at, forest._rng.randf_range(3.6, 5.0), forest._rng.randf() * TAU, true, true)
	# Stumps and fallen logs here and there.
	for i in 26:
		var at: Vector2 = Vector2.from_angle(forest._rng.randf() * TAU) * forest._rng.randf_range(forest.CLEARING + 2.0, 55.0)
		if not forest._free(at, 1.5):
			continue
		forest._taken.append([at, 1.0])
		_prop(props, ["stump_old", "stump_round", "stump_roundDetailed", "log", "log_large"][forest._rng.randi() % 5], at, forest._rng.randf_range(2.6, 3.6), forest._rng.randf() * TAU, true, true)
	_draw_many(props)


## Stands one prop on the ground, with a box to bump into unless `solid` is off. With `many`,
## it is drawn with the others of its model as one MultiMesh (`_draw_many`, run 204: fewer draw calls).
func _prop(body: StaticBody3D, model: String, at: Vector2, size: float, turn: float, solid := true, many := false) -> void:
	var place: Transform3D = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), forest.on_ground(at.x, at.y) - Vector3.UP * 0.04)
	if many:
		if not _many.has(model):
			_many[model] = []
		_many[model].append(place)
	else:
		var prop: Node3D = load(KENNEY % model).instantiate()
		prop.transform = place
		body.add_child(prop)
	if not solid:
		return
	var box: AABB = forest._model(KENNEY % model).box
	var shape := BoxShape3D.new()
	shape.size = box.size * size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(Basis(Vector3.UP, turn), place.origin + Basis(Vector3.UP, turn) * (box.get_center() * size))
	body.add_child(collider)


## Draws the props gathered with `many`: one MultiMesh per model, with the model's own colours.
func _draw_many(body: StaticBody3D) -> void:
	for model in _many:
		var found: Dictionary = forest._model(KENNEY % model)
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = found.mesh
		copies.instance_count = _many[model].size()
		for i in _many[model].size():
			copies.set_instance_transform(i, _many[model][i] * found.offset)
		var node := MultiMeshInstance3D.new()
		node.name = "Many_" + model
		node.multimesh = copies
		body.add_child(node)
	_many.clear()
