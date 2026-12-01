class_name Ambience
extends RefCounted
## The forest's small life, split out of world/forest.gd: the campfire by the clearing (licks
## of flame and a warm light that flickers) and the pollen drifting in the light round the mage
## (snow falling instead, in the frozen ruins), and the hero's breath showing in the cold.

const FIRE_ENERGY := 1.6   ## the campfire light's brightness, before its flicker
## What drifts round the hero: pollen in the forest's light, or snow falling in the ruins
## (world/biomes.gd "motes", run 179). Sizes in metres, speeds in metres a second.
const POLLEN := {"amount": 70, "lifetime": 7.0, "box": Vector3(14, 2.5, 14), "height": 2.5, "direction": Vector3(1, 0.2, 0.3),
	"spread": 60.0, "gravity": Vector3.ZERO, "speed": [0.1, 0.5], "size": 0.025, "color": Color(1.0, 0.97, 0.75, 0.75)}
const SNOW := {"amount": 320, "lifetime": 6.0, "box": Vector3(16, 1.0, 16), "height": 7.0, "direction": Vector3(0.4, -1.0, 0.2),
	"spread": 25.0, "gravity": Vector3(0, -0.4, 0), "speed": [0.5, 1.1], "size": 0.05, "color": Color(0.97, 0.98, 1.0, 0.9)}


## The hero's breath in the cold (run 198; a biome's "breath"): a small pale puff from the
## mouth every BREATH_EVERY seconds, drifting forward and fading.
const BREATH_EVERY := 2.3                        ## seconds between puffs
const BREATH_AT := Vector3(0.0, 0.16, -0.36)     ## the mouth, from the head bone: up, and forward (-Z is where the hero faces)
const BREATH_COLOR := Color(0.96, 0.98, 1.0, 0.7)


## A campfire: a few licks of flame and a warm light that flickers.
static func campfire(level: Node3D, at: Vector3) -> void:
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
	level.add_child(flames)
	var light := OmniLight3D.new()
	light.name = "Campfire"
	light.light_color = Color(1.0, 0.6, 0.3)
	light.omni_range = 9.0
	light.position = at + Vector3.UP * 0.9
	level.add_child(light)
	# It flickers: two waves of brightness over each other, for as long as the level lasts.
	var flicker := light.create_tween().set_loops()
	flicker.tween_method(func(now: float): light.light_energy = FIRE_ENERGY + sin(now * 9.0) * 0.2 + sin(now * 23.0) * 0.12, 0.0, 60.0, 60.0)


## Specks of pollen drifting in the light around the mage, wherever the mage goes.
static func motes(tree: SceneTree) -> void:
	var mage := tree.get_first_node_in_group("player") as Node3D
	if mage == null:
		return
	var snow: bool = Biomes.now().get("motes", "pollen") == "snow"
	var look: Dictionary = SNOW if snow else POLLEN
	var motes := CPUParticles3D.new()
	motes.name = "Snow" if snow else "Pollen"
	motes.amount = look["amount"]
	motes.lifetime = look["lifetime"]
	motes.preprocess = look["lifetime"]    # already in the air when the level starts
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = look["box"]
	motes.position.y = look["height"]
	motes.direction = look["direction"]
	motes.spread = look["spread"]
	motes.gravity = look["gravity"]
	motes.initial_velocity_min = look["speed"][0]
	motes.initial_velocity_max = look["speed"][1]
	var speck := SphereMesh.new()
	speck.radius = look["size"]
	speck.height = look["size"] * 2.0
	speck.radial_segments = 4
	speck.rings = 2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if snow else BaseMaterial3D.BLEND_MODE_ADD   # added white is lost on snow
	material.vertex_color_use_as_albedo = true
	speck.material = material
	motes.mesh = speck
	var color: Color = look["color"]
	var fade := Gradient.new()   # they fade in and out rather than popping
	fade.set_color(0, Color(color, 0.0))
	fade.add_point(0.25, color)
	fade.add_point(0.75, color)
	fade.set_color(fade.get_point_count() - 1, Color(color, 0.0))
	motes.color_ramp = fade
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mage.add_child(motes)



## The hero's breath showing, where the place is cold (Biomes "breath"). One small emitter in the
## level, moved to the mouth before each puff.
static func breath(tree: SceneTree) -> void:
	var hero := tree.get_first_node_in_group("player") as Node3D
	if hero == null or not Biomes.now().get("breath", false):
		return
	var visual: Node3D = hero.get_node_or_null("Visual")
	var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false).front() if visual != null else null
	if skeleton == null or skeleton.find_bone("head") < 0:
		return
	var puff := CPUParticles3D.new()
	puff.name = "Breath"
	puff.one_shot = true
	puff.emitting = false
	puff.amount = 9
	puff.lifetime = 1.3
	puff.explosiveness = 0.75
	puff.direction = Vector3(0.0, 0.15, -1.0)
	puff.spread = 18.0
	puff.gravity = Vector3(0, 0.12, 0)
	puff.initial_velocity_min = 0.25
	puff.initial_velocity_max = 0.5
	puff.damping_min = 0.3
	puff.damping_max = 0.5
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.35))
	swell.add_point(Vector2(1.0, 1.4))
	puff.scale_amount_curve = swell
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	ball.radial_segments = 6
	ball.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	ball.material = material
	puff.mesh = ball
	var fade := Gradient.new()
	fade.set_color(0, Color(BREATH_COLOR, 0.0))
	fade.add_point(0.15, BREATH_COLOR)
	fade.set_color(fade.get_point_count() - 1, Color(BREATH_COLOR, 0.0))
	puff.color_ramp = fade
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero.get_parent().add_child(puff)
	var head := skeleton.find_bone("head")
	var breathe := func() -> void:
		if not is_instance_valid(hero) or not is_instance_valid(skeleton) or hero.get("dead"):
			return
		var basis: Basis = visual.global_basis.orthonormalized()
		var at: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(head)).origin + basis * BREATH_AT
		puff.global_transform = Transform3D(basis, at)
		puff.restart()
	var timer := Timer.new()
	timer.wait_time = BREATH_EVERY
	timer.autostart = true
	timer.timeout.connect(breathe)
	puff.add_child(timer)
