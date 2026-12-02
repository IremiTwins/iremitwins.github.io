class_name KingEvents
extends RefCounted
## The Bone King's coming and going made into events (world/waves.gd calls them): when it
## rises, rock and dust are thrown up in gold, the ground cracks, a column of gold light
## stands where it came up, the ground shakes and big gold words say so; when it falls, a
## bigger burst of rock and a ring of dust, the column again, a kick of the camera and its
## own words. Everything is a picture and a sound: nothing here hurts or pushes anything.

const GOLD := Color(1.0, 0.8, 0.35)
const RISE_WORDS := "The Bone King rises"
const FALL_WORDS := "The Bone King falls"
const RISE_REACH := 3.5      ## the burst of rock where it comes up, in metres
const FALL_REACH := 4.5      ## and where it falls
const COLUMN_HEIGHT := 24.0  ## the column of gold light, in metres: tall, so it shows where the King is from anywhere in the clearing
const COLUMN_WIDTH := 2.6    ## its width at the ground (it narrows upwards)
const COLUMN_TIME := 2.0     ## seconds it takes to fade
const COLUMN_GLOW := 0.85    ## how bright it starts (0 to 1)
const BURST := preload("res://spells/explosion.tscn")
const HORN_DB := -4.0   ## how loud the horn as a boss rises (audio/make_sounds.py "horn")


## The King comes up out of the ground at `at`.
static func rise(world: Node, at: Vector3, mage: Node) -> void:
	_burst(world, at, "earth", RISE_REACH)
	_column(world, at)
	_words(mage, RISE_WORDS)
	world.get_tree().call_group("hud", "boss_arrives")   # the screen's edges darken a moment (ui/hud_boss.gd)
	if mage != null and mage.get("view") is MageCamera and not mage.get("dead"):
		mage.view.nudge_toward(at)   # and the camera turns part way toward it (player/mage_camera.gd, run 264)
	Sound.ui(world, "horn", HORN_DB)   # a low horn


## The King has fallen at `at`.
static func fall(world: Node, at: Vector3, mage: Node) -> void:
	_burst(world, at, "boulder", FALL_REACH)
	_column(world, at)
	_words(mage, FALL_WORDS)
	if mage != null and mage.get("shaker") != null:
		mage.shaker.kick("surge")


## A burst of `look` (an element's picture, in gold) with its sound; it shakes the camera if near.
static func _burst(world: Node, at: Vector3, look: String, reach: float) -> void:
	var burst := BURST.instantiate()
	burst.radius = reach
	burst.tint = GOLD
	burst.spark_tint = Color(1.3, 1.1, 0.6)
	burst.flash_strength = 0.5
	burst.element = look
	Elements.place(world, burst, at + Vector3.UP * 0.2)
	Sound.burst(world, look, at, reach)


## A column of gold light standing where the King came up or fell, fading out.
static func _column(world: Node, at: Vector3) -> void:
	var column := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = COLUMN_WIDTH * 0.15
	mesh.bottom_radius = COLUMN_WIDTH * 0.5
	mesh.height = COLUMN_HEIGHT
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.albedo_color = Color(GOLD, COLUMN_GLOW)
	mesh.material = glow
	column.mesh = mesh
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Elements.place(world, column, at + Vector3.UP * COLUMN_HEIGHT * 0.5)
	var tween := column.create_tween().set_parallel()
	tween.tween_property(column, "scale", Vector3(1.6, 1.0, 1.6), COLUMN_TIME).from(Vector3(0.3, 1.0, 0.3)).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "albedo_color:a", 0.0, COLUMN_TIME).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(column.queue_free)


## Big gold words in the middle of the screen (the HUD draws the mage's beat_pop).
static func _words(mage: Node, text: String) -> void:
	if mage != null and mage.get("beat_pop") != null:
		mage.beat_pop = {"text": text, "color": GOLD, "time": 1.0}
