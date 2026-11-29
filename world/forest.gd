extends Node3D
## Builds the forest level when the game starts: rolling ground, a clearing in
## the middle, and a few hundred trees, rocks, bushes and mushrooms scattered
## by a fixed random seed (so it is the same forest every time).
##
## The trees, bushes, grass and rocks are free models from KayKit's Forest Nature
## Pack; the camp and the old stones are from Kenney's Nature Kit (both in
## res://nature, both free to use for anything). The ground, mushrooms and
## flowers are made here in code. To change the forest, change the lists and
## numbers below.

const SIZE := 150.0          ## the ground is a square this many metres across
const STEP := 2.5            ## size of one ground square (smaller = smoother ground, slower)
const CLEARING := 15.0       ## flat, open ground within this distance of the middle
const HILL_HEIGHT := 3.2     ## how high the rolling ground goes
const RIM_START := 58.0      ## beyond this the ground climbs into a ring of hills that fences the level in
const TREES := 300
const ROCKS := 45
const BUSHES := 110
const MUSHROOMS := 50
const GRASS := 2200
const FLOWERS := 260
const SEED := 20261110
const FOLIAGE := preload("res://world/foliage.gdshader")
const MODEL_FOLIAGE := preload("res://world/model_foliage.gdshader")
const KAYKIT := "res://nature/kaykit/%s_Color1.gltf"
const KENNEY := "res://nature/kenney/%s.glb"
## Which tree models grow here. A name listed twice grows twice as often.
const TREE_MODELS := ["Tree_1_B", "Tree_1_C", "Tree_2_C", "Tree_2_D", "Tree_2_E", "Tree_3_B", "Tree_3_C",
	"Tree_4_A", "Tree_4_B", "Tree_4_B", "Tree_4_C", "Tree_4_C", "Tree_Bare_1_C", "Tree_Bare_2_B"]
const ROCK_MODELS := ["Rock_3_G", "Rock_3_J", "Rock_3_K", "Rock_3_L", "Rock_3_N", "Rock_3_P", "Rock_3_R", "Rock_1_J", "Rock_1_N"]
const BUSH_MODELS := ["Bush_1_D", "Bush_1_F", "Bush_1_G", "Bush_2_E", "Bush_4_C", "Bush_4_E", "Bush_4_F", "Bush_3_B"]
const GRASS_MODELS := ["Grass_1_B", "Grass_1_B", "Grass_2_B", "Grass_2_B", "Grass_1_A", "Grass_2_A", "Grass_1_C"]   ## mostly the simple tufts: there are thousands
const CAMP := Vector2(-9.5, 8.5)    ## where the tent and campfire stand (x, z)
const RUIN := Vector2(-30.0, -24.0) ## where the ring of old stones stands
## Most trees are plain green; a few lean yellow, a few blue-green, one in a while is turning red.
const LEAF_SHADES := [Color(1, 1, 1), Color(1, 1, 1), Color(0.9, 0.95, 0.85), Color(1.15, 1.05, 0.7), Color(0.85, 1.0, 1.05), Color(1.3, 0.8, 0.55)]

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _taken: Array = []       ## [Vector2 place, radius] of every tree and rock, so they do not overlap
var _models := {}            ## model files already opened, by path
var _fire_light: OmniLight3D


func _ready() -> void:
	_noise.seed = SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.022
	_rng.seed = SEED
	_make_ground()
	_add_props()
	_scatter_trees()
	_scatter_rocks()
	_scatter_models("Bush", BUSH_MODELS, BUSHES, 0.7, 1.4, CLEARING * 0.8, 0.0, 0.04)
	_scatter("mushroom", MUSHROOMS, _mushroom_mesh(), 0.5, 1.1, 6.0)
	_scatter_models("Grass", GRASS_MODELS, GRASS, 0.7, 1.3, 0.0, 52.0, 0.25)
	for petal in [Color(0.95, 0.9, 0.4), Color(0.9, 0.5, 0.75), Color(0.95, 0.95, 1.0)]:
		_scatter("flower", FLOWERS / 3, _flower_mesh(petal), 0.7, 1.3, 3.0, 50.0)
	_add_motes.call_deferred()
	var shafts := LightShafts.new()   # sunlight through the trees (world/light_shafts.gd)
	add_child(shafts)
	shafts.build(self)
	Sound.loop(self, "ambient_forest", -13.0)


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
	var grass := Color(0.33, 0.56, 0.22)
	var dry := Color(0.5, 0.58, 0.24)
	var dirt := Color(0.42, 0.33, 0.22)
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
	for model in TREE_MODELS:
		places.append([])
	var trunks := StaticBody3D.new()   # one body carries every trunk's collider
	trunks.name = "Trunks"
	add_child(trunks)
	var tries := 0
	var placed := 0
	while placed < TREES and tries < TREES * 30:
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
		var shade: Color = LEAF_SHADES[_rng.randi() % LEAF_SHADES.size()]
		places[_rng.randi() % TREE_MODELS.size()].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), where),
			shade.darkened(_rng.randf() * 0.2)])
		var trunk := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.26 * size
		shape.height = 5.0
		trunk.shape = shape
		trunk.position = where + Vector3.UP * 2.5
		trunks.add_child(trunk)
		placed += 1
	for i in TREE_MODELS.size():
		_add_models("Trees%d" % i, TREE_MODELS[i], places[i], 0.03, 0.3)


# --- Rocks and small things -----------------------------------------------------------

func _scatter_rocks() -> void:
	var places: Array = []
	for model in ROCK_MODELS:
		places.append([])
	var bodies := StaticBody3D.new()
	bodies.name = "Rocks"
	bodies.collision_layer = 1 | 16
	add_child(bodies)
	var tries := 0
	var placed := 0
	while placed < ROCKS and tries < ROCKS * 30:
		tries += 1
		var at := Vector2(_rng.randf_range(-SIZE, SIZE), _rng.randf_range(-SIZE, SIZE)) * 0.45
		var which := _rng.randi() % ROCK_MODELS.size()
		var model := _model(KAYKIT % ROCK_MODELS[which])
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
	for i in ROCK_MODELS.size():
		_add_models("RockShapes%d" % i, ROCK_MODELS[i], places[i], 0.0, 0.0)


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
		places[_rng.randi() % models.size()].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), on_ground(at.x, at.y) - Vector3.UP * 0.05),
			Color.WHITE.darkened(_rng.randf() * 0.2)])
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
	_add_fire(on_ground(CAMP.x, CAMP.y))
	# The old stones.
	for i in 7:
		var around := RUIN + Vector2.from_angle(i * TAU / 7.0) * 6.0
		_prop(props, ["statue_column", "statue_column", "statue_columnDamaged"][i % 3], around, 4.5, i * 0.9)
	_prop(props, "statue_obelisk", RUIN, 5.5, 0.4)
	_prop(props, "statue_head", RUIN + Vector2(11.0, 3.0), 4.0, 2.4)
	_taken.append([RUIN, 8.0])
	_taken.append([RUIN + Vector2(11.0, 3.0), 2.5])
	# Stumps and fallen logs here and there.
	for i in 26:
		var at := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(CLEARING + 2.0, 55.0)
		if not _free(at, 1.5):
			continue
		_taken.append([at, 1.0])
		_prop(props, ["stump_old", "stump_round", "stump_roundDetailed", "log", "log_large"][_rng.randi() % 5], at, _rng.randf_range(2.6, 3.6), _rng.randf() * TAU)


## Stands one prop on the ground, with a box to bump into unless `solid` is off.
func _prop(body: StaticBody3D, model: String, at: Vector2, size: float, turn: float, solid := true) -> void:
	var prop: Node3D = load(KENNEY % model).instantiate()
	prop.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), on_ground(at.x, at.y) - Vector3.UP * 0.04)
	body.add_child(prop)
	if not solid:
		return
	var box: AABB = _model(KENNEY % model).box
	var shape := BoxShape3D.new()
	shape.size = box.size * size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(Basis(Vector3.UP, turn), prop.position + Basis(Vector3.UP, turn) * (box.get_center() * size))
	body.add_child(collider)


## A campfire: a few licks of flame and a warm light that flickers.
func _add_fire(at: Vector3) -> void:
	var flames := CPUParticles3D.new()
	flames.amount = 18
	flames.lifetime = 0.8
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.22
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 1.5, 0)
	flames.initial_velocity_min = 0.6
	flames.initial_velocity_max = 1.2
	flames.scale_amount_min = 0.5
	flames.scale_amount_max = 1.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	flames.scale_amount_curve = shrink
	var lick := SphereMesh.new()
	lick.radius = 0.16
	lick.height = 0.42
	lick.radial_segments = 5
	lick.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	lick.material = material
	flames.mesh = lick
	var heat := Gradient.new()
	heat.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
	heat.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	flames.color_ramp = heat
	flames.position = at + Vector3.UP * 0.25
	add_child(flames)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color(1.0, 0.6, 0.3)
	_fire_light.omni_range = 9.0
	_fire_light.position = at + Vector3.UP * 0.9
	add_child(_fire_light)


func _process(_delta: float) -> void:
	if _fire_light != null:
		var now := Time.get_ticks_msec() / 1000.0
		_fire_light.light_energy = 1.6 + sin(now * 9.0) * 0.2 + sin(now * 23.0) * 0.12


## A mushroom with a cap that glows a little, so the forest floor is not all green.
func _mushroom_mesh() -> ArrayMesh:
	var cap := _matte(Color(0.85, 0.3, 0.3))
	cap.emission_enabled = true
	cap.emission = Color(0.7, 0.2, 0.2)
	cap.emission_energy_multiplier = 0.6
	return _merge([[_cone(0.05, 0.07, 0.3, 5), Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)), _matte(Color(0.9, 0.88, 0.8))],
		[_cone(0.02, 0.22, 0.16, 7), Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0)), cap]])


## A flower: a stem and a bright head that nods in the wind.
func _flower_mesh(petal: Color) -> ArrayMesh:
	return _merge([[_cone(0.012, 0.018, 0.34, 3), Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0)), _leafy(Color(0.3, 0.5, 0.25), 0.25, 0.0, 0.4)],
		[_ball(0.07, 5, 3), Transform3D(Basis.IDENTITY, Vector3(0, 0.37, 0)), _leafy(petal, 0.25, 0.0, 0.4)]])


## Specks of pollen drifting in the light around the mage, wherever the mage goes.
func _add_motes() -> void:
	var mage := get_tree().get_first_node_in_group("player") as Node3D
	if mage == null:
		return
	var motes := CPUParticles3D.new()
	motes.amount = 70
	motes.lifetime = 7.0
	motes.preprocess = 7.0    # already in the air when the level starts
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(14, 2.5, 14)
	motes.position.y = 2.5
	motes.direction = Vector3(1, 0.2, 0.3)
	motes.spread = 60.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.5
	var speck := SphereMesh.new()
	speck.radius = 0.025
	speck.height = 0.05
	speck.radial_segments = 4
	speck.rings = 2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	speck.material = material
	motes.mesh = speck
	var fade := Gradient.new()   # they fade in and out rather than popping
	fade.set_color(0, Color(1.0, 0.97, 0.75, 0.0))
	fade.add_point(0.25, Color(1.0, 0.97, 0.75, 0.75))
	fade.add_point(0.75, Color(1.0, 0.97, 0.75, 0.75))
	fade.set_color(fade.get_point_count() - 1, Color(1.0, 0.97, 0.75, 0.0))
	motes.color_ramp = fade
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mage.add_child(motes)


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
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = many
	node.material_override = material
	add_child(node)


func _matte(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.vertex_color_use_as_albedo = true   # lets each copy be a slightly different shade
	return material


## A material for things that grow: it sways in the wind (see foliage.gdshader).
func _leafy(color: Color, sway: float, stiff_below: float, tall: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FOLIAGE
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("sway", sway)
	material.set_shader_parameter("stiff_below", stiff_below)
	material.set_shader_parameter("tall", tall)
	return material


func _cone(top: float, bottom: float, tall: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


func _ball(radius: float, sides: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = rings
	return mesh


## Joins simple shapes into one mesh, one surface per material. Each part is [shape, where, material].
## The shapes are faceted (flat-shaded) to match the low-poly characters.
func _merge(parts: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var by_material := {}
	for part in parts:
		if not by_material.has(part[2]):
			by_material[part[2]] = []
		by_material[part[2]].append(part)
	for material in by_material:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in by_material[material]:
			var arrays: Array = part[0].get_mesh_arrays()
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0, indices.size(), 3):
				var a: Vector3 = part[1] * points[indices[i]]
				var b: Vector3 = part[1] * points[indices[i + 1]]
				var c: Vector3 = part[1] * points[indices[i + 2]]
				var normal := (c - a).cross(b - a).normalized()
				for corner in [a, b, c]:
					tool.set_normal(normal)
					tool.set_color(Color.WHITE)
					tool.add_vertex(corner)
		tool.set_material(material)
		tool.commit(mesh)
	return mesh
