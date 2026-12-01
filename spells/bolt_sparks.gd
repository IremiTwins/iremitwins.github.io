class_name BoltSparks
extends RefCounted
## Sparks that crackle off a bolt carrying lightning (run 214): tiny jagged streaks thrown
## out sideways and left behind along its path, so a lightning seal reads as lightning while
## it is still flying. One particle emitter on the bolt, unlit, no light: one draw call.

const CRACKLE := ["lightning", "plasma", "stormpool", "thunderclap"]   ## the elements whose bolts crackle
const AMOUNT := 36                  ## sparks alive at once
const LIFE := 0.18                  ## seconds each spark lasts
const LENGTH := 0.32                ## metres long
const THICK := 0.03                 ## metres across
const SPEED := Vector2(2.5, 6.0)    ## metres a second they shoot out at, least to most
const HOT := 0.65                   ## how near SPARK_WHITE a spark is when it starts (0 = the bolt's colour)
const SPARK_WHITE := Color(0.85, 0.95, 1.0)   ## the blue-white a spark starts as: it stands out on the sand and the glow


## Gives `bolt` its crackle if its `element` is one of CRACKLE. Returns the emitter, or null.
static func attach(bolt: Node3D, element: String, color: Color) -> CPUParticles3D:
	if not element in CRACKLE:
		return null
	var streak := BoxMesh.new()
	streak.size = Vector3(THICK, LENGTH, THICK)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.disable_fog = true
	streak.material = material
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.mesh = streak
	sparks.amount = AMOUNT
	sparks.lifetime = LIFE
	sparks.explosiveness = 0.0
	sparks.randomness = 1.0
	sparks.local_coords = false   # left behind along the path
	sparks.particle_flag_align_y = true   # each streak points the way it shoots
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = SPEED.x
	sparks.initial_velocity_max = SPEED.y
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(color.lerp(SPARK_WHITE, HOT), 1.0))
	fade.set_color(1, Color(color, 0.0))
	sparks.color_ramp = fade
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.add_child(sparks)
	return sparks
