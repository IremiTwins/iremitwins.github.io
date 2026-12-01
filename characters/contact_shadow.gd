class_name ContactShadow
extends MeshInstance3D
## A soft dark blob on the ground under the mage or a skeleton, so they sit on the ground
## even when the sun's shadow falls behind them. On the ground it stays at their feet; in
## the air (a jump, a floating wraith) it stays on the ground below, smaller and fainter
## the higher they are. It hides when the body it belongs to (`visual`) is hidden.
## ContactShadow.attach(body, visual) puts one under a character.

const RADIUS := 0.55        ## metres, for a character of scale 1
const STRENGTH := 0.4       ## how dark the middle is (0 to 1)
const FADE_HEIGHT := 4.0    ## metres above the ground where it has faded away
const SHRINK := 0.5         ## how much smaller it is when nearly faded (0 = not at all)
const HEAVY_SPREAD := 1.9  ## a heavy creature's (the bosses': "heavy" in their kinds row) is this much wider (run 246)
const HEAVY_STRENGTH := 0.55   ## ...and this dark at the middle, so a boss feels heavy on the ground
const LOOK := preload("res://characters/contact_shadow.gdshader")

var _body: CharacterBody3D
var _visual: Node3D
var _material: ShaderMaterial
var spread := 1.0           ## times RADIUS
var strength := STRENGTH


## Puts a shadow under `body` (at its origin: its feet), hidden whenever `visual` is. A `heavy`
## body gets a wider, darker one (HEAVY_SPREAD, HEAVY_STRENGTH).
static func attach(body: CharacterBody3D, visual: Node3D, heavy := false) -> ContactShadow:
	var shadow := ContactShadow.new()
	if heavy:
		shadow.spread = HEAVY_SPREAD
		shadow.strength = HEAVY_STRENGTH
	shadow._body = body
	shadow._visual = visual
	body.add_child(shadow)
	return shadow


func _ready() -> void:
	name = "ContactShadow"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * RADIUS * 2.0 * spread
	quad.orientation = PlaneMesh.FACE_Y
	mesh = quad
	_material = ShaderMaterial.new()
	_material.shader = LOOK
	_material.set_shader_parameter("strength", strength)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(0.0, 0.03, 0.0)


func _physics_process(_delta: float) -> void:
	visible = _visual.is_visible_in_tree()
	if not visible:
		return
	if _body.is_on_floor():
		_set_height(0.0)
		return
	# In the air: find the ground below (only the world, not other creatures).
	var from := _body.global_position + Vector3.UP * 0.2
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (FADE_HEIGHT + 0.5), 1)
	query.exclude = [_body.get_rid()]
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		visible = false
		return
	_set_height(_body.global_position.y - hit["position"].y)


## Puts the blob `height` metres below the body, as dark and big as that height allows.
func _set_height(height: float) -> void:
	var up := clampf(height / FADE_HEIGHT, 0.0, 1.0)
	position.y = (0.03 - maxf(height, 0.0)) / maxf(_body.scale.y, 0.01)
	scale = Vector3.ONE * (1.0 - SHRINK * up)
	_material.set_shader_parameter("strength", strength * (1.0 - up))
