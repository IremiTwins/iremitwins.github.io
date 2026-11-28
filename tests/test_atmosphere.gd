extends SceneTree
# Checks the forest's sky and air (world/atmosphere.gd): one home for the settings,
# a static sky shader, fog that matches the horizon, tonemapping and a grade.
#   godot --headless --path . -s tests/test_atmosphere.gd
const Atmosphere = preload("res://world/atmosphere.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	var env: Environment = Atmosphere.build()
	var mat := env.sky.sky_material as ShaderMaterial
	check("the sky is drawn by the sky shader", mat != null and mat.shader.resource_path == "res://world/sky.gdshader")
	check("the sky shader never reads TIME, so the lighting is baked from it once",
		not mat.shader.code.contains("TIME"))
	check("the fog takes the horizon colour, so far trees fade into the sky",
		env.fog_enabled and env.fog_light_color == mat.get_shader_parameter("horizon_color"))
	check("the clouds stay clear of fog", env.fog_sky_affect == Atmosphere.FOG_SKY_AFFECT)
	check("highlights are tonemapped, not clipped", env.tonemap_mode != Environment.TONE_MAPPER_LINEAR)
	var grade := env.adjustment_color_correction as GradientTexture1D
	check("a colour grade is applied", env.adjustment_enabled and grade != null and grade.gradient.get_point_count() == Atmosphere.GRADE.size())
	var dark: Color = grade.gradient.sample(0.0)
	var light: Color = grade.gradient.sample(1.0)
	check("...shadows lean cool and highlights lean warm", dark.b > dark.r and light.r > light.b, "%s %s" % [dark, light])

	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(10)
	var we := scene.get_node("WorldEnvironment") as WorldEnvironment
	check("the forest scene uses the atmosphere script", we.get_script() == Atmosphere)
	check("...and its environment is built at start", we.environment != null and we.environment.sky != null)
	scene.queue_free()
	await frames(5)
	print("FAILURES: ", failures)
	quit(failures)
