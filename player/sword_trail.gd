class_name SwordTrail
extends MeshInstance3D
## The bright arc a Knight's sword leaves as it swings (run 171): a ribbon from near the hilt
## to the tip, sampled each frame while the swing lasts and fading over LIFE, in steel or the
## colour of the element the sword is charged with. One mesh, rebuilt each frame it shows;
## nothing is drawn between swings.

const LIFE := 0.22          ## seconds a piece of the arc takes to fade
const DRAW_TIME := 0.32     ## seconds into a swing the blade leaves an arc (the sweep; Knight.SWING_TIME is 0.45)
const ALPHA := 1.0          ## how bright the newest piece is
const INNER := 0.2          ## where the ribbon starts along the blade, from the hilt (0) to the tip (1)
const MAX_SAMPLES := 40

var _blade: Node3D           ## the sword (under the hand)
var _hilt := Vector3.ZERO    ## the hilt and the tip, in the sword's own space
var _tip := Vector3.UP
var _samples: Array = []     ## [hilt-side point, tip point, age] in the world, newest last
var _left := 0.0             ## seconds of drawing left in this swing
var _color := Color.WHITE
var _mesh := ImmediateMesh.new()


## A trail for the sword held under `hand`.
static func attach(player: Node3D, hand: Node3D) -> SwordTrail:
	var trail := SwordTrail.new()
	trail.name = "SwordTrail"
	player.add_child(trail)
	trail.hold(hand)
	return trail


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = material


## Finds the blade under `hand`: its longest side runs from the hilt to the tip.
func hold(hand: Node3D) -> void:
	var meshes := hand.find_children("*", "MeshInstance3D", true, false) if hand != null else []
	if meshes.is_empty():
		return
	_blade = meshes[0]
	var ends := blade_ends(_blade)
	_hilt = ends[0].lerp(ends[1], INNER)
	_tip = ends[1]


## A blade's two ends in its own space, [hilt, tip]: along its longest side, the hilt the end
## nearer the hand (its origin). Also used for the idle glint (player/sword_glint.gd, run 268).
static func blade_ends(blade: MeshInstance3D) -> Array:
	var box: AABB = blade.get_aabb()
	var axis := box.get_longest_axis_index()
	var near := box.position
	var far := box.position
	far[axis] = box.end[axis]
	var middle := box.get_center()
	near[(axis + 1) % 3] = middle[(axis + 1) % 3]
	near[(axis + 2) % 3] = middle[(axis + 2) % 3]
	far[(axis + 1) % 3] = middle[(axis + 1) % 3]
	far[(axis + 2) % 3] = middle[(axis + 2) % 3]
	if absf(near[axis]) > absf(far[axis]):   # the hilt is the end nearer the hand
		var swap := near
		near = far
		far = swap
	return [near, far]


## A swing starts: draw the arc for DRAW_TIME, in `color`.
func swing(color: Color) -> void:
	_color = color
	_left = DRAW_TIME


## Whether any of the arc still shows.
func showing() -> bool:
	return not _samples.is_empty()


func _process(delta: float) -> void:
	for s in _samples:
		s[2] += delta
	while not _samples.is_empty() and _samples[0][2] >= LIFE:
		_samples.pop_front()
	if _left > 0.0 and is_instance_valid(_blade):
		_left -= delta
		var at := _blade.global_transform
		_samples.append([at * _hilt, at * _tip, 0.0])
		if _samples.size() > MAX_SAMPLES:
			_samples.pop_front()
	_build()


func _build() -> void:
	_mesh.clear_surfaces()
	if _samples.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for s in _samples:
		var a: float = ALPHA * (1.0 - s[2] / LIFE)
		_mesh.surface_set_color(Color(_color, a * 0.35))
		_mesh.surface_add_vertex(s[0])
		_mesh.surface_set_color(Color(_color, a))
		_mesh.surface_add_vertex(s[1])
	_mesh.surface_end()
