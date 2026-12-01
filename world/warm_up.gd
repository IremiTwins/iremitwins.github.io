class_name WarmUp
extends Node3D
## Shader warm-up (Nika, 2026-11-29: "there's always a big lag when I do something new").
## A browser builds each shader the first time something using it is drawn, and stalls while
## it does. So once a visit, while the title screen is up, one of everything a fight shows
## (every element's burst, every ground patch, a bolt (crackling), a fuse, shards, the bits of a hit, a
## mana spark, a spawn's earth, an ember's glow on the ground, a fragment's column of light) is set off for a moment in the forest itself, with its own
## sky and lights, far off under the title's dark left side, then cleared away. No sound, no
## shake. Started by ui/overlay.gd when the menu first shows.

const DEPTH := 45.0              ## metres from the camera: small and in the haze
const AT := Vector2(0.2, 0.45)   ## where on the screen, as a share of its size (behind the title's cards, left)
const SIZE := 0.35               ## each burst's reach, in metres
const GAP := 0.6                 ## metres between them
const TIME := 1.5                ## seconds it all stays before it is cleared
const BURST := preload("res://spells/explosion.tscn")
const BOLT := preload("res://spells/bolt.tscn")
const FUSE := preload("res://spells/fuse.gd")
const SHARDS := preload("res://spells/shards.gd")
const MANA_SPARK := preload("res://spells/mana_spark.gd")

static var done := false   ## once per visit


## Warms up in `world` (the forest) if it has not been done this visit. Returns the node, or null.
static func start(world: Node3D) -> WarmUp:
	if done or world == null or not world.is_inside_tree():
		return null
	var camera := world.get_viewport().get_camera_3d()
	if camera == null:
		return null
	done = true
	var warm := WarmUp.new()
	warm.name = "WarmUp"
	warm.process_mode = Node.PROCESS_MODE_ALWAYS   # the menu pauses the game; this still has to draw
	world.add_child(warm)
	# Out along the line through that point of the screen: DEPTH out, or just short of
	# whatever the line meets first (hidden inside a hill, nothing would be drawn or built).
	var screen := world.get_viewport().get_visible_rect().size
	var from := camera.project_ray_origin(screen * AT)
	var along := camera.project_ray_normal(screen * AT)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + along * DEPTH, 1))
	warm.global_position = from + along * DEPTH if hit.is_empty() else hit["position"] - along * 1.5
	warm._set_off(camera)
	warm.get_tree().create_timer(TIME, true).timeout.connect(warm._clear)
	return warm


func _set_off(camera: Camera3D) -> void:
	var across := camera.global_basis.x
	var elements: Array = Elements.INFO.keys()
	for i in elements.size():
		var burst := BURST.instantiate()
		burst.radius = SIZE
		burst.tint = Elements.INFO[elements[i]]["color"]
		burst.element = elements[i]
		burst.position = across * GAP * (i % 7) + Vector3.UP * GAP * (i / 7)
		add_child(burst)
	var down := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 20.0, global_position + Vector3.DOWN * 60.0, 1)
	var below := get_world_3d().direct_space_state.intersect_ray(down)
	var ground = below.get("position")
	if ground != null:
		var k := 0
		for kind in Zone.KINDS:
			var zone := Zone.new()
			zone.kind = kind
			zone.radius = SIZE
			add_child(zone)
			zone.global_position = ground + across * GAP * k
			k += 1
		SpawnDirt.show(self, ground, 0.3)
	var bolt := BOLT.instantiate()
	bolt.element = "lightning"   # run 214: its crackle too
	bolt.tint = Elements.INFO["lightning"]["color"]
	bolt.target = global_position + across * 50.0
	bolt.position = Vector3.UP * GAP * 3.0
	add_child(bolt)
	bolt.set_physics_process(false)   # it stays put and lands nowhere
	var fuse := FUSE.new()
	fuse.radius = SIZE
	fuse.time = TIME * 2.0
	add_child(fuse)
	var shards := SHARDS.new()
	add_child(shards)
	var spark := MANA_SPARK.new()
	spark.to = self
	add_child(spark)
	SkeletonLook.hit_spark(self, Color(1.0, 0.9, 0.4))
	var beam := Fragment.column(Color.WHITE)   # run 217: a seal fragment's column of light
	beam.position += across * GAP * 2.0
	add_child(beam)
	for row in KindFx.FX.values():   # run 209: the glow under an ember
		if row.has("pool"):
			var glow := KindFx.ground_glow(row["pool"])
			glow.position += Vector3.UP * GAP * 2.0
			add_child(glow)


## Takes everything away, and whatever it left in the forest (ground marks, bits).
func _clear() -> void:
	for mark in get_tree().get_nodes_in_group("burst_mark"):
		if mark.get_parent() == self:
			mark.queue_free()
	queue_free()
