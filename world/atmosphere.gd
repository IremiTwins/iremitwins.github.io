extends WorldEnvironment
# Sky, air and colour for the forest: the one home for these settings.
# Change a number here to change the look; every one works in gl_compatibility
# (checked by picture, run 2).

# Sky (drawn by world/sky.gdshader)
const SKY_TOP := Color(0.24, 0.46, 0.80)       # colour straight up
const SKY_HORIZON := Color(0.78, 0.85, 0.86)   # colour at the horizon; the fog takes this colour
const SKY_GROUND := Color(0.30, 0.36, 0.30)    # below the horizon
const CLOUD_COVER := 0.46                      # 0 = clear sky, 1 = overcast
const CLOUD_SCALE := 1.6                       # smaller = bigger clouds

# Air: distance fades into the horizon colour
const FOG_DENSITY := 0.010                     # higher = far trees fade sooner
const FOG_SKY_AFFECT := 0.0                    # 0 keeps the sky and clouds clear of fog
const FOG_SUN_SCATTER := 0.18                  # warm haze when looking toward the sun
const FOG_HEIGHT := 6.0                        # extra ground haze below this height (metres)
const FOG_HEIGHT_DENSITY := 0.0                # how thick that ground haze gets (0 = none)

# Light and colour
const AMBIENT := Color(0.58, 0.68, 0.78)       # fill light in shadow
# The sun (the scene's DirectionalLight3D, set here so the look is in one place).
const SUN_COLOR := Color(1.0, 0.86, 0.64)       # warm afternoon sun
const SUN_ENERGY := 1.35
const SUN_SHADOW_BLUR := 1.6                   # softer shadow edges (1 = the engine's default)
const SUN_SHADOW_OPACITY := 0.92               # shadows a touch lighter, so the cool fill shows in them
const AMBIENT_ENERGY := 0.7
const TONEMAP := Environment.TONE_MAPPER_FILMIC # softens highlights instead of clipping them
const EXPOSURE := 1.0                          # overall brightness after tonemapping
const WHITE := 6.0                             # the brightness that becomes pure white
const CONTRAST := 1.10
const SATURATION := 1.12
const GLOW_INTENSITY := 0.6                    # bloom around bright spells
const GLOW_BLOOM := 0.06
const GLOW_THRESHOLD := 0.95
# Gentle grade: shadows lean cool, highlights lean warm. Each row is (input, output colour).
const GRADE := [
	[0.0, Color(0.0, 0.012, 0.035)],
	[0.5, Color(0.50, 0.50, 0.49)],
	[1.0, Color(1.0, 0.97, 0.90)],
]

func _ready() -> void:
	environment = build()
	for sun in get_parent().find_children("*", "DirectionalLight3D", false, false):
		light_sun(sun)


## Gives a sun the warm colour and soft shadows above.
static func light_sun(sun: DirectionalLight3D) -> void:
	sun.light_color = air("sun_color", SUN_COLOR)
	sun.light_energy = air("sun_energy", SUN_ENERGY)
	sun.shadow_blur = SUN_SHADOW_BLUR
	sun.shadow_opacity = SUN_SHADOW_OPACITY

## One of the place's air values (world/biomes.gd "air"), or the forest's (the constants above).
static func air(key: String, forest):
	return Biomes.now().get("air", {}).get(key, forest)


static func build() -> Environment:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/sky.gdshader")
	mat.set_shader_parameter("top_color", air("sky_top", SKY_TOP))
	mat.set_shader_parameter("horizon_color", air("sky_horizon", SKY_HORIZON))
	mat.set_shader_parameter("ground_color", air("sky_ground", SKY_GROUND))
	mat.set_shader_parameter("cloud_cover", air("cloud_cover", CLOUD_COVER))
	mat.set_shader_parameter("cloud_scale", CLOUD_SCALE)
	var sky := Sky.new()
	sky.sky_material = mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY   # static sky: lighting is baked from it once

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = air("ambient", AMBIENT)
	env.ambient_light_energy = AMBIENT_ENERGY

	env.tonemap_mode = TONEMAP
	env.tonemap_exposure = EXPOSURE
	env.tonemap_white = WHITE

	env.glow_enabled = true
	env.glow_intensity = GLOW_INTENSITY
	env.glow_bloom = GLOW_BLOOM
	env.glow_hdr_threshold = GLOW_THRESHOLD

	env.fog_enabled = true
	env.fog_light_color = air("sky_horizon", SKY_HORIZON)
	env.fog_density = air("fog_density", FOG_DENSITY)
	env.fog_sky_affect = FOG_SKY_AFFECT
	env.fog_sun_scatter = FOG_SUN_SCATTER
	env.fog_height = FOG_HEIGHT
	env.fog_height_density = FOG_HEIGHT_DENSITY

	env.adjustment_enabled = true
	env.adjustment_contrast = CONTRAST
	env.adjustment_saturation = air("saturation", SATURATION)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(GRADE.map(func(r): return r[0]))
	g.colors = PackedColorArray(GRADE.map(func(r): return r[1]))
	var tex := GradientTexture1D.new()
	tex.gradient = g
	tex.width = 256
	env.adjustment_color_correction = tex
	return env
