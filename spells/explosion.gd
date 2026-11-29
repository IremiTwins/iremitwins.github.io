extends "res://spells/burst_layers.gd"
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
## The tables and shared layers are in spells/burst_layers.gd.


func _ready() -> void:
	sparks.color = spark_tint
	sparks.initial_velocity_min = radius
	sparks.initial_velocity_max = radius * 2.7
	sparks.amount = clampi(int(radius * 16.0), 8, 64)
	sparks.lifetime_randomness = 0.6   # so they do not all wink out together
	sparks.emitting = true

	light.light_color = tint
	light.omni_range = radius * 3.3
	light.light_energy = clampf(radius * 2.0, 1.0, 5.0)

	# Each burst needs its own copy of the flash material so that fading one
	# does not fade the others.
	var material: StandardMaterial3D = flash.mesh.surface_get_material(0).duplicate()
	material.albedo_color = Color(tint.r, tint.g, tint.b, flash_strength)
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


## Embers drifting up: look's count (14), spread (40 degrees) and speed (2 m/s at most).
func _embers(strength: float, look := {}) -> void:
	var embers := _particles(int(look.get("count", 14) * strength) + 4, 1.4, Color(1.0, 0.6, 0.15), 0.07)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = radius * 0.5
	embers.direction = Vector3.UP
	embers.spread = look.get("spread", 40.0)
	embers.gravity = Vector3(0, 1.2, 0)
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = look.get("speed", 2.0)
	embers.color_ramp = _fade(Color(1.0, 0.85, 0.4), Color(1.0, 0.25, 0.0, 0.0))


## Something falling over the whole area from a few metres up: rain by default; blizzard's
## snow and hail's ice stones are the same with other look keys. look: color, fall (times as
## fast, 1), stretch (how long each piece is, times its width, 10), size (0.055), spread (4 degrees).
func _downpour(strength: float, look := {}) -> void:
	var fall: float = look.get("fall", 1.0)
	var rain := _particles(clampi(int(radius * 40.0 * strength), 40, 160), 0.5, Color.WHITE, look.get("size", 0.055), false, false)
	(rain.mesh as SphereMesh).height *= look.get("stretch", 10.0)
	rain.particle_flag_align_y = true
	rain.explosiveness = 0.0   # it keeps falling for a while, not all at once
	rain.lifetime = 0.45 / fall   # slower pieces live longer, so they still reach the ground
	rain.one_shot = false
	rain.position.y = 3.5   # low enough that the streaks fall against the trees and ground, not the sky
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(radius * 1.3, 0.5, radius * 1.3)
	rain.direction = Vector3.DOWN
	rain.spread = look.get("spread", 4.0)
	rain.gravity = Vector3(0, -20.0, 0) * fall
	rain.initial_velocity_min = 8.0 * fall
	rain.initial_velocity_max = 10.0 * fall
	rain.color = look.get("color", Color(0.35, 0.55, 0.95, 0.9))
	get_tree().create_timer(0.9, false).timeout.connect(func(): if is_instance_valid(rain): rain.emitting = false)


## Shockwave rings racing out one after another: look's rings (2), color, reach (times the burst's, 1.6).
func _shockwave(strength: float, look := {}) -> void:
	var colour: Color = look.get("color", Color(1, 1, 1, 0.9))
	for i in look.get("rings", 2):
		get_tree().create_timer(i * 0.09, false).timeout.connect(func():
			if is_inside_tree():
				_ring(colour, radius * look.get("reach", 1.6) * strength * (1.0 - i * 0.12), 0.35 + i * 0.12))


## Stone chunks dragged in from all round to the centre, shrinking as they arrive (lodestone):
## look's stone (their colour), glow (their glow), reach (times the burst's, 1.3), time (0.55 s).
func _pull(strength: float, look := {}) -> void:
	var reach: float = radius * look.get("reach", 1.3)
	var time: float = look.get("time", 0.55)
	var chunks := _particles(clampi(int(radius * 10.0 * strength), 10, 36), time, Color.WHITE, 0.0)
	var chunk := BoxMesh.new()
	chunk.size = Vector3.ONE * 0.22
	var stone := StandardMaterial3D.new()
	stone.albedo_color = look.get("stone", Color(0.3, 0.26, 0.3))
	stone.emission_enabled = true
	stone.emission = look.get("glow", Color(0.7, 0.5, 1.0))
	stone.emission_energy_multiplier = 1.4
	chunk.material = stone
	chunks.mesh = chunk
	chunks.lifetime_randomness = 0.0   # they all arrive together
	chunks.explosiveness = 0.9
	chunks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	chunks.emission_ring_axis = Vector3.UP
	chunks.emission_ring_radius = reach
	chunks.emission_ring_inner_radius = reach * 0.7
	chunks.emission_ring_height = 1.2
	chunks.gravity = Vector3.ZERO
	chunks.initial_velocity_min = 0.0
	chunks.initial_velocity_max = 0.3
	chunks.radial_accel_min = -2.2 * reach / (time * time)   # from the ring to the middle in about `time`
	chunks.radial_accel_max = -1.8 * reach / (time * time)
	chunks.angular_velocity_min = -360.0
	chunks.angular_velocity_max = 360.0
	chunks.scale_amount_min = 0.6
	chunks.scale_amount_max = 1.6


## A billowing cloud that rises and spreads (steam): big soft puffs of solid colour, look's color.
func _plume(strength: float, look := {}) -> void:
	var colour: Color = look.get("color", Color.WHITE)
	var puffs := _particles(clampi(int(radius * 6.0 * strength), 8, 20), 2.2, Color.WHITE, 0.55, false, false)
	puffs.explosiveness = 0.7
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = radius * 0.4
	puffs.direction = Vector3.UP
	puffs.spread = 30.0
	puffs.gravity = Vector3(0, 1.6, 0)
	puffs.initial_velocity_min = 2.0
	puffs.initial_velocity_max = 4.5 + radius * 0.4
	puffs.damping_min = 0.8
	puffs.damping_max = 1.5
	puffs.scale_amount_min = 0.8
	puffs.scale_amount_max = 1.4 + radius * 0.3
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.4))
	swell.add_point(Vector2(0.3, 1.0))
	swell.add_point(Vector2(1.0, 1.6))
	puffs.scale_amount_curve = swell
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	ramp.colors = PackedColorArray([Color(colour, 0.0), Color(colour, 0.85), Color(colour, 0.0)])
	puffs.color_ramp = ramp


## look: ice (the spikes' colour), ice_glow (their glow), spikes (times as many), lean (times as far
## out they lean), tall (times as tall), stand (0.75 s: how long they stand before sinking), mist
## (its colour), shatter_at (0.8 s: when they shatter).
func _frost(strength: float, look := {}) -> void:
	# Spikes of ice shoot out of the ground in a ring, lean outward, stand a moment, then sink.
	var ice := StandardMaterial3D.new()
	ice.albedo_color = look.get("ice", Color(0.72, 0.9, 1.0, 0.85))
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.emission_enabled = true
	ice.emission = look.get("ice_glow", Color(0.35, 0.6, 0.9))
	ice.roughness = 0.15
	var count := clampi(int(radius * 3.5 * strength * look.get("spikes", 1.0)), 5, 24)
	for i in count:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = randf_range(0.12, 0.26) * (0.6 + radius * 0.2)
		cone.height = randf_range(0.8, 1.7) * (0.6 + radius * 0.25) * strength * look.get("tall", 1.0)
		cone.radial_segments = 5
		cone.rings = 1
		cone.material = ice
		spike.mesh = cone
		var angle := TAU * (i + randf() * 0.6) / count
		var out := Vector3(cos(angle), 0, sin(angle))
		var distance := radius * randf_range(0.25, 0.8)
		spike.position = out * distance + Vector3.UP * (cone.height * 0.5 - 0.3)
		spike.rotation = Vector3(out.z, 0, -out.x) * randf_range(0.2, 0.6) * look.get("lean", 1.0)   # lean away from the centre
		add_child(spike)
		var delay := distance / radius * 0.12   # the ring of ice spreads outward
		var tween := create_tween()
		tween.tween_property(spike, "scale", Vector3.ONE, 0.09).from(Vector3(0.6, 0.02, 0.6)).set_delay(delay).set_ease(Tween.EASE_OUT)
		tween.tween_interval(look.get("stand", 0.75))
		tween.tween_property(spike, "scale", Vector3(0.3, 0.0, 0.3), 0.35).set_ease(Tween.EASE_IN)
		tween.tween_callback(spike.queue_free)
	var snow := _particles(int(18 * strength), 1.3, Color.WHITE, 0.05)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = radius * 0.7
	snow.direction = Vector3.UP
	snow.spread = 70.0
	snow.gravity = Vector3(0, -1.5, 0)
	snow.initial_velocity_min = 1.0
	snow.initial_velocity_max = 3.0
	snow.color_ramp = _fade(Color(1, 1, 1, 0.95), Color(0.8, 0.92, 1.0, 0.0))
	# Cold mist that rolls out low along the ground.
	var mist := _particles(clampi(int(radius * 4.0 * strength), 6, 14), 1.6, Color.WHITE, 0.45, false, false)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = radius * 0.3
	mist.position.y = -0.05
	mist.direction = Vector3.UP
	mist.spread = 88.0
	mist.flatness = 0.95
	mist.gravity = Vector3(0, -0.2, 0)
	mist.initial_velocity_min = radius * 1.0
	mist.initial_velocity_max = radius * 1.8
	mist.damping_min = 1.5
	mist.damping_max = 2.5
	mist.scale_amount_min = 0.8
	mist.scale_amount_max = 1.4 + radius * 0.2
	var cold: Color = look.get("mist", Color(0.88, 0.95, 1.0, 0.5))
	mist.color_ramp = _fade(cold, Color(cold, 0.0))
	# When the spikes sink they shatter: chips of ice thrown up and out.
	get_tree().create_timer(look.get("shatter_at", 0.8), false).timeout.connect(func():
		if not is_inside_tree():
			return
		var chips := _particles(clampi(int(radius * 8.0 * strength), 8, 28), 0.75, Color.WHITE, 0.0, false)
		var chip := BoxMesh.new()
		chip.size = Vector3(0.07, 0.2, 0.07)
		chip.material = ice
		chips.mesh = chip
		chips.particle_flag_align_y = true
		chips.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		chips.emission_ring_axis = Vector3.UP
		chips.emission_ring_radius = radius * 0.6
		chips.emission_ring_inner_radius = radius * 0.2
		chips.emission_ring_height = 0.3
		chips.direction = Vector3.UP
		chips.spread = 55.0
		chips.gravity = Vector3(0, -14.0, 0)
		chips.initial_velocity_min = 2.5
		chips.initial_velocity_max = 4.5 + radius * 0.5
		chips.scale_amount_min = 0.6
		chips.scale_amount_max = 1.4)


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
			light.light_energy = 6.0   # the light flickers with each stroke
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
