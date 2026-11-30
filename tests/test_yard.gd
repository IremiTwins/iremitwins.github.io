extends SceneTree
# Checks the training yard (main.tscn, F2) looks like the same game as the forest: the same
# sky, light and grade (world/atmosphere.gd), a ring of the forest's trees and rocks round
# its edge (world/yard.gd), stone blocks, and nothing in the ring on the open ground.
#   godot --headless --path . -s tests/test_yard.gd
const Yard = preload("res://world/yard.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1

func _initialize() -> void:
	Spellbook.use_saves = false
	Game.mode = "sandbox"
	var yard: Node = load("res://main.tscn").instantiate()
	root.add_child(yard)
	for i in 10: await physics_frame
	var env_node: WorldEnvironment = yard.get_node("WorldEnvironment")
	var forest_env := Atmosphere_build()
	check("the yard has the forest's sky, light and grade", env_node.environment != null and env_node.get_script() == load("res://world/atmosphere.gd"))
	check("...the same tonemapping and fog", env_node.environment.tonemap_mode == forest_env.tonemap_mode and env_node.environment.fog_enabled == forest_env.fog_enabled)
	var sun: DirectionalLight3D = yard.get_node("Sun")
	check("...and the same warm sun", sun.light_color.is_equal_approx(load("res://world/atmosphere.gd").SUN_COLOR))
	var ring: Array = [yard.get_node("Trees"), yard.get_node("Rocks")]
	var count := 0
	var nearest := INF
	for holder in ring:
		for model in holder.get_children():
			count += 1
			nearest = minf(nearest, Vector2(model.position.x, model.position.z).length())
	check("a ring of trees and rocks round the edge", count == Yard.TREES + Yard.ROCKS, str(count))
	check("...kept off the open ground", nearest >= Yard.RING_NEAR - 0.01, "%.1f" % nearest)
	var block: MeshInstance3D = yard.get_node("Wall/MeshInstance3D")
	var material = block.mesh.material
	check("the blocks are stone", material is ShaderMaterial and material.shader.resource_path.ends_with("yard_stone.gdshader"))
	yard.queue_free()
	for i in 5: await physics_frame
	print("yard: %d failures" % failures)
	quit(1 if failures > 0 else 0)

func Atmosphere_build() -> Environment:
	return load("res://world/atmosphere.gd").build()
