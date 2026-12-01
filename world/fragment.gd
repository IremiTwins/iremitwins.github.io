class_name Fragment
extends Area3D
## A seal fragment (an idea of Gio's): a fallen skeleton sometimes leaves one, glowing in
## an essence's colour. Walking into it adds a mark of that essence to the chosen seal for
## the rest of the run (so a fire bolt becomes a wide fire bolt, or blends into steam).
## A seal that cannot take the mark (four marks, or two other essences already) gives
## mana back instead. Wave runs only (world/waves.gd drops them). It fades if left.

const DROP_CHANCE := 0.15     ## the share of fallen skeletons that leave one
const REACH := 1.3            ## metres: how close the mage must come to take it
const LIFETIME := 14.0        ## seconds before an untaken fragment fades
const MANA_INSTEAD := 15.0    ## mana given when the chosen seal cannot take the mark
const SIZE := 0.4             ## metres across the crystal
const COLUMN_HEIGHT := 4.0    ## metres: the soft column of light over it, seen over the grass from across the clearing (run 217; 0 = none)
const COLUMN_RADIUS := 0.35   ## metres
const COLUMN_STRENGTH := 0.7  ## how bright the column is at its foot
const COLUMN_SHADER := preload("res://world/fragment_column.gdshader")
const NOTICE := 6.0           ## metres: nearer than this, the HUD says which slot it goes into and what that becomes

var essence := "fire"
var _age := 0.0
var _crystal: MeshInstance3D


func _ready() -> void:
	add_to_group("fragment")
	monitoring = true
	collision_mask = 1   # the mage's body
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = REACH
	shape.shape = ball
	add_child(shape)
	var gem := PrismMesh.new()
	gem.size = Vector3(SIZE, SIZE * 1.6, SIZE)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Seal.COLORS[essence].lightened(0.25)
	gem.material = material
	_crystal = MeshInstance3D.new()
	_crystal.mesh = gem
	_crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crystal)
	# A soft halo round it and a ring on the ground, so it reads from across the clearing.
	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = SIZE * 1.3
	halo_mesh.height = SIZE * 2.6
	var halo_material := StandardMaterial3D.new()
	halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.albedo_color = Color(Seal.COLORS[essence], 0.25)
	halo_mesh.material = halo_material
	var halo := MeshInstance3D.new()
	halo.mesh = halo_mesh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crystal.add_child(halo)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = REACH * 0.55
	ring_mesh.outer_radius = REACH * 0.62
	ring_mesh.material = halo_material.duplicate()
	ring_mesh.material.albedo_color = Color(Seal.COLORS[essence], 0.6)
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.position.y = 0.05
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	if COLUMN_HEIGHT > 0.0:
		add_child(column(Seal.COLORS[essence]))
	var light := OmniLight3D.new()
	light.light_color = Seal.COLORS[essence]
	light.light_energy = 2.4
	light.omni_range = 2.5
	light.position.y = 0.6
	add_child(light)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_age += delta
	_crystal.position.y = 0.7 + 0.12 * sin(_age * 3.0)
	_crystal.rotation.y = _age * 2.0
	var left := LIFETIME - _age
	if left < 2.0:   # fades out at the end, blinking
		_crystal.visible = fmod(_age, 0.25) < 0.17
	if left <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		take(body)


## The column of light that stands over a fragment of `color`: an open tube, unlit and added
## to what is behind it, fading upwards and at its edges, pulsing slowly (one draw call).
static func column(color: Color) -> MeshInstance3D:
	var tube := CylinderMesh.new()
	tube.top_radius = COLUMN_RADIUS
	tube.bottom_radius = COLUMN_RADIUS
	tube.height = COLUMN_HEIGHT
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 16
	tube.rings = 1
	var material := ShaderMaterial.new()
	material.shader = COLUMN_SHADER
	material.set_shader_parameter("glow_color", Vector3(color.r, color.g, color.b))
	material.set_shader_parameter("strength", COLUMN_STRENGTH)
	material.set_shader_parameter("height", COLUMN_HEIGHT)
	var beam := MeshInstance3D.new()
	beam.name = "Column"
	beam.mesh = tube
	beam.material_override = material
	beam.position.y = COLUMN_HEIGHT / 2.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return beam


## The fragment nearest `at` within NOTICE, or null.
static func nearest(tree: SceneTree, at: Vector3) -> Fragment:
	var best: Fragment = null
	var best_distance := NOTICE
	for piece in tree.get_nodes_in_group("fragment"):
		var distance: float = piece.global_position.distance_to(at)
		if distance < best_distance and not piece.is_queued_for_deletion():
			best = piece
			best_distance = distance
	return best


## The chosen seal as taking this would leave it, or {} if it cannot take the mark.
func would_make(book: Spellbook) -> Dictionary:
	var recipe: Dictionary = book.recipes()[book.active].duplicate(true)
	var before := Seal.essence_count(recipe)
	SealPieces.add(recipe, "essence", essence, null, book.active)
	return recipe if Seal.essence_count(recipe) > before else {}


## The HUD's line while the mage is near: which slot it goes into and what that becomes,
## so switching slot first (1 to 5) is a choice.
func preview(book: Spellbook) -> String:
	var recipe := would_make(book)
	var what: String = Elements.INFO[essence]["name"]
	if recipe.is_empty():
		return "%s fragment: slot %d is full, so +%d mana" % [what, book.active + 1, int(MANA_INSTEAD)]
	return "%s fragment: slot %d becomes %s (%s)" % [what, book.active + 1, SealWords.short_name(recipe).to_lower(), Seal.SIZE_WORDS[Seal.size_index(recipe)]]


## The mage takes it. Returns what was said.
func take(mage: Node) -> String:
	var book: Spellbook = mage.spellbook
	var recipe := would_make(book)
	var said: String
	if not recipe.is_empty():
		book.set_marks(book.active, InkWriter.ink_for(recipe))
		said = "Fragment of %s: slot %d is now %s." % [essence, book.active + 1, SealWords.short_name(recipe).to_lower()]
		Sound.ui(mage, "chime_blend", -6.0)
	else:
		book.mana = minf(book.mana + MANA_INSTEAD, book.mana_max)
		said = "Fragment of %s: slot %d is full, so it gives mana instead." % [essence, book.active + 1]
		Sound.ui(mage, "ui_click", -4.0)
	mage.say(said)
	queue_free()
	return said
