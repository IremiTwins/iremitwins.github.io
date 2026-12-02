class_name SwordGlint
extends MeshInstance3D
## Now and then, while the Knight stands still, its sword catches the light: a small four-pointed
## star swells and fades at the blade's tip (run 268). Unlit and bright, facing the camera; hung
## on the blade, so it moves with it. Not while swinging, blocking, dashing or moving.

const EVERY_MIN := 2.5       ## seconds between glints, at least...
const EVERY_MAX := 5.0       ## ...and at most
const TIME := 0.45           ## seconds one glint lasts (swells, then shrinks)
const SIZE := 0.28           ## metres across at its biggest
const GLOW := 3.0            ## how bright (above 1 it catches the screen's glow)
const STILL := 0.4           ## metres a second: slower than this counts as standing still
const COLOR := Color(1.0, 0.97, 0.88)

var knight: Knight
var age := TIME              ## seconds into the current glint (TIME or more: none showing)
var _wait := 0.0
static var _star: Texture2D


## A glint at the tip of the blade held under `hand`, for `owner_knight`. Null if there is no blade.
static func attach(owner_knight: Knight, hand: Node3D) -> SwordGlint:
	var meshes := hand.find_children("*", "MeshInstance3D", true, false) if hand != null else []
	if meshes.is_empty():
		return null
	var glint := SwordGlint.new()
	glint.name = "SwordGlint"
	glint.knight = owner_knight
	meshes[0].add_child(glint)
	glint.position = SwordTrail.blade_ends(meshes[0])[1]
	return glint


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * SIZE
	mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = star()
	material.albedo_color = Color(COLOR.r * GLOW, COLOR.g * GLOW, COLOR.b * GLOW)
	material.no_depth_test = true   # a glint catches the eye, over the blade's own edge
	material.render_priority = 1
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ZERO
	_wait = randf_range(EVERY_MIN, EVERY_MAX)


## A small four-pointed star with a soft middle, made once.
static func star() -> Texture2D:
	if _star != null:
		return _star
	var n := 32
	var image := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var arms := maxf(0.0, 1.0 - absf(p.x) * 9.0) * maxf(0.0, 1.0 - absf(p.y)) + maxf(0.0, 1.0 - absf(p.y) * 9.0) * maxf(0.0, 1.0 - absf(p.x))
			var core := maxf(0.0, 1.0 - p.length() * 3.0)
			var a := clampf(arms + core, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, a))
	_star = ImageTexture.create_from_image(image)
	return _star


## Standing still: not swinging, blocking or bashing, not dashing, barely moving.
func still() -> bool:
	if knight == null or knight.mage == null:
		return false
	var m := knight.mage
	return not knight.swinging and not knight.blocking and not knight.bashing and not m.dead \
		and m.dodging.left <= 0.0 and Vector2(m.velocity.x, m.velocity.z).length() < STILL


func _process(delta: float) -> void:
	if age < TIME:
		age += delta
		var t := clampf(age / TIME, 0.0, 1.0)
		var swell := sin(t * PI)
		scale = Vector3.ONE * swell
		rotation.z = t * 0.6   # a little turn as it shines (in its own plane: it faces the camera)
		return
	scale = Vector3.ZERO
	if not still():
		_wait = maxf(_wait, EVERY_MIN * 0.5)   # moving: wait a moment after stopping
		return
	_wait -= delta
	if _wait <= 0.0:
		age = 0.0
		_wait = randf_range(EVERY_MIN, EVERY_MAX)
