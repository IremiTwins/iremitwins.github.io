class_name SkeletonLook
extends RefCounted
## How a skeleton looks, apart from how it moves and fights (creatures/skeleton.gd): its
## kind's model, tint, rim light, kind effects and shield; the jolt when it is hit; the
## number that floats up from a hit; and the bones it comes apart into when it falls.
## Split out of skeleton.gd (loop run 125).

const MODELS := {
	"Mage": preload("res://characters/skeleton11/Skeleton_Mage.glb"),
	"Rogue": preload("res://characters/skeleton11/Skeleton_Rogue.glb"),
	"Warrior": preload("res://characters/skeleton11/Skeleton_Warrior.glb"),
}
const BONE_BURST := preload("res://creatures/bone_burst.gd")
const PROPS := ["Hat", "Hood", "Helmet"]   ## a kind's headgear (part names in the KayKit models) falls among its bones
const KNOCK_DISTANCE := 0.2  ## how far a hit jolts the body back from the mage, in metres (looks only)
const KNOCK_TIME := 0.18     ## seconds the jolt takes to settle
const NUMBER_RISE := 1.1     ## how far a hit's number floats up, in metres
const NUMBER_TIME := 0.8     ## seconds it takes to rise
const NUMBER_FADE := 0.35    ## seconds it takes to fade, at the end of its rise
const NUMBER_LIGHTEN := 0.08 ## a hit's number in the colour of what hit it, lightened this much towards white so it reads
const SPARKS := 10           ## bits flung out where a hit lands, in the colour of what hit it
const SPARK_SPEED := 3.5     ## metres per second they fly out at
const SPARK_TIME := 0.35     ## seconds they last
const SPARK_SIZE := 0.07     ## metres across
const SPARK_HEIGHT := 1.0    ## where on the body they burst from, in metres up (times its size)


## Dresses skeleton `sk` as its kind (`traits`, a Skeleton.KINDS row): swaps in the kind's
## own model if it has one, then the rim light, tint, kind effects, shield and contact shadow.
static func dress(sk: Node3D, traits: Dictionary, kind: String) -> void:
	var visual: Node3D = sk.visual
	if traits.has("model"):   # swap the plain skeleton for this kind's own model
		var plain := visual.get_node("Model")
		var model: Node3D = MODELS[traits["model"]].instantiate()
		model.transform = plain.transform
		visual.remove_child(plain)
		plain.free()
		model.name = "Model"
		visual.add_child(model)
		sk.anim = model.get_node_or_null("AnimationPlayer")
	var body: Node3D = visual.get_node("Model")
	if body.get_node_or_null("AnimationPlayer") == null:   # a newer KayKit model shares its animations (characters/rig_anims.gd)
		sk.anim = RigAnims.give(body, RigAnims.SKELETON)
	RimLight.apply(visual.get_node("Model"))   # an edge of light so it stands out from the trees (characters/rim_light.gd)
	tint(visual.get_node("Model"), traits["tint"])
	KindFx.attach(visual, kind)   # embers, frost or a glowing core: creatures/kind_fx.gd
	if traits.has("guard"):
		SkeletonShield.attach(visual)   # the shield held in front of it (creatures/shield.gd)
	ContactShadow.attach(sk, visual, traits.get("heavy", false))   # a soft dark blob under its feet (characters/contact_shadow.gd); a boss's wider and darker (run 246)
	EyeGlow.light(visual, kind)   # its eyes glow in its kind's colour (creatures/eye_glow.gd)


## Colours a model, keeping its texture (the colour multiplies it).
static func tint(model: Node3D, color: Color) -> void:
	if color == Color.WHITE:
		return
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material is StandardMaterial3D:
				var tinted: StandardMaterial3D = material.duplicate()
				tinted.albedo_color = color
				mesh.set_surface_override_material(surface, tinted)


## A hit jolts the body (`visual`, which sits at `home`) back from the mage and it settles
## again (looks only: the skeleton itself does not move). Returns the tween, so a later hit
## can stop it; `knock` is the one still running, if any.
static func jolt(sk: Node3D, visual: Node3D, home: Vector3, knock: Tween) -> Tween:
	var target := sk.get_tree().get_first_node_in_group("player") as Node3D
	if target == null:
		return knock
	var away := sk.global_position - target.global_position
	away.y = 0.0
	if away.length() < 0.01:
		return knock
	if knock != null:
		knock.kill()
	visual.position = home + sk.global_basis.inverse() * (away.normalized() * KNOCK_DISTANCE)
	var tween := sk.create_tween()
	tween.tween_property(visual, "position", home, KNOCK_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return tween


## Fallen: the body comes apart into bones that scatter and sink (bone_burst.gd), with its
## kind's headgear among them.
static func crumble(sk: Node3D, visual: Node3D, color: Color, fling := Vector3.ZERO) -> void:
	visual.visible = false
	var bones := BONE_BURST.new()
	bones.tint = color
	bones.fling = fling   # a big felling hit throws the bones further (run 269)
	bones.size = sk.scale.x
	var prop := headgear(visual)
	if prop != null:   # the brute's helmet, the hexer's hat, the stalker's hood
		bones.prop_mesh = prop.mesh
		bones.prop_material = prop.get_active_material(0)
		bones.prop_start = prop.global_transform
	Elements.place(sk.get_parent(), bones, sk.global_position)


## The part of a skeleton's model worn on the head, or null for a plain skeleton.
static func headgear(visual: Node3D) -> MeshInstance3D:
	for part in visual.find_children("*", "MeshInstance3D", true, false):
		if PROPS.any(func(word): return String(part.name).ends_with("_" + word)):
			return part
	return null


## A number that floats up from `at` and fades: how much that hit took (0 = "blocked",
## below 0 = "immune"), in `color` (what hit it: its element's colour, run 199), or yellow to
## orange by size when no colour is given.
static func damage_number(parent: Node, at: Vector3, amount: int, color := Color(0, 0, 0, 0)) -> Label3D:
	var number := Label3D.new()
	number.text = str(amount) if amount > 0 else "blocked" if amount == 0 else "immune"
	number.font_size = 96
	number.pixel_size = (0.005 + 0.0015 * mini(amount, 4)) if amount > 0 else 0.004   # bigger hits, bigger numbers
	number.outline_size = 24
	number.modulate = Color(0.7, 0.72, 0.78) if amount <= 0 else Color(1.0, 0.9, 0.35) if amount < 3 else Color(1.0, 0.45, 0.25)
	if amount > 0 and color.a > 0.0:
		number.modulate = Color(color, 1.0).lerp(Color.WHITE, NUMBER_LIGHTEN)
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.position = at + Vector3(randf_range(-0.3, 0.3), 1.9, randf_range(-0.3, 0.3))
	parent.add_child(number)
	var tween := number.create_tween().set_parallel()
	tween.tween_property(number, "position:y", number.position.y + NUMBER_RISE, NUMBER_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(number, "modulate:a", 0.0, NUMBER_FADE).set_delay(NUMBER_TIME - NUMBER_FADE)
	tween.tween_property(number, "outline_modulate:a", 0.0, NUMBER_FADE).set_delay(NUMBER_TIME - NUMBER_FADE)
	tween.chain().tween_callback(number.queue_free)
	return number


## A small burst of bits where a hit lands, in `color` (the colour of what hit it), that
## frees itself when done.
static func hit_spark(sk: Node3D, color: Color) -> void:
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = SPARKS
	bits.lifetime = SPARK_TIME
	bits.explosiveness = 1.0
	bits.direction = Vector3.UP
	bits.spread = 180.0
	bits.initial_velocity_min = SPARK_SPEED * 0.6
	bits.initial_velocity_max = SPARK_SPEED
	bits.gravity = Vector3(0, -6.0, 0)
	bits.scale_amount_min = 0.6
	bits.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 1.0))
	fade.set_color(1, Color(color, 0.0))
	bits.color_ramp = fade
	var dot := SphereMesh.new()
	dot.radius = SPARK_SIZE * 0.5
	dot.height = SPARK_SIZE
	dot.radial_segments = 6
	dot.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	dot.material = material
	bits.mesh = dot
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Elements.place(sk.get_parent(), bits, sk.global_position + Vector3.UP * SPARK_HEIGHT * sk.scale.y)
	bits.emitting = true
	bits.get_tree().create_timer(SPARK_TIME + 0.3, false).timeout.connect(bits.queue_free)
