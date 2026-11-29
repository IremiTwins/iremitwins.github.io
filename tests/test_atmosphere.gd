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
	# Shafts of sunlight (run 39): one multimesh of crossed cards, slanted the way the sun shines.
	var shafts: Array = scene.find_children("*", "LightShafts", true, false)
	check("the forest has shafts of sunlight", shafts.size() == 1 and shafts[0].multimesh.instance_count == LightShafts.COUNT * 2)
	if shafts.size() == 1:
		var down: Vector3 = shafts[0].sun_direction.normalized()
		var one := LightShafts.card_basis(down, 0)
		var two := LightShafts.card_basis(down, 1)
		check("...slanted along the sunlight", one.y.normalized().dot(-down) > 0.99 and two.y.normalized().dot(-down) > 0.99)
		check("...as two cards at right angles", absf(one.x.dot(two.x)) < 0.01)
	var shaft_code: String = load("res://world/light_shafts.gdshader").code
	var fragment_part := shaft_code.substr(shaft_code.find("void fragment"))
	check("...and their shader keeps INSTANCE_ID out of the fragment (it fails to compile there in the web renderer)", not fragment_part.contains("INSTANCE_ID"))
	# Run 81: the forest's sun takes its warm colour and soft shadows from the atmosphere.
	var sun := scene.get_node("Sun") as DirectionalLight3D
	check("the sun is warm and its shadows soft", sun.light_color == Atmosphere.SUN_COLOR and sun.shadow_blur > 1.0 and sun.shadow_enabled)
	scene.queue_free()
	await frames(5)
	print("FAILURES: ", failures)
	quit(failures)
