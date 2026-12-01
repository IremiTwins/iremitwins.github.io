extends "res://spells/burst_layers.gd"
## The layers a burst uses only for blends (BLEND_LOOKS rows in spells/burst_layers.gd), split
## out of spells/explosion.gd, which adds the six essences' own signatures on top:
##   _embers     embers drifting up (firestorm; fire's own ball uses them too)
##   _downpour   something falling over the whole area: rain, blizzard's snow, hail's stones
##   _shockwave  rings racing out one after another (rupture, thunderclap, ice, rain, hail, boulder)
##   _pull       stone chunks dragged in to the middle (lodestone)
##   _plume      a billowing cloud rising (steam)
##   _flurry     snow whirling round the spot, rising and spreading (blizzard)
##   _crackle    a ring of sparks crackling on the ground after the burst (thunderclap, run 251)
## Each takes (strength, look) like a signature, so a BLEND_LOOKS row can name it.

## How long a flurry's snow whirls before it is gone, in seconds.
const FLURRY_TIME := 1.6
## A crackling ring (run 251): it starts as the shockwave passes and crackles this long.
const CRACKLE_DELAY := 0.2     ## seconds after the burst before the ring starts crackling
const CRACKLE_TIME := 1.2      ## seconds it crackles (each spark lives a blink, so it flickers)
const CRACKLE_SPARK_LIFE := 0.16   ## seconds one spark lasts
const CRACKLE_PER_METRE := 24.0     ## sparks alive at once per metre of the ring's radius
const CRACKLE_MOST := 90           ## never more sparks at once than this, however wide the burst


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


## A flurry: flakes of snow whirling round the spot, rising and spreading as they go, then
## thinning away (a blizzard; Nika, 2026-11-29: blizzard needed a better look).
## look's color (the flakes), count (how many, times the reach), turns (how many times round).
func _flurry(strength: float, look := {}) -> void:
	var spin := Node3D.new()
	add_child(spin)
	var flake := SphereMesh.new()
	flake.radius = 0.07 + radius * 0.012
	flake.height = flake.radius * 2.0
	flake.radial_segments = 5
	flake.rings = 2
	var snow := StandardMaterial3D.new()
	snow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow.albedo_color = look.get("color", Color(1.0, 1.0, 1.0, 0.95))
	flake.material = snow
	var count := clampi(int(radius * look.get("count", 10.0) * strength), 14, 60)
	for i in count:
		var piece := MeshInstance3D.new()
		piece.mesh = flake
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * i / count + randf() * 0.4
		var out := radius * randf_range(0.25, 0.65)
		piece.position = Vector3(cos(angle) * out, randf_range(0.0, radius * 0.4), sin(angle) * out)
		spin.add_child(piece)
		var spread := piece.position * Vector3(1.8, 1.0, 1.8) + Vector3.UP * randf_range(0.6, 1.4) * (0.6 + radius * 0.3)
		piece.create_tween().tween_property(piece, "position", spread, FLURRY_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	var turn := spin.create_tween().set_parallel()
	turn.tween_property(spin, "rotation:y", -TAU * look.get("turns", 1.6), FLURRY_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	turn.tween_property(snow, "albedo_color:a", 0.0, FLURRY_TIME * 0.5).set_delay(FLURRY_TIME * 0.5)
	turn.chain().tween_callback(spin.queue_free)


## A ring of short bright sparks crackling on the ground where the shockwave ended, for
## CRACKLE_TIME, flickering because each lives only a blink: look's color, reach (times the
## burst's radius, 1.5), size (0.035 m).
func _crackle(strength: float, look := {}) -> void:
	var reach: float = radius * look.get("reach", 1.2) * strength
	var count := clampi(int(reach * CRACKLE_PER_METRE), 16, CRACKLE_MOST)
	var sparks := _particles(count, CRACKLE_SPARK_LIFE, look.get("color", Color(1.0, 0.95, 0.6)), look.get("size", 0.03), false, false)   # solid, not added: added light washes out on sunlit ground
	sparks.name = "Crackle"
	(sparks.mesh as SphereMesh).height *= 6.0   # short streaks, not dots
	sparks.particle_flag_align_y = true
	sparks.one_shot = false
	sparks.explosiveness = 0.0
	sparks.lifetime_randomness = 0.6
	sparks.emitting = false
	sparks.position.y = -0.1   # bursts are centred a little above the ground; the ring hugs it
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = reach
	sparks.emission_ring_inner_radius = reach * 0.85
	sparks.emission_ring_height = 0.0
	sparks.direction = Vector3.UP
	sparks.spread = 70.0   # every which way off the ground: a crackle, not a fountain
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.4
	sparks.initial_velocity_max = 1.4
	sparks.color_ramp = _fade(Color(1.0, 1.0, 1.0, 1.0), Color(0.6, 0.8, 1.0, 0.0))   # white-hot to a cold blue as it dies
	get_tree().create_timer(CRACKLE_DELAY, false).timeout.connect(func():
		if is_instance_valid(sparks):
			sparks.emitting = true)
	get_tree().create_timer(CRACKLE_DELAY + CRACKLE_TIME, false).timeout.connect(func():
		if is_instance_valid(sparks):
			sparks.emitting = false)
