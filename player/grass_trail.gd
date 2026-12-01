class_name GrassTrail
extends RefCounted
## Grass stays pressed flat for a moment where the hero has walked (run 254): the last few
## places the hero trod, each fading back over LIFE, handed to the grass's shader
## (world/model_foliage.gdshader, `grass_trail_0`..`3`; how flat is world/forest.gd GRASS_PRESS).

const POINTS := 4            ## places kept (the shader reads exactly this many)
const SPACING := 0.6         ## metres walked between one place and the next
const LIFE := 2.0            ## seconds a trodden place takes to spring back
const GLOBALS := ["grass_trail_0", "grass_trail_1", "grass_trail_2", "grass_trail_3"]

var places: Array = []       ## [Vector3, age in seconds], newest first
var _walked := 0.0
var _last := Vector3.INF


## One frame: the hero is at `at`, on the ground or not. Lays a new place every SPACING
## metres walked on the ground, ages the rest, and hands them to the shader.
func update(at: Vector3, on_floor: bool, delta: float) -> void:
	for place in places:
		place[1] += delta
	places = places.filter(func(p): return p[1] < LIFE)
	if _last != Vector3.INF and on_floor:
		_walked += Vector2(at.x - _last.x, at.z - _last.z).length()
	_last = at
	if on_floor and (_walked >= SPACING or places.is_empty() and _walked > 0.05):
		_walked = 0.0
		places.push_front([at, 0.0])
		if places.size() > POINTS:
			places.resize(POINTS)
	for i in POINTS:
		RenderingServer.global_shader_parameter_set(GLOBALS[i], pressed(i))


## The shader's value for place `i`: where it is, and how pressed it still is (1 to 0).
func pressed(i: int) -> Vector4:
	if i >= places.size():
		return Vector4(0.0, -1000.0, 0.0, 0.0)
	var at: Vector3 = places[i][0]
	return Vector4(at.x, at.y, at.z, 1.0 - places[i][1] / LIFE)
