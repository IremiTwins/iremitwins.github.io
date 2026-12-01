extends Node3D
## Builds the forest level when the game starts: rolling ground, a clearing in
## the middle, and a few hundred trees, rocks, bushes and mushrooms scattered
## by a fixed random seed (so it is the same forest every time).
##
## The trees, bushes, grass and rocks are free models from KayKit's Forest Nature
## Pack; the camp and the old stones are from Kenney's Nature Kit (both in
## res://nature, both free to use for anything). The ground, mushrooms and
## flowers are made here in code. What grows here and how much, the ground's colours and
## the place's sound are one row in world/biomes.gd (run 177); the shape of the land is below.

const SIZE := 150.0          ## the ground is a square this many metres across
const STEP := 2.5            ## size of one ground square (smaller = smoother ground, slower)
const CLEARING := 15.0       ## flat, open ground within this distance of the middle
const HILL_HEIGHT := 3.2     ## how high the rolling ground goes
const RIM_START := 58.0      ## beyond this the ground climbs into a ring of hills that fences the level in
const GRASS_PART := 1.1   ## metres round the hero that grass leans away (run 173; world/model_foliage.gdshader `part`, 0 = never)
const SEED := 20261110
const MODEL_FOLIAGE := preload("res://world/model_foliage.gdshader")
const KAYKIT := "res://nature/kaykit/%s_Color1.gltf"
const KENNEY := "res://nature/kenney/%s.glb"
const CAMP := Vector2(-9.5, 8.5)    ## where the tent and campfire stand (x, z)
const RUIN := Vector2(-30.0, -24.0) ## where the ring of old stones stands

var _biome: Dictionary   ## what this level is built as (world/biomes.gd), chosen on the title (Settings.arena)
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _taken: Array = []       ## [Vector2 place, radius] of every tree and rock, so they do not overlap
var _models := {}            ## model files already opened, by path
var _many := {}              ## model -> places of the props drawn together (_prop with `many`)


func _ready() -> void:
	Settings.load_once()   # the saved place, before anything is built
	_biome = Biomes.now()
	_noise.seed = SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.022
	_rng.seed = SEED
	_make_ground()
	_add_props()
	_scatter_trees()
	_scatter_rocks()
	_scatter_models("Bush", _biome["bushes"], _biome["bush_count"], 0.7, 1.4, CLEARING * 0.8, 0.0, 0.04)
	_scatter("mushroom", _biome["mushroom_count"], ForestMeshes.mushroom(), 0.5, 1.1, 6.0)
	_scatter_models("Grass", _biome["grass"], _biome["grass_count"], 0.7, 1.3, 0.0, 52.0, 0.25)
	for petal in _biome["petals"]:
		_scatter("flower", _biome["flower_count"] / _biome["petals"].size(), ForestMeshes.flower(petal), 0.7, 1.3, 3.0, 50.0)
	Ambience.motes.call_deferred(get_tree())   # pollen round the mage (world/ambience.gd)
	Ambience.breath.call_deferred(get_tree())   # the hero's breath, where it is cold
	var shafts := LightShafts.new()   # sunlight through the trees (world/light_shafts.gd)
	add_child(shafts)
	shafts.build(self)
	Sound.loop(self, _biome["ambient"], -13.0)


## How high the ground is at a spot.
func height(x: float, z: float) -> float:
	var from_middle := Vector2(x, z).length()
	var rolling := _noise.get_noise_2d(x, z) * HILL_HEIGHT + _noise.get_noise_2d(x * 3.1 + 40.0, z * 3.1) * 0.5
	var rim := pow(maxf(from_middle - RIM_START, 0.0) / 14.0, 2.0) * 5.0
	return rolling * smoothstep(CLEARING, CLEARING * 2.3, from_middle) + rim


func on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


# --- Ground -----------------------------------------------------------------------

func _make_ground() -> void:
	var grass: Color = _biome["ground"][0]
	var dry: Color = _biome["ground"][1]
	var dirt: Color = _biome["ground"][2]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var count := int(SIZE / STEP)
	for ix in count:
		for iz in count:
			var x := -SIZE / 2.0 + ix * STEP
			var z := -SIZE / 2.0 + iz * STEP
			var corners := [on_ground(x, z), on_ground(x + STEP, z), on_ground(x + STEP, z + STEP), on_ground(x, z + STEP)]
			for triangle in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = corners[triangle[0]]
				var b: Vector3 = corners[triangle[1]]
				var c: Vector3 = corners[triangle[2]]
				var normal := (c - a).cross(b - a).normalized()
				# Each triangle gets one flat colour: worn earth in the clearing, grass elsewhere, bare on slopes.
				var middle := (a + b + c) / 3.0
				var patchy := _noise.get_noise_2d(middle.x * 4.0, middle.z * 4.0 + 90.0) * 0.5 + 0.5
				var color := grass.lerp(dry, patchy)
				var worn := 1.0 - smoothstep(CLEARING * 0.45, CLEARING * 1.1, Vector2(middle.x, middle.z).length() + patchy * 5.0)
				color = color.lerp(dirt, maxf(worn * 0.85, smoothstep(0.78, 0.6, normal.y)))
				color = color.darkened(_rng.randf() * 0.07)
				for corner in [a, b, c]:
					tool.set_normal(normal)
					tool.set_color(color)
					tool.add_vertex(corner)
					faces.append(corner)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.mesh.surface_set_material(0, material)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = 1 | 16   # 16 = things the camera must not pass through
	body.add_child(mesh)
	body.add_child(collider)
	add_child(body)


# --- Trees ------------------------------------------------------------------------

func _scatter_trees() -> void:
	var places: Array = []
	for model in _biome["trees"]:
		places.append([])
	var trunks := StaticBody3D.new()   # one body carries every trunk's collider
	trunks.name = "Trunks"
	trunks.collision_layer = 1 | 16   # 16: the camera stops at a trunk instead of passing into the tree
	add_child(trunks)
	var tries := 0
	var placed := 0
	while placed < _biome["tree_count"] and tries < _biome["tree_count"] * 30:
		tries += 1
		var at := Vector2(_rng.randf_range(-SIZE, SIZE), _rng.randf_range(-SIZE, SIZE)) * 0.48
		# Thin at the edge of the clearing, thick further out; none on the clearing or on the outer hills.
		if at.length() < CLEARING or at.length() > RIM_START + 12.0 or _rng.randf() > smoothstep(CLEARING, CLEARING * 2.0, at.length()) * 0.9 + 0.1:
			continue
		if not _free(at, 2.6):
			continue
		_taken.append([at, 1.2])
		var size := _rng.randf_range(1.25, 1.9)
		var where := on_ground(at.x, at.y) - Vector3.UP * 0.15
		var shade: Color = _biome["leaf_shades"][_rng.randi() % _biome["leaf_shades"].size()]
		places[_rng.randi() % _biome["trees"].size()].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), where),
			shade.darkened(_rng.randf() * 0.2)])
		var trunk := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.26 * size
		shape.height = 5.0
		trunk.shape = shape
		trunk.position = where + Vector3.UP * 2.5
		trunks.add_child(trunk)
		placed += 1
	for i in _biome["trees"].size():
		_add_models("Trees%d" % i, _biome["trees"][i], places[i], 0.03, 0.3)


# --- Rocks and small things -----------------------------------------------------------

func _scatter_rocks() -> void:
	var places: Array = []
	for model in _biome["rocks"]:
		places.append([])
	var bodies := StaticBody3D.new()
	bodies.name = "Rocks"
	bodies.collision_layer = 1 | 16
	add_child(bodies)
	var tries := 0
	var placed := 0
	while placed < _biome["rock_count"] and tries < _biome["rock_count"] * 30:
		tries += 1
		var at := Vector2(_rng.randf_range(-SIZE, SIZE), _rng.randf_range(-SIZE, SIZE)) * 0.45
		var which: int = _rng.randi() % _biome["rocks"].size()
		var model := _model(KAYKIT % _biome["rocks"][which])
		var size := _rng.randf_range(0.7, 1.3)
		var room: float = maxf(model.box.size.x, model.box.size.z) * size * 0.5
		if at.length() < CLEARING * 0.75 + room or not _free(at, room + 1.0):
			continue
		_taken.append([at, room])
		var where := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), on_ground(at.x, at.y) - Vector3.UP * 0.2 * size)
		places[which].append([where, Color.WHITE.darkened(_rng.randf() * 0.2)])
		var collider := CollisionShape3D.new()
		collider.shape = model.solid
		collider.transform = where * model.offset
		bodies.add_child(collider)
		placed += 1
	for i in _biome["rocks"].size():
		_add_models("RockShapes%d" % i, _biome["rocks"][i], places[i], 0.0, 0.0)


## Scatters copies of several downloaded models that need no collider (bushes, grass).
func _scatter_models(label: String, models: Array, count: int, smallest: float, biggest: float, keep_out: float, within: float, sway: float) -> void:
	var places: Array = []
	for model in models:
		places.append([])
	for i in count:
		var at := Vector2(_rng.randf_range(-SIZE, SIZE), _rng.randf_range(-SIZE, SIZE)) * 0.46
		if within > 0.0:
			at = Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * within
		if at.length() < keep_out:
			continue
		var size := _rng.randf_range(smallest, biggest)
		var tint: Color = _biome["grass_tint"] if label == "Grass" else Color.WHITE
		places[_rng.randi() % models.size()].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), on_ground(at.x, at.y) - Vector3.UP * 0.05),
			tint * Color.WHITE.darkened(_rng.randf() * 0.2)])
	for i in models.size():
		_add_models("%s%d" % [label, i], models[i], places[i], sway, 0.0)


# --- Places to find: a camp by the clearing and an old ring of stones in the woods -----

func _add_props() -> void:
	var props := StaticBody3D.new()
	props.name = "Props"
	props.collision_layer = 1 | 16
	add_child(props)
	# The mage's camp.
	_prop(props, "tent_detailedOpen", CAMP + Vector2(-2.2, 1.6), 4.0, 2.2)
	_prop(props, "log_large", CAMP + Vector2(2.4, 0.4), 2.6, 1.3)
	_prop(props, "log_stack", CAMP + Vector2(-0.2, 3.4), 3.0, 0.4)
	_prop(props, "pot_large", CAMP + Vector2(0.9, -1.1), 1.6, 0.0, false)
	_prop(props, "sign", CAMP + Vector2(4.0, -3.4), 3.2, 2.5 + PI, false)
	_prop(props, "campfire_stones", CAMP, 2.6, 0.0, false)
	_prop(props, "campfire_logs", CAMP, 2.6, 0.0, false)
	_taken.append([CAMP, 5.0])
	Ambience.campfire(self, on_ground(CAMP.x, CAMP.y))
	# The old stones.
	for i in 7:
		var around := RUIN + Vector2.from_angle(i * TAU / 7.0) * 6.0
		_prop(props, ["statue_column", "statue_column", "statue_columnDamaged"][i % 3], around, 4.5, i * 0.9, true, true)
	_prop(props, "statue_obelisk", RUIN, 5.5, 0.4)
	_prop(props, "statue_head", RUIN + Vector2(11.0, 3.0), 4.0, 2.4)
	_taken.append([RUIN, 8.0])
	_taken.append([RUIN + Vector2(11.0, 3.0), 2.5])
	# In the frozen ruins, broken columns and stone rings stand round the clearing's edge (run 202).
	var ruins: Array = ["statue_column", "statue_columnDamaged", "statue_columnDamaged", "statue_ring"]
	for i in _biome.get("edge_ruins", 0):
		var at := Vector2.from_angle(i * TAU / _biome["edge_ruins"] + _rng.randf_range(-0.12, 0.12)) * _rng.randf_range(CLEARING + 3.0, CLEARING + 11.0)
		if not _free(at, 2.0):
			continue
		_taken.append([at, 1.5])
		_prop(props, ruins[i % ruins.size()], at, _rng.randf_range(3.6, 5.0), _rng.randf() * TAU, true, true)
	# Stumps and fallen logs here and there.
	for i in 26:
		var at := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(CLEARING + 2.0, 55.0)
		if not _free(at, 1.5):
			continue
		_taken.append([at, 1.0])
		_prop(props, ["stump_old", "stump_round", "stump_roundDetailed", "log", "log_large"][_rng.randi() % 5], at, _rng.randf_range(2.6, 3.6), _rng.randf() * TAU, true, true)
	_draw_many(props)


## Stands one prop on the ground, with a box to bump into unless `solid` is off. With `many`,
## it is drawn with the others of its model as one MultiMesh (`_draw_many`, run 204: fewer draw calls).
func _prop(body: StaticBody3D, model: String, at: Vector2, size: float, turn: float, solid := true, many := false) -> void:
	var place := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), on_ground(at.x, at.y) - Vector3.UP * 0.04)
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
	var box: AABB = _model(KENNEY % model).box
	var shape := BoxShape3D.new()
	shape.size = box.size * size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(Basis(Vector3.UP, turn), place.origin + Basis(Vector3.UP, turn) * (box.get_center() * size))
	body.add_child(collider)


## Draws the props gathered with `many`: one MultiMesh per model, with the model's own colours.
func _draw_many(body: StaticBody3D) -> void:
	for model in _many:
		var found := _model(KENNEY % model)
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


## Scatters `count` copies of a small thing that needs no collider. With `within`, only that close to the middle.
func _scatter(label: String, count: int, mesh: ArrayMesh, smallest: float, biggest: float, keep_out: float, within := 0.0) -> void:
	var places: Array = []
	for i in count:
		var at := Vector2(_rng.randf_range(-SIZE, SIZE), _rng.randf_range(-SIZE, SIZE)) * 0.46
		if within > 0.0:
			at = Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * within
		if at.length() < keep_out:
			continue
		var size := _rng.randf_range(smallest, biggest)
		places.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), on_ground(at.x, at.y)), Color.WHITE.darkened(_rng.randf() * 0.25)])
	_add_multimesh("%s%d" % [label.capitalize(), get_child_count()], mesh, places)


# --- Helpers ----------------------------------------------------------------------------

func _free(at: Vector2, room: float) -> bool:
	for other in _taken:
		if at.distance_to(other[0]) < room + other[1]:
			return false
	return true


## Draws one mesh many times in a single go (cheap, even for hundreds).
func _add_multimesh(label: String, mesh: ArrayMesh, places: Array) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i][0])
		many.set_instance_color(i, places[i][1])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = many
	add_child(node)


## Opens a model file once and remembers its shape: {mesh, offset, box, solid}.
## `offset` is where the shape sits inside its file; `solid` is a rough shape to bump into.
func _model(path: String) -> Dictionary:
	if not _models.has(path):
		var scene: Node3D = load(path).instantiate()
		var part: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var offset := Transform3D.IDENTITY
		var node: Node3D = part
		while node != scene:
			offset = node.transform * offset
			node = node.get_parent()
		_models[path] = {"mesh": part.mesh, "offset": offset, "box": offset * part.mesh.get_aabb(), "solid": part.mesh.create_convex_shape(true, true)}
		scene.free()
	return _models[path]


## Draws many copies of one KayKit model, each with its own tint, swaying if `sway` is above zero.
func _add_models(label: String, model: String, places: Array, sway: float, stiff_part: float) -> void:
	if places.is_empty():
		return
	var found := _model(KAYKIT % model)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = found.mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i][0] * found.offset)
		many.set_instance_color(i, places[i][1])
	var material := ShaderMaterial.new()
	material.shader = MODEL_FOLIAGE
	material.set_shader_parameter("paint", (found.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	material.set_shader_parameter("sway", sway)
	material.set_shader_parameter("stiff_below", found.box.size.y * stiff_part)
	if label.begins_with("Grass"):   # grass leans away from the hero walking through it
		material.set_shader_parameter("part", GRASS_PART)
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = many
	node.material_override = material
	add_child(node)
