extends Node3D
## The Shatter mark's look: where a shattered creature falls, a crack of light and shards
## in the essence's colour fly out of it, just before its smaller burst. Only the picture;
## the rule is in sigil/spell_caster.gd ("shatter"). It removes itself when done.

const COUNT := 28             ## how many shards
const SPEED := 6.5            ## how fast they fly out, metres per second
const LIFE := 0.8             ## seconds a shard lasts
const FLASH := 2.6            ## the crack of light, at its brightest
const SHARD := Vector3(0.13, 0.38, 0.07)   ## a shard's size, metres
## A share of the shards are dark, so they read against the burst's own bright sparks
## (pale essences like lightning and frost were lost among them); the rest keep the
## essence's own colour.
const DARK := Color(0.09, 0.08, 0.11)
const DARK_SHARE := 0.4

var color := Color(0.43, 0.84, 0.77)


func _ready() -> void:
	var shards := CPUParticles3D.new()
	var mesh := PrismMesh.new()
	mesh.size = SHARD
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	shards.mesh = mesh
	shards.amount = COUNT
	shards.lifetime = LIFE
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.direction = Vector3.UP
	shards.spread = 75.0
	shards.initial_velocity_min = SPEED * 0.5
	shards.initial_velocity_max = SPEED
	shards.gravity = Vector3(0, -12.0, 0)
	shards.angular_velocity_min = -720.0
	shards.angular_velocity_max = 720.0
	shards.particle_flag_align_y = true
	shards.scale_amount_min = 0.6
	shards.scale_amount_max = 1.4
	# Each shard is either dark or the essence's colour (picked once), and all fade out together.
	var tones := Gradient.new()
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.set_offset(0, 0.0)
	tones.set_color(0, DARK)
	tones.set_offset(1, DARK_SHARE)
	tones.set_color(1, color)
	shards.color_initial_ramp = tones
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0.0))
	shards.color_ramp = fade
	shards.position.y = 0.6
	add_child(shards)
	shards.emitting = true
	var light := OmniLight3D.new()
	light.light_color = color.lerp(Color.WHITE, 0.3)
	light.omni_range = 4.0
	light.position.y = 0.8
	add_child(light)
	var tween := create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.35).from(Settings.flash(FLASH)).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(LIFE + 0.2, false).timeout
	queue_free()
