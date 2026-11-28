extends Node3D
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
## Signatures (a blend shows the signatures of both its essences):
##   fire       a boiling ball of flame, then embers       frost      spikes of ice shoot out of the ground
##   water      a splash crown of droplets                 wind       a whirlwind
##   lightning  a bolt from the sky, flickering            earth      chunks of rock and a ring of dust
##
## Two shared layers are set per essence by a row in a table, so a new essence look is a
## row, not new code: FLARES (how the light flares and cools) and MARKS (what the burst
## leaves on the ground after everything else has gone). A blend uses the first of its
## essences that has a row.

const RING := preload("res://spells/fx/ring.gdshader")
const FIREBALL := preload("res://spells/fx/fireball.gdshader")
const WHIRL := preload("res://spells/fx/whirl.gdshader")
const ARC := preload("res://world/arc.gd")
const MARK := preload("res://spells/fx/ground_mark.gdshader")

## The light's flare, per essence: peak = how much brighter than usual it starts, end = the
## colour it cools to, time = seconds until it is out, flicker = how much it wavers (0 = steady).
## An essence with no row: a plain flash that is out in 0.4 s.
const FLARES := {
	"fire": {"peak": 1.8, "end": Color(1.0, 0.22, 0.04), "time": 0.8, "flicker": 0.35},
	"frost": {"peak": 1.5, "end": Color(0.35, 0.65, 1.0), "time": 0.55, "flicker": 0.0},
	"water": {"peak": 1.2, "end": Color(0.2, 0.5, 1.0), "time": 0.45, "flicker": 0.0},
	"wind": {"peak": 1.1, "end": Color(0.6, 1.0, 0.85), "time": 0.5, "flicker": 0.2},
	"lightning": {"peak": 2.2, "end": Color(0.55, 0.65, 1.0), "time": 0.35, "flicker": 0.6},
	"earth": {"peak": 1.1, "end": Color(0.85, 0.62, 0.38), "time": 0.6, "flicker": 0.0},
}
## What a burst leaves on the ground, per essence. pattern 0 = scorch with embers, 1 = rime
## with glints, 2 = wet ground with splash spots and a sheen, 3 = grass swept flat in a
## spiral, 4 = a burnt branching scar with a fading blue glow, 5 = cracked, churned ground
## (see spells/fx/ground_mark.gdshader). size = times the burst's reach, glow_time =
## seconds for the embers, glints or sheen to die, linger = seconds before it fades.
## An essence with no row leaves no mark.
const MARKS := {
	"fire": {"pattern": 0, "color": Color(0.04, 0.03, 0.025, 1.0), "glow": Color(1.0, 0.4, 0.06), "size": 0.95, "glow_time": 2.5, "linger": 4.0},
	"frost": {"pattern": 1, "color": Color(0.85, 0.94, 1.0, 0.75), "glow": Color(1.0, 1.0, 1.0), "size": 1.1, "glow_time": 3.0, "linger": 5.0},
	"water": {"pattern": 2, "color": Color(0.07, 0.09, 0.11, 0.7), "glow": Color(0.75, 0.88, 1.0), "size": 1.7, "glow_time": 2.0, "linger": 4.0},
	"wind": {"pattern": 3, "color": Color(0.95, 0.97, 0.78, 0.7), "glow": Color(1.0, 1.0, 1.0), "size": 1.25, "glow_time": 0.8, "linger": 3.0},
	"lightning": {"pattern": 4, "color": Color(0.05, 0.05, 0.07, 0.85), "glow": Color(0.6, 0.8, 1.0), "size": 1.3, "glow_time": 1.2, "linger": 4.0},
	"earth": {"pattern": 5, "color": Color(0.22, 0.15, 0.09, 0.8), "glow": Color(0.55, 0.45, 0.33), "size": 1.2, "glow_time": 0.1, "linger": 5.0},
}
const MARK_FADE := 1.5      ## seconds a mark takes to fade out at the end
const MAX_MARKS := 12       ## marks on the ground at once; the oldest goes when there are more
const GROUND := 16          ## physics layer of the level's own ground (marks lie only on that)

var radius := 3.0                      ## how far the burst reaches, in metres
var tint := Color(1.0, 0.6, 0.15)      ## its main colour
var spark_tint := Color.WHITE          ## multiplies the spark colours (white = fire colours)
var flash_strength := 0.5              ## how solid the flash starts out (0 to 1)
var element := ""                      ## which element it is ("" = a plain puff: flash and sparks only)
var life := 2.4                        ## seconds until it removes itself

@onready var sparks: CPUParticles3D = $Sparks
@onready var flash: MeshInstance3D = $Flash
@onready var light: OmniLight3D = $Light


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
		var essences: Array = [element] if parts.is_empty() else parts
		var strength := 1.0 if parts.is_empty() else 0.75   # a blend shows two signatures, each a little smaller
		for essence in essences:
			call("_" + essence, strength)
		_flare(_first_row(FLARES, essences))
		_ground_mark(_first_row(MARKS, essences))
		_smoke()
		get_tree().call_group("player", "shake", radius, global_position)

	await get_tree().create_timer(life, false).timeout
	queue_free()


# --- Signatures -------------------------------------------------------------------

func _fire(strength: float) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 24
	mesh.rings = 12
	ball.mesh = mesh
	var material := _shader(FIREBALL, {"hot": Color(1.0, 0.95, 0.6), "cool": Color(1.0, 0.28, 0.04)})
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	var size := radius * 1.5 * strength
	var tween := create_tween().set_parallel()
	tween.tween_property(ball, "scale", Vector3.ONE * size, 0.6).from(Vector3.ONE * size * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(ball, "position:y", radius * 0.35, 0.6)
	tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(ball.queue_free)
	# Embers that drift up after the ball has gone.
	var embers := _particles(int(14 * strength) + 4, 1.4, Color(1.0, 0.6, 0.15), 0.07)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = radius * 0.5
	embers.direction = Vector3.UP
	embers.spread = 40.0
	embers.gravity = Vector3(0, 1.2, 0)
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = 2.0
	embers.color_ramp = _fade(Color(1.0, 0.85, 0.4), Color(1.0, 0.25, 0.0, 0.0))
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


func _frost(strength: float) -> void:
	# Spikes of ice shoot out of the ground in a ring, lean outward, stand a moment, then sink.
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.72, 0.9, 1.0, 0.85)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.emission_enabled = true
	ice.emission = Color(0.35, 0.6, 0.9)
	ice.roughness = 0.15
	var count := clampi(int(radius * 3.5 * strength), 5, 14)
	for i in count:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = randf_range(0.12, 0.26) * (0.6 + radius * 0.2)
		cone.height = randf_range(0.8, 1.7) * (0.6 + radius * 0.25) * strength
		cone.radial_segments = 5
		cone.rings = 1
		cone.material = ice
		spike.mesh = cone
		var angle := TAU * (i + randf() * 0.6) / count
		var out := Vector3(cos(angle), 0, sin(angle))
		var distance := radius * randf_range(0.25, 0.8)
		spike.position = out * distance + Vector3.UP * (cone.height * 0.5 - 0.3)
		spike.rotation = Vector3(out.z, 0, -out.x) * randf_range(0.2, 0.6)   # lean away from the centre
		add_child(spike)
		var delay := distance / radius * 0.12   # the ring of ice spreads outward
		var tween := create_tween()
		tween.tween_property(spike, "scale", Vector3.ONE, 0.09).from(Vector3(0.6, 0.02, 0.6)).set_delay(delay).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.75)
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
	mist.color_ramp = _fade(Color(0.88, 0.95, 1.0, 0.5), Color(0.8, 0.9, 1.0, 0.0))
	# When the spikes sink they shatter: chips of ice thrown up and out.
	get_tree().create_timer(0.8, false).timeout.connect(func():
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


func _water(strength: float) -> void:
	# A crown of droplets thrown up and out, falling back in arcs.
	var drops := _particles(int(radius * 14 * strength) + 8, 0.95, Color(0.55, 0.78, 1.0), 0.09, false)
	drops.direction = Vector3.UP
	drops.spread = 38.0
	drops.gravity = Vector3(0, -16.0, 0)
	drops.initial_velocity_min = 4.0 + radius
	drops.initial_velocity_max = 7.0 + radius * 1.6
	drops.color_ramp = _fade(Color(0.75, 0.9, 1.0, 0.95), Color(0.3, 0.55, 1.0, 0.3))
	# And a column of water that jumps up in the middle and drops.
	var column := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.45, 0.7, 1.0, 0.55)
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
	_ring(Color(0.5, 0.75, 1.0, 0.8), radius * 1.5, 0.7)   # a second, slower ripple


func _wind(strength: float) -> void:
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
		var material := _shader(WHIRL, {"tint": Color(0.8, 1.0, 0.95, 0.75 - i * 0.25)})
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
	dust.color_ramp = _fade(Color(0.9, 1.0, 0.9, 0.8), Color(0.9, 1.0, 0.9, 0.0))


func _lightning(strength: float) -> void:
	# A bolt from the sky, three times in quick succession, each a different jagged path.
	var top := global_position + Vector3(randf_range(-2.0, 2.0), 16.0, randf_range(-2.0, 2.0))
	for i in 3:
		get_tree().create_timer(i * 0.07, false).timeout.connect(func():
			var bolt := ARC.new()
			bolt.from = top
			bolt.to = global_position + Vector3(randf_range(-0.3, 0.3), -0.2, randf_range(-0.3, 0.3)) * radius * 0.3
			bolt.width = 0.16 * strength
			bolt.jitter = 0.05
			get_parent().add_child(bolt)
			light.light_energy = 6.0   # the light flickers with each stroke
			create_tween().tween_property(light, "light_energy", 0.0, 0.12))
	# Short crackles jumping along the ground.
	for i in int(5 * strength):
		var angle := randf() * TAU
		var crackle := ARC.new()
		crackle.from = global_position
		crackle.to = global_position + Vector3(cos(angle), randf_range(0.0, 0.25), sin(angle)) * radius * randf_range(0.5, 1.0)
		crackle.width = 0.06
		get_parent().add_child(crackle)
	var glints := _particles(int(14 * strength), 0.35, Color(1.0, 1.0, 0.7), 0.05)
	glints.direction = Vector3.UP
	glints.spread = 180.0
	glints.gravity = Vector3.ZERO
	glints.initial_velocity_min = radius * 3.0
	glints.initial_velocity_max = radius * 6.0
	glints.damping_min = 8.0
	glints.damping_max = 12.0


func _earth(strength: float) -> void:
	# Chunks of rock thrown up, and a low ring of dust rolling outward.
	var rocks := _particles(int(radius * 9 * strength) + 8, 1.1, Color(0.5, 0.42, 0.34), 0.0, false)
	var chunk := BoxMesh.new()
	chunk.size = Vector3.ONE * 0.3
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.5, 0.42, 0.34)
	stone.roughness = 1.0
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
	dust.color_ramp = _fade(Color(0.66, 0.56, 0.44, 0.8), Color(0.66, 0.56, 0.44, 0.0))


# --- Shared layers ---------------------------------------------------------------------

## A ring that races outward, lying flat.
func _ring(color: Color, reach: float, time: float) -> void:
	var ring := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * reach * 2.0
	ring.mesh = quad
	var material := _shader(RING, {"tint": color})
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = -0.18   # bursts are centred a little above the ground; the ring hugs it
	add_child(ring)
	var tween := create_tween()
	tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(ring.queue_free)


## The light flares and cools as `row` (from FLARES) says; an empty row is a plain flash.
func _flare(row: Dictionary) -> void:
	if row.is_empty():
		create_tween().tween_property(light, "light_energy", 0.0, 0.4).set_ease(Tween.EASE_OUT)
		return
	var peak: float = light.light_energy * row["peak"]
	var flicker: float = row["flicker"]
	var tween := create_tween().set_parallel()
	tween.tween_property(light, "light_color", row["end"], row["time"]).from(Color(1.0, 0.97, 0.9))
	tween.tween_method(func(v: float): light.light_energy = peak * pow(1.0 - v, 2.0) * (1.0 + randf_range(-flicker, flicker)), 0.0, 1.0, row["time"])


## Leaves the mark in `row` (from MARKS) on the ground under the burst, if the ground is
## near enough. The mark belongs to the world, not the burst, so it outlives it.
func _ground_mark(row: Dictionary) -> void:
	if row.is_empty() or get_parent() == null:
		return
	var from := global_position + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, global_position + Vector3.DOWN * (radius * 0.8 + 0.5), GROUND)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var marks := get_tree().get_nodes_in_group("burst_mark")
	while marks.size() >= MAX_MARKS:   # the oldest goes; out of the group now, so a burst in the same frame does not count it
		var oldest: Node = marks.pop_front()
		oldest.remove_from_group("burst_mark")
		oldest.queue_free()
	var mark := MeshInstance3D.new()
	mark.add_to_group("burst_mark")
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0 * row["size"]
	mark.mesh = quad
	var material := _shader(MARK, {"tint": row["color"], "glow": row["glow"], "pattern": row["pattern"], "seed": randf() * 10.0, "grow": 0.0})
	material.render_priority = -1   # under the patches the element leaves (flames, ice), not over them
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mark)
	var up: Vector3 = hit["normal"]
	var side := up.cross(Vector3.FORWARD).normalized() if absf(up.z) < 0.99 else Vector3.RIGHT
	mark.global_transform = Transform3D(Basis(side, up, side.cross(up)), hit["position"] + up * 0.05)
	var tween := mark.create_tween().set_parallel()
	tween.tween_method(func(v: float): material.set_shader_parameter("grow", v), 0.0, 1.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(func(v: float): material.set_shader_parameter("heat", v), 1.0, 0.0, row["glow_time"])
	tween.tween_method(func(v: float): material.set_shader_parameter("fade", v), 0.0, 1.0, MARK_FADE).set_delay(row["linger"])
	tween.chain().tween_callback(mark.queue_free)


## The row of `table` for the first of `essences` that has one, or an empty row.
func _first_row(table: Dictionary, essences: Array) -> Dictionary:
	for essence in essences:
		if table.has(essence):
			return table[essence]
	return {}


## Smoke in the element's colour that outlasts everything else.
func _smoke() -> void:
	var grey := tint.lerp(Color(0.62, 0.62, 0.64), 0.6)
	var smoke := _particles(clampi(int(radius * 5.0), 6, 16), 1.9, grey, 0.5, false, false)
	smoke.explosiveness = 0.85
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = radius * 0.45
	smoke.direction = Vector3.UP
	smoke.spread = 60.0
	smoke.gravity = Vector3(0, 0.9, 0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 1.4
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.6 + radius * 0.25
	var swell := Curve.new()   # puffs swell quickly, then thin away
	swell.add_point(Vector2(0.0, 0.35))
	swell.add_point(Vector2(0.25, 1.0))
	swell.add_point(Vector2(1.0, 1.25))
	smoke.scale_amount_curve = swell
	smoke.color_ramp = _fade(Color(grey.r, grey.g, grey.b, 0.36), Color(grey.r, grey.g, grey.b, 0.0))


## A one-shot puff of ball-shaped particles, already added and started.
## `glow` = drawn additively (light) rather than as solid matter.
func _particles(amount: int, lifetime: float, color: Color, size: float, glow := true, shrink := true) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(amount, 1)
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.lifetime_randomness = 0.5
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if size > 0.0:
		var ball := SphereMesh.new()
		ball.radius = size
		ball.height = size * 2.0
		ball.radial_segments = 6
		ball.rings = 3
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		if glow:
			material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ball.material = material
		particles.mesh = ball
		particles.color = color
	if shrink:
		var curve := Curve.new()
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(1.0, 0.0))
		particles.scale_amount_curve = curve
	add_child(particles)
	particles.emitting = true
	return particles


func _fade(from: Color, to: Color) -> Gradient:
	var gradient := Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	return gradient


func _shader(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key in values:
		material.set_shader_parameter(key, values[key])
	return material
