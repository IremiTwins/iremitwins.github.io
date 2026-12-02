extends "res://spells/burst_frost.gd"
## What a burst looks like. It is only the picture; what the burst does to the
## world is decided in world/elements.gd. It removes itself when it is done.
##
## A burst is built from layers that each last a different time, which is what
## makes it read as an event rather than a coloured ball:
##   flash + light   2 to 3 tenths of a second
##   shock ring      races out along the ground
##   sparks          thrown out, each dying at its own time
##   a signature     one per essence, below
##   smoke           hangs around for a second or two after everything else
## and the camera shakes if the mage is close.
##
## Signatures (a blend with a row in BLEND_LOOKS is drawn as its own thing from them, in its
## own colours; one without shows the signatures of both its essences):
##   fire       a boiling ball of flame, then embers       frost      spikes of ice shoot out of the ground
##   water      a splash crown of droplets                 wind       a whirlwind
##   lightning  a bolt from the sky, flickering            earth      chunks of rock and a ring of dust
##
## Two shared layers are set per essence by a row in a table, so a new essence look is a
## row, not new code: FLARES (how the light flares and cools) and MARKS (what the burst
## leaves on the ground after everything else has gone). A blend flares with the first of
## its essences that has a row, and leaves its own mark if MARKS has one (steam a wet patch,
## magma glowing cracks), else its first essence's.
## The tables and shared layers are in spells/burst_layers.gd; the layers only blends use
## (embers, downpour, shockwave, pull, plume) are in spells/burst_extras.gd; frost's signature
## is in spells/burst_frost.gd.


func _ready() -> void:
	sparks.color = spark_tint
	sparks.initial_velocity_min = radius
	sparks.initial_velocity_max = radius * 2.7
	sparks.amount = clampi(int(radius * 16.0), 8, 64)
	sparks.lifetime_randomness = 0.6   # so they do not all wink out together
	sparks.emitting = true

	light.light_color = tint
	light.omni_range = radius * 3.3
	light.light_energy = Settings.flash(clampf(radius * 2.0, 1.0, 5.0))

	# Each burst needs its own copy of the flash material so that fading one
	# does not fade the others.
	var material: StandardMaterial3D = flash.mesh.surface_get_material(0).duplicate()
	# A look can tone the ball down ("flash"): a Boulder's grey ball read as a stone pillar.
	material.albedo_color = Color(tint.r, tint.g, tint.b, flash_strength * BLEND_LOOKS.get(element, {}).get("flash", 1.0))
	flash.material_override = material

	# Fast out, slow to finish: that is what makes it feel like a blow.
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(flash, "scale", Vector3.ONE * radius * 2.0, 0.22).from(Vector3.ONE * radius * 0.3)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.28)

	if element == "":
		life = 1.0
		_flare({})
	else:
		_ring(tint, radius * 1.25, 0.4)
		var parts := Elements.parts_of(element)
		var look: Dictionary = BLEND_LOOKS.get(element, {})
		for layer in layers(element, parts):
			call("_" + layer[0], layer[1], layer[2])
		_flare(look.get("flare", _first_row(FLARES, [element] + parts)))
		if look.has("sparks"):
			sparks.color = Color.WHITE
			sparks.color_ramp = _fade(look["sparks"], Color(look["sparks"], 0.0))
		_ground_mark(_first_row(MARKS, [element] + parts))
		if look.get("smoke", true):   # a Boulder has none: its grey column read as a pillar
			_smoke()
		get_tree().call_group("player", "shake", radius, global_position)

	await get_tree().create_timer(life, false).timeout
	queue_free()


# --- Signatures -------------------------------------------------------------------

## look: hot / cool (the ball's colours), size (times), rise (how far up it floats, times the reach).
func _fire(strength: float, look := {}) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 24
	mesh.rings = 12
	ball.mesh = mesh
	var material := _shader(FIREBALL, {"hot": look.get("hot", Color(1.0, 0.95, 0.6)), "cool": look.get("cool", Color(1.0, 0.28, 0.04))})
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	var size: float = radius * 1.5 * strength * look.get("size", 1.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(ball, "scale", Vector3.ONE * size, 0.6).from(Vector3.ONE * size * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(ball, "position:y", radius * look.get("rise", 0.35), 0.6)
	tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(ball.queue_free)
	_embers(strength)   # drifting up after the ball has gone
	# Tongues of flame licking up and out of the ball: long streaks, solid colour, not light.
	var tongues := _particles(int(12 * strength) + 6, 0.55, Color.WHITE, 0.14 + radius * 0.03, false)
	(tongues.mesh as SphereMesh).height *= 3.5
	tongues.particle_flag_align_y = true
	tongues.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	tongues.emission_sphere_radius = radius * 0.3
	tongues.direction = Vector3.UP
	tongues.spread = 35.0
	tongues.gravity = Vector3(0, 4.0, 0)
	tongues.initial_velocity_min = 3.0 + radius
	tongues.initial_velocity_max = 5.0 + radius * 1.8
	tongues.damping_min = 3.0
	tongues.damping_max = 6.0
	var flame := Gradient.new()
	flame.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	flame.colors = PackedColorArray([Color(1.0, 0.92, 0.55), Color(1.0, 0.45, 0.06, 0.95), Color(0.45, 0.06, 0.02, 0.0)])
	tongues.color_ramp = flame


## look: drops / drops_end (colours), drop_gravity (-16: they fall), drop_speed (times),
## column (its colour), ripple (the second ring's colour).
func _water(strength: float, look := {}) -> void:
	# A crown of droplets thrown up and out, falling back in arcs.
	var drops := _particles(int(radius * 14 * strength) + 8, 0.95, Color(0.55, 0.78, 1.0), 0.09, false)
	var speed: float = look.get("drop_speed", 1.0)
	drops.direction = Vector3.UP
	drops.spread = 38.0
	drops.gravity = Vector3(0, look.get("drop_gravity", -16.0), 0)
	drops.initial_velocity_min = (4.0 + radius) * speed
	drops.initial_velocity_max = (7.0 + radius * 1.6) * speed
	drops.color_ramp = _fade(look.get("drops", Color(0.75, 0.9, 1.0, 0.95)), look.get("drops_end", Color(0.3, 0.55, 1.0, 0.3)))
	# And a column of water that jumps up in the middle and drops.
	var column := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var water := StandardMaterial3D.new()
	water.albedo_color = look.get("column", Color(0.45, 0.7, 1.0, 0.55))
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = water
	column.mesh = mesh
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(column)
	var wide := radius * 0.7 * strength
	var tween := create_tween()
	tween.tween_property(column, "scale", Vector3(wide, radius * 1.6 * strength, wide), 0.14).from(Vector3(wide, 0.1, wide)).set_ease(Tween.EASE_OUT)
	tween.tween_property(column, "scale", Vector3(wide * 1.7, 0.02, wide * 1.7), 0.3).set_ease(Tween.EASE_IN)
	tween.tween_callback(column.queue_free)
	_ring(look.get("ripple", Color(0.5, 0.75, 1.0, 0.8)), radius * 1.5, 0.7)   # a second, slower ripple


## look: tint (the streaks' colour, alpha = the inner tube's), solid (drawn as colour, not
## added light, so a coloured whirl keeps its colour in daylight), dust / dust_end (colours).
func _wind(strength: float, look := {}) -> void:
	# Two tubes of spiralling streaks, turning opposite ways, widening as they fade.
	for i in 2:
		var tube := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.75
		mesh.bottom_radius = 0.35
		mesh.height = 1.0
		mesh.radial_segments = 20
		mesh.rings = 1
		mesh.cap_top = false
		mesh.cap_bottom = false
		tube.mesh = mesh
		var streaks: Color = look.get("tint", Color(0.8, 1.0, 0.95, 0.75))
		var material := _shader(WHIRL_SOLID if look.get("solid", false) else WHIRL, {"tint": Color(streaks, streaks.a - i * 0.25)})
		tube.material_override = material
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tube)
		var wide := radius * (1.1 + i * 0.5) * strength
		var tall := radius * (1.3 - i * 0.4)
		tube.position.y = tall * 0.5 - 0.2
		var time := 0.7
		var tween := create_tween().set_parallel()
		tween.tween_property(tube, "scale", Vector3(wide * 2.0, tall, wide * 2.0), time).from(Vector3(wide * 0.5, tall * 0.6, wide * 0.5)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(tube, "rotation:y", (TAU if i == 0 else -TAU) * 1.2, time)
		tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, time).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(tube.queue_free)
	# Leaves and dust dragged outward.
	var dust := _particles(int(16 * strength), 0.8, Color(0.85, 0.95, 0.85, 0.7), 0.06)
	dust.direction = Vector3.UP
	dust.spread = 85.0
	dust.gravity = Vector3(0, 2.0, 0)
	dust.initial_velocity_min = radius * 2.0
	dust.initial_velocity_max = radius * 4.0
	dust.damping_min = 3.0
	dust.damping_max = 5.0
	dust.color_ramp = _fade(look.get("dust", Color(0.9, 1.0, 0.9, 0.8)), look.get("dust_end", Color(0.9, 1.0, 0.9, 0.0)))
	if look.is_empty() and Biomes.now().get("leaves", false):   # plain wind, where there are leaves (run 283)
		_leaves(strength)


## Run 283: a few leaves torn loose come swirling down after a wind burst, in the place's leaf
## colours, drifting and turning as they fall.
const LEAF_COUNT := 14
const LEAF_SIZE := 0.24
const LEAF_FALL := 2.4        ## seconds a leaf takes to come down
const LEAF_COLORS := [Color(0.55, 0.75, 0.25), Color(0.85, 0.75, 0.2), Color(0.95, 0.6, 0.15), Color(0.8, 0.32, 0.12)]   ## from fresh green to autumn red, so they show against the trees
func _leaves(strength: float) -> void:
	var leaves := CPUParticles3D.new()
	leaves.name = "Leaves"
	var quad := QuadMesh.new()
	quad.size = Vector2(LEAF_SIZE, LEAF_SIZE * 0.6)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	quad.material = material
	leaves.mesh = quad
	leaves.amount = int(LEAF_COUNT * strength)
	leaves.lifetime = LEAF_FALL
	leaves.one_shot = true
	leaves.explosiveness = 0.85
	leaves.lifetime_randomness = 0.3
	leaves.position.y = radius * 0.8 + 1.4
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	leaves.emission_sphere_radius = radius
	leaves.direction = Vector3.DOWN
	leaves.spread = 60.0
	leaves.gravity = Vector3(0, -1.4, 0)   # they float down, not drop
	leaves.initial_velocity_min = 0.3
	leaves.initial_velocity_max = 1.2
	leaves.damping_min = 0.5
	leaves.damping_max = 1.0
	leaves.angular_velocity_min = -280.0
	leaves.angular_velocity_max = 280.0
	leaves.particle_flag_rotate_y = true
	leaves.orbit_velocity_min = -0.15   # a slow swirl round the spot
	leaves.orbit_velocity_max = 0.15
	var shades := Gradient.new()
	shades.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	shades.colors = PackedColorArray(LEAF_COLORS)
	leaves.color_initial_ramp = shades
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)
	life = maxf(life, LEAF_FALL + 0.4)   # the burst stays until the last leaf is down


## look: bolt (the strokes' colour), strokes (3), width (0.16), crackles (5 along the ground),
## crackle_width (0.06), glints (their colour).
func _lightning(strength: float, look := {}) -> void:
	# A bolt from the sky, three times in quick succession, each a different jagged path.
	var top := global_position + Vector3(randf_range(-2.0, 2.0), 16.0, randf_range(-2.0, 2.0))
	for i in look.get("strokes", 3):
		get_tree().create_timer(i * 0.07, false).timeout.connect(func():
			var bolt := ARC.new()
			bolt.from = top
			bolt.to = global_position + Vector3(randf_range(-0.3, 0.3), -0.2, randf_range(-0.3, 0.3)) * radius * 0.3
			bolt.width = look.get("width", 0.16) * strength
			bolt.color = look.get("bolt", bolt.color)
			bolt.jitter = 0.05
			get_parent().add_child(bolt)
			light.light_energy = Settings.flash(6.0)   # the light flickers with each stroke
			create_tween().tween_property(light, "light_energy", 0.0, 0.12))
	# Short crackles jumping along the ground.
	for i in int(look.get("crackles", 5) * strength):
		var angle := randf() * TAU
		var crackle := ARC.new()
		crackle.from = global_position
		crackle.to = global_position + Vector3(cos(angle), randf_range(0.0, 0.25), sin(angle)) * radius * randf_range(0.5, 1.0)
		crackle.width = look.get("crackle_width", 0.06)
		crackle.color = look.get("bolt", crackle.color)
		get_parent().add_child(crackle)
	var glints := _particles(int(14 * strength), 0.35, look.get("glints", Color(1.0, 1.0, 0.7)), 0.05)
	glints.direction = Vector3.UP
	glints.spread = 180.0
	glints.gravity = Vector3.ZERO
	glints.initial_velocity_min = radius * 3.0
	glints.initial_velocity_max = radius * 6.0
	glints.damping_min = 8.0
	glints.damping_max = 12.0


## look: stone (the rocks' colour), stone_glow (they glow this colour, as molten), chunk (a rock's
## size, 0.3 m), dust (its colour).
func _earth(strength: float, look := {}) -> void:
	# Chunks of rock thrown up, and a low ring of dust rolling outward.
	var rocks := _particles(int(radius * 9 * strength) + 8, 1.1, Color(0.5, 0.42, 0.34), 0.0, false)
	var chunk := BoxMesh.new()
	chunk.size = Vector3.ONE * look.get("chunk", 0.3)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = look.get("stone", Color(0.5, 0.42, 0.34))
	stone.roughness = 1.0
	if look.has("stone_glow"):
		stone.emission_enabled = true
		stone.emission = look["stone_glow"]
		stone.emission_energy_multiplier = 1.6
	chunk.material = stone
	rocks.mesh = chunk
	rocks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING   # around whatever comes up in the middle
	rocks.emission_ring_axis = Vector3.UP
	rocks.emission_ring_radius = radius * 0.55
	rocks.emission_ring_inner_radius = radius * 0.35
	rocks.emission_ring_height = 0.1
	rocks.direction = Vector3.UP
	rocks.spread = 35.0
	rocks.gravity = Vector3(0, -18.0, 0)
	rocks.initial_velocity_min = 4.0 + radius * 0.8
	rocks.initial_velocity_max = 8.0 + radius * 1.5
	rocks.scale_amount_min = 0.5
	rocks.scale_amount_max = 1.8
	var dust := _particles(int(radius * 9 * strength) + 8, 1.4, Color(0.62, 0.52, 0.4, 0.8), 0.42, false, false)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = radius * 0.6
	dust.emission_ring_inner_radius = radius * 0.4
	dust.emission_ring_height = 0.1
	dust.direction = Vector3.UP
	dust.spread = 88.0
	dust.flatness = 0.9
	dust.gravity = Vector3(0, 0.4, 0)
	dust.initial_velocity_min = radius * 1.2
	dust.initial_velocity_max = radius * 2.4
	dust.damping_min = 2.0
	dust.damping_max = 3.5
	var cloud: Color = look.get("dust", Color(0.66, 0.56, 0.44, 0.8))
	dust.color_ramp = _fade(cloud, Color(cloud, 0.0))
