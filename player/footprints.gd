class_name Footprints
extends MultiMeshInstance3D
## Footprints and scuffs in the dirt where the mage (or the Knight) runs and dodges, fading
## away (run 162). One MultiMesh for all of them, so the whole trail is one draw call; the
## oldest print is reused when there are MAX. The player passes its movement each physics
## frame (`follow`, from `MageMove.steps` in player/mage_move.gd): running leaves a print every
## PRINT_EVERY metres, left and right in turn; a dodge leaves long scuffs. Walking leaves none.
## Drawn with player/footprint.gdshader, like the contact shadow.

const MAX := 24                    ## prints on the ground at once; the oldest goes first
const LIFE := 5.0                  ## seconds a print takes to fade away
const STRENGTH := 0.5             ## how dark a fresh print is (0 = none)
const PRINT_SIZE := Vector2(0.17, 0.3)   ## a footprint, metres across and along
const SCUFF_SIZE := Vector2(0.32, 0.75)   ## a dodge's scuff, metres across and along
const SIDE := 0.11                 ## how far left or right of the middle a foot lands, metres
const RUN_PACE := 2.5              ## metres a second: faster than this leaves prints (walking does not)
const PRINT_EVERY := 0.75          ## metres between prints while running
const SCUFF_EVERY := 1.1           ## metres between scuffs while dodging
const COLOR := Color(0.16, 0.11, 0.07)    ## damp dirt
const SHADER := preload("res://player/footprint.gdshader")

var count := MAX                     ## prints this trail keeps (the creatures' shared trail keeps more; set before it is added)
var faint := 1.0                     ## times STRENGTH (and the place's own): the creatures' prints are fainter
var _born: PackedFloat32Array = []   ## when each print was made (seconds; -1 = never)
var _places: Array[Transform3D] = []  ## where each print lies (kept here too: a headless MultiMesh keeps nothing)
var _alphas: PackedFloat32Array = [] ## how dark each print is now
var _next := 0                       ## the print to reuse next
var _left := false                   ## which foot comes next
var _clock := 0.0                    ## seconds the game has run (stops while it is paused)
var _gone := 0.0                     ## metres run since the last print
var _look := {"color": COLOR, "strength": STRENGTH, "life": LIFE}   ## these, or the place's own (a biome's "prints": snow's, run 203)


## Each physics frame, from the player: leaves a print every PRINT_EVERY metres while running on
## the ground, a scuff every SCUFF_EVERY while dodging.
func follow(delta: float, feet: Vector3, velocity: Vector3, on_floor: bool, dodging: bool) -> void:
	var pace := Vector2(velocity.x, velocity.z).length()
	if not on_floor or (pace < RUN_PACE and not dodging):
		_gone = 0.0
		return
	_gone += pace * delta
	if _gone >= (SCUFF_EVERY if dodging else PRINT_EVERY):
		_gone = 0.0
		stamp(feet, velocity, dodging)


## A trail for `player`, in the world (not turning with the mage).
static func attach(player: Node3D) -> Footprints:
	var prints := Footprints.new()
	prints.name = "Footprints"
	player.add_child(prints)
	return prints


func _ready() -> void:
	_look.merge(Biomes.now().get("prints", {}), true)
	_look["strength"] = _look["strength"] * faint
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	var material := ShaderMaterial.new()
	material.shader = SHADER
	quad.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	_born.resize(count)
	_places.resize(count)
	_alphas.resize(count)
	for i in count:
		_born[i] = -1.0
		_place(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_fade(i, 0.0)


## Where print `i` lies, and how dark it is now (0 = gone).
func place_of(i: int) -> Transform3D:
	return _places[i]


func alpha_of(i: int) -> float:
	return _alphas[i]


func _place(i: int, where: Transform3D) -> void:
	_places[i] = where
	multimesh.set_instance_transform(i, where)


func _fade(i: int, alpha: float) -> void:
	_alphas[i] = alpha
	multimesh.set_instance_color(i, Color(_look["color"], alpha))


## Leaves a print at `feet` (the player's position on the ground), heading along `way` (flat).
## `scuff`: a dodge's long smear instead of a foot.
func stamp(feet: Vector3, way: Vector3, scuff := false) -> void:
	way.y = 0.0
	if way.length() < 0.01 or _look["strength"] <= 0.0:
		return
	way = way.normalized()
	var across := way.cross(Vector3.UP)
	var at := feet if scuff else feet + across * (SIDE if _left else -SIDE)
	_left = not _left
	var size := SCUFF_SIZE if scuff else PRINT_SIZE
	var basis := Basis(across * size.x, Vector3.UP, way * size.y)
	_place(_next, Transform3D(basis, at + Vector3.UP * 0.02))
	_fade(_next, _look["strength"])
	_born[_next] = _now()
	_next = (_next + 1) % count


## How many prints still show.
func showing() -> int:
	var n := 0
	for i in count:
		if _born[i] >= 0.0:
			n += 1
	return n


func _process(delta: float) -> void:
	_clock += delta
	var now := _now()
	for i in count:
		if _born[i] < 0.0:
			continue
		var age := now - _born[i]
		if age >= _look["life"]:
			_born[i] = -1.0
			_fade(i, 0.0)
		else:
			_fade(i, _look["strength"] * (1.0 - age / _look["life"]))


func _now() -> float:
	return _clock
