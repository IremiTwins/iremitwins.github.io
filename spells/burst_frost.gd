extends "res://spells/burst_extras.gd"
## Frost's signature, split out of spells/explosion.gd (loop run 155, a health run): spikes of
## ice out of the ground where a burst meets it, snow and a low cold mist, the spikes shattering
## into chips as they sink; in the air (no ground within FROST_REACH_DOWN of its reach) shards
## of ice flung out every way and a thin cold cloud instead (_frost_in_air). Ice, rupture and
## glacier use it through their BLEND_LOOKS rows. spells/explosion.gd extends this.

## look: ice (the spikes' colour), ice_glow (their glow), spikes (times as many), lean (times as far
## out they lean), tall (times as tall), stand (0.75 s: how long they stand before sinking), mist
## (its colour), shatter_at (0.8 s: when they shatter).
func _frost(strength: float, look := {}) -> void:
	# Spikes of ice shoot out of the ground in a ring, lean outward, stand a moment, then sink.
	# Only where the burst meets the ground (Nika, 2026-11-29: a hit in the air threw up the same
	# spikes, out of nothing): in the air it bursts into flying ice and a cold cloud instead.
	var floor_y = _floor_below(radius * FROST_REACH_DOWN + 0.6)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = look.get("ice", Color(0.72, 0.9, 1.0, 0.85))
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.emission_enabled = true
	ice.emission = look.get("ice_glow", Color(0.35, 0.6, 0.9))
	ice.roughness = 0.15
	var count := clampi(int(radius * 3.5 * strength * look.get("spikes", 1.0)), 5, 24) if floor_y != null else 0
	if floor_y == null:
		_frost_in_air(ice, strength, look)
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
		spike.position = out * distance + Vector3.UP * (floor_y + cone.height * 0.5 - 0.3)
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
	# Cold mist that rolls out low along the ground (none in the air: _frost_in_air has its own cloud).
	if floor_y != null:
		var mist := _particles(clampi(int(radius * 4.0 * strength), 6, 14), 1.6, Color.WHITE, 0.45, false, false)
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		mist.emission_sphere_radius = radius * 0.3
		mist.position.y = (floor_y if floor_y != null else 0.0) - 0.05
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
		if not is_inside_tree() or count == 0:   # no spikes, nothing to shatter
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
		chips.position.y = floor_y if floor_y != null else 0.0
		chips.direction = Vector3.UP
		chips.spread = 55.0
		chips.gravity = Vector3(0, -14.0, 0)
		chips.initial_velocity_min = 2.5
		chips.initial_velocity_max = 4.5 + radius * 0.5
		chips.scale_amount_min = 0.6
		chips.scale_amount_max = 1.4)


## How far below a frost burst the ground may be for spikes to rise from it, times its reach.
const FROST_REACH_DOWN := 0.8
## Flying ice from a frost burst in the air: how many shards per metre of reach (times 0.6, 8 to 20), and how far they fly (7 = their reach).
const AIR_SHARDS := 9.0
const AIR_SHARD_SPEED := 7.0


## The ground's height below the burst within `depth` metres, in the burst's own space, or null.
func _floor_below(depth: float):
	var from := global_position + Vector3.UP * 0.3
	var ray := PhysicsRayQueryParameters3D.create(from, global_position + Vector3.DOWN * depth, GROUND)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return null if hit.is_empty() else hit["position"].y - global_position.y


## Frost bursting in the air: shards of ice flung out every way, spinning, and a puff of
## cold that hangs a moment. No spikes: there is no ground for them.
func _frost_in_air(ice: StandardMaterial3D, strength: float, look: Dictionary) -> void:
	# Each shard a mesh of its own, thrown out on a tween (particles drew them too faintly here).
	var bright := ice.duplicate() as StandardMaterial3D   # solid and glowing, so they read against a bright sky
	bright.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	bright.emission_energy_multiplier = 1.8
	var shard := PrismMesh.new()
	shard.size = Vector3(0.16, 0.48, 0.16) * (0.7 + radius * 0.15)
	shard.material = bright
	var count := clampi(int(radius * AIR_SHARDS * strength * 0.6), 8, 20)
	for i in count:
		var piece := MeshInstance3D.new()
		piece.mesh = shard
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
		piece.look_at_from_position(Vector3.ZERO, out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT)
		piece.rotate_object_local(Vector3.RIGHT, -PI / 2.0)   # the prism's point along its flight
		add_child(piece)
		var far := out * radius * randf_range(0.8, 1.3) * AIR_SHARD_SPEED / 7.0
		var tween := piece.create_tween().set_parallel()
		tween.tween_property(piece, "position", far, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(piece, "position:y", far.y - 1.2, 0.5).set_delay(0.45).set_ease(Tween.EASE_IN)
		tween.tween_property(piece, "scale", Vector3.ONE * 0.05, 0.4).set_delay(0.55)
		tween.chain().tween_callback(piece.queue_free)
	var cloud := _particles(clampi(int(radius * 9.0), 12, 30), 1.2, Color.WHITE, 0.22, false, false)
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = radius * 0.45
	cloud.spread = 180.0
	cloud.gravity = Vector3(0, -0.4, 0)
	cloud.initial_velocity_min = radius * 0.6
	cloud.initial_velocity_max = radius * 1.4
	cloud.damping_min = 2.0
	cloud.damping_max = 3.0
	cloud.scale_amount_max = 1.3 + radius * 0.2
	var cold: Color = look.get("mist", Color(0.88, 0.95, 1.0, 0.55))
	cloud.color_ramp = _fade(Color(cold, cold.a * 0.6), Color(cold, 0.0))   # thin, so the shards show through
