extends Node3D
## The shared layers of a burst, split out of spells/explosion.gd (which adds the essences'
## signatures on top and is what the scene uses): the tables FLARES and MARKS, the burst's
## settings, and the layers every burst has: shock ring, light flare, ground mark, smoke,
## and the particle, gradient and shader helpers the signatures are built from.

const RING := preload("res://spells/fx/ring.gdshader")
const FIREBALL := preload("res://spells/fx/fireball.gdshader")
const WHIRL := preload("res://spells/fx/whirl.gdshader")
const WHIRL_SOLID := preload("res://spells/fx/whirl_solid.gdshader")
const ARC := preload("res://world/arc.gd")
const MARK := preload("res://spells/fx/ground_mark.gdshader")

## The light's flare, per essence: peak = how much brighter than usual it starts, end = the
## colour it cools to, time = seconds until it is out, flicker = how much it wavers (0 = steady).
## An essence with no row: a plain flash that is out in 0.4 s.
const FLARES := {
	"fire": {"peak": 1.8, "end": Color(1.0, 0.22, 0.04), "time": 0.8, "flicker": 0.35},
	"frost": {"peak": 1.5, "end": Color(0.35, 0.65, 1.0), "time": 0.55, "flicker": 0.0},
	"water": {"peak": 1.2, "end": Color(0.2, 0.5, 1.0), "time": 0.45, "flicker": 0.0},
	"wind": {"peak": 1.1, "end": Color(0.6, 1.0, 0.85), "time": 0.5, "flicker": 0.2},
	"lightning": {"peak": 2.2, "end": Color(0.55, 0.65, 1.0), "time": 0.35, "flicker": 0.6},
	"earth": {"peak": 1.1, "end": Color(0.85, 0.62, 0.38), "time": 0.6, "flicker": 0.0},
}
## What a burst leaves on the ground, per essence. pattern 0 = scorch with embers, 1 = rime
## with glints, 2 = wet ground with splash spots and a sheen, 3 = grass swept flat in a
## spiral, 4 = a burnt branching scar with a fading blue glow, 5 = cracked, churned ground
## (see spells/fx/ground_mark.gdshader). size = times the burst's reach, glow_time =
## seconds for the embers, glints or sheen to die, linger = seconds before it fades;
## hot (optional, 0 to 1) = how much a cracked mark's cracks glow in the glow colour.
## smoke (optional) = seconds the fresh mark sends up a thin curl of smoke (run 284: lightning's scorch).
## A blend's own row (steam, magma...) is used before its essences' rows; a blend with
## no row of its own uses its first essence's. An essence with no row leaves no mark.
const MARKS := {
	"fire": {"pattern": 0, "color": Color(0.04, 0.03, 0.025, 1.0), "glow": Color(1.0, 0.4, 0.06), "size": 0.95, "glow_time": 2.5, "linger": 4.0},
	"frost": {"pattern": 1, "color": Color(0.85, 0.94, 1.0, 0.75), "glow": Color(1.0, 1.0, 1.0), "size": 1.1, "glow_time": 3.0, "linger": 5.0},
	"water": {"pattern": 2, "color": Color(0.07, 0.09, 0.11, 0.7), "glow": Color(0.75, 0.88, 1.0), "size": 1.7, "glow_time": 2.0, "linger": 4.0},
	"wind": {"pattern": 3, "color": Color(0.95, 0.97, 0.78, 0.7), "glow": Color(1.0, 1.0, 1.0), "size": 1.25, "glow_time": 0.8, "linger": 3.0},
	"lightning": {"pattern": 4, "color": Color(0.05, 0.05, 0.07, 0.85), "glow": Color(0.6, 0.8, 1.0), "size": 1.3, "glow_time": 1.2, "linger": 4.0, "smoke": 2.2},
	"earth": {"pattern": 5, "color": Color(0.22, 0.15, 0.09, 0.8), "glow": Color(0.55, 0.45, 0.33), "size": 1.2, "glow_time": 0.1, "linger": 5.0},
	# Blends whose first essence's mark would read wrong (ice, rain, hail and boulder
	# read right with their first essence's, so have no row).
	"steam": {"pattern": 2, "color": Color(0.05, 0.06, 0.07, 0.8), "glow": Color(1.0, 1.0, 1.0), "size": 1.5, "glow_time": 2.5, "linger": 4.0},
	"mud": {"pattern": 2, "color": Color(0.15, 0.09, 0.04, 1.0), "glow": Color(0.62, 0.5, 0.36), "size": 1.5, "glow_time": 1.5, "linger": 5.0},
	"stormpool": {"pattern": 2, "color": Color(0.06, 0.08, 0.12, 0.7), "glow": Color(0.65, 0.85, 1.0), "size": 1.6, "glow_time": 3.0, "linger": 4.0},
	"firestorm": {"pattern": 3, "color": Color(0.05, 0.035, 0.03, 0.95), "glow": Color(1.0, 0.45, 0.08), "size": 1.4, "glow_time": 2.0, "linger": 4.0},
	"blizzard": {"pattern": 3, "color": Color(0.93, 0.97, 1.0, 0.9), "glow": Color(1.0, 1.0, 1.0), "size": 1.4, "glow_time": 1.5, "linger": 5.0},
	"thunderclap": {"pattern": 3, "color": Color(0.95, 0.94, 0.72, 0.7), "glow": Color(1.0, 0.95, 0.55), "size": 1.6, "glow_time": 1.0, "linger": 3.0},
	"magma": {"pattern": 5, "color": Color(0.12, 0.06, 0.03, 0.85), "glow": Color(1.0, 0.38, 0.05), "size": 1.2, "glow_time": 3.5, "linger": 5.0, "hot": 1.0},
	"lodestone": {"pattern": 5, "color": Color(0.16, 0.12, 0.14, 0.8), "glow": Color(0.72, 0.52, 1.0), "size": 1.2, "glow_time": 2.0, "linger": 5.0, "hot": 1.0},
	"rupture": {"pattern": 5, "color": Color(0.1, 0.08, 0.09, 0.8), "glow": Color(0.92, 0.8, 1.0), "size": 1.25, "glow_time": 1.5, "linger": 4.0, "hot": 0.8},
	"plasma": {"pattern": 4, "color": Color(0.06, 0.03, 0.06, 0.85), "glow": Color(1.0, 0.55, 0.95), "size": 1.0, "glow_time": 1.5, "linger": 4.0},
	"glacier": {"pattern": 1, "color": Color(0.7, 0.88, 1.0, 0.85), "glow": Color(0.85, 0.95, 1.0), "size": 1.2, "glow_time": 3.0, "linger": 5.0},
}
## How a blend looks, so it reads as one thing rather than its two essences' signatures at
## once (steam was a fireball in a puddle). layers = [signature, look] pairs drawn instead of
## the essences' own; each signature in spells/explosion.gd takes its colours from `look`
## where given. flare = its own light (else its first essence's FLARES row); sparks = the
## sparks' colour (else fiery for a fire blend, its tint otherwise). Every blend has a row now;
## a blend without one would show both its essences' signatures, each BLEND_STRENGTH of the size.
const BLEND_STRENGTH := 0.75
const BLEND_LOOKS := {
	# A hissing white cloud: a column of white water flung up, vapour rising, a billowing plume.
	"steam": {"layers": [["water", {"column": Color(0.96, 0.98, 1.0, 0.7), "drops": Color(1.0, 1.0, 1.0, 0.8), "drops_end": Color(0.92, 0.96, 1.0, 0.0), "drop_gravity": 2.5, "drop_speed": 0.45, "ripple": Color(1.0, 1.0, 1.0, 0.6)}], ["plume", {"color": Color(0.97, 0.98, 1.0)}]],
		"flare": {"peak": 1.2, "end": Color(0.85, 0.9, 1.0), "time": 0.6, "flicker": 0.0}, "sparks": Color(1.0, 1.0, 1.0, 0.9)},
	# A fire whirl: the whirlwind in flame colours, flinging embers out as it spins.
	"firestorm": {"layers": [["wind", {"tint": Color(1.0, 0.42, 0.06, 0.9), "solid": true, "dust": Color(1.0, 0.7, 0.25, 0.95), "dust_end": Color(0.95, 0.2, 0.0, 0.0)}], ["embers", {"count": 30, "spread": 80.0, "speed": 4.0}]],
		"flare": {"peak": 1.3, "end": Color(1.0, 0.35, 0.05), "time": 0.7, "flicker": 0.3}},
	# Heat and cold tearing apart: lilac ice bursting out and shattering at once, and a hard double shockwave.
	"rupture": {"layers": [["frost", {"ice": Color(0.93, 0.82, 1.0, 0.9), "ice_glow": Color(0.7, 0.45, 0.95), "mist": Color(0.95, 0.85, 1.0, 0.5), "shatter_at": 0.25}], ["shockwave", {"color": Color(0.95, 0.8, 1.0, 0.95), "rings": 2, "reach": 1.8}]],
		"flare": {"peak": 2.0, "end": Color(0.8, 0.6, 1.0), "time": 0.45, "flicker": 0.1}, "sparks": Color(0.95, 0.8, 1.0)},
	# A small, searing strike: pink lightning onto a white-hot core.
	"plasma": {"layers": [["lightning", {"bolt": Color(1.0, 0.55, 0.95), "width": 0.22, "glints": Color(1.0, 0.7, 0.95)}], ["fire", {"hot": Color(1.0, 0.95, 1.0), "cool": Color(0.95, 0.25, 0.85), "size": 0.45, "rise": 0.1}]],
		"flare": {"peak": 2.2, "end": Color(1.0, 0.4, 0.9), "time": 0.4, "flicker": 0.5}, "sparks": Color(1.0, 0.6, 0.95)},
	# One great stroke and a wide shockwave of air rolling out (no whirlwind).
	# Then a ring of sparks crackles on the ground for a moment where it ended (run 251).
	"thunderclap": {"layers": [["lightning", {"strokes": 1, "width": 0.32, "crackles": 0}], ["shockwave", {"color": Color(1.0, 0.95, 0.6, 0.9), "rings": 3, "reach": 2.3}],
		["crackle", {"color": Color(1.0, 0.9, 0.25), "reach": 1.2}]]},
	# Everything frozen at once: a dense crown of upright ice crystals and one cold ring.
	"ice": {"layers": [["frost", {"ice": Color(0.62, 0.86, 1.0, 0.95), "ice_glow": Color(0.3, 0.6, 1.0), "spikes": 1.6, "lean": 0.4, "shatter_at": 1.0}], ["shockwave", {"color": Color(0.7, 0.9, 1.0, 0.85), "rings": 1, "reach": 1.3}]]},
	# A wide downpour: rain streaking down over the whole area, rings spreading where it lands.
	"rain": {"layers": [["downpour", {}], ["shockwave", {"color": Color(0.55, 0.75, 1.0, 0.7), "rings": 3, "reach": 1.4}]]},
	# Charged water: a blue splash with arcs crackling across it, no bolt from the sky.
	"stormpool": {"layers": [["water", {"column": Color(0.4, 0.65, 1.0, 0.5)}], ["lightning", {"strokes": 0, "crackles": 9, "crackle_width": 0.1, "bolt": Color(0.65, 0.85, 1.0), "glints": Color(0.7, 0.9, 1.0)}]]},
	# Molten rock: a low ball of lava with a dark crust, glowing clods flung up, dark smoke rolling out.
	"magma": {"layers": [["fire", {"hot": Color(1.0, 0.62, 0.12), "cool": Color(0.3, 0.04, 0.01), "size": 0.8, "rise": 0.1}], ["earth", {"stone": Color(0.55, 0.16, 0.04), "stone_glow": Color(1.0, 0.35, 0.04), "dust": Color(0.22, 0.17, 0.15, 0.85)}]]},
	# A thick brown splash: a column of sludge that slumps, heavy gobs, wet clods, hardly any dust.
	"mud": {"layers": [["water", {"column": Color(0.36, 0.24, 0.12, 0.92), "drops": Color(0.42, 0.29, 0.15, 1.0), "drops_end": Color(0.3, 0.2, 0.1, 0.6), "drop_speed": 0.7, "ripple": Color(0.45, 0.32, 0.18, 0.7)}], ["earth", {"stone": Color(0.24, 0.15, 0.08), "dust": Color(0.4, 0.3, 0.2, 0.3)}]],
		"flare": {"peak": 1.0, "end": Color(0.7, 0.55, 0.35), "time": 0.5, "flicker": 0.0}, "sparks": Color(0.5, 0.36, 0.2)},
	# A whiteout: a white whirl full of snow, flakes drifting down over the whole area (no ice spikes).
	"blizzard": {"layers": [["wind", {"tint": Color(0.8, 0.9, 1.0, 0.95), "solid": true, "dust": Color(1.0, 1.0, 1.0, 1.0), "dust_end": Color(0.8, 0.9, 1.0, 0.0)}], ["flurry", {"color": Color(1.0, 1.0, 1.0, 0.95), "count": 10.0, "turns": 1.6}], ["downpour", {"color": Color(1.0, 1.0, 1.0, 0.95), "fall": 0.3, "stretch": 1.0, "size": 0.09, "spread": 25.0}]],
		"flare": {"peak": 1.2, "end": Color(0.75, 0.88, 1.0), "time": 0.6, "flicker": 0.15}, "sparks": Color(0.95, 0.98, 1.0)},
	# A barrage: ice stones pelting down hard over the area, a cold crack of rings where they land.
	"hail": {"layers": [["downpour", {"color": Color(0.9, 0.97, 1.0, 1.0), "fall": 1.3, "stretch": 3.0, "size": 0.06}], ["shockwave", {"color": Color(0.75, 0.9, 1.0, 0.9), "rings": 2, "reach": 1.3}]],
		"flare": {"peak": 1.8, "end": Color(0.6, 0.8, 1.0), "time": 0.35, "flicker": 0.4}, "sparks": Color(0.85, 0.95, 1.0)},
	# A tower of ice: tall upright crystals in deep blue that stand a while, chunks of ice thrown up.
	"glacier": {"layers": [["frost", {"ice": Color(0.5, 0.78, 1.0, 0.95), "ice_glow": Color(0.2, 0.45, 0.95), "spikes": 0.9, "lean": 0.12, "tall": 1.9, "stand": 1.25, "shatter_at": 1.3, "mist": Color(0.8, 0.92, 1.0, 0.6)}], ["earth", {"stone": Color(0.75, 0.9, 1.0), "chunk": 0.22, "dust": Color(0.88, 0.95, 1.0, 0.5)}]],
		"flare": {"peak": 1.4, "end": Color(0.35, 0.6, 1.0), "time": 0.7, "flicker": 0.0}, "sparks": Color(0.8, 0.92, 1.0)},
	# A heavy thud: big grey rocks thrown up and a wall of dust rolling out (the rock itself rolls in the world).
	"boulder": {"smoke": false, "flash": 0.25, "layers": [["earth", {"stone": Color(0.3, 0.28, 0.26), "chunk": 0.5, "dust": Color(0.7, 0.63, 0.53, 0.65)}], ["shockwave", {"color": Color(0.85, 0.75, 0.6, 0.85), "rings": 1, "reach": 1.7}]],
		"flare": {"peak": 1.0, "end": Color(0.8, 0.7, 0.55), "time": 0.5, "flicker": 0.0}, "sparks": Color(0.75, 0.68, 0.58)},
	# Everything dragged to one point: glowing stones pulled in from all round, violet arcs at the middle.
	"lodestone": {"layers": [["pull", {}], ["lightning", {"strokes": 0, "crackles": 6, "crackle_width": 0.08, "bolt": Color(0.75, 0.55, 1.0), "glints": Color(0.85, 0.7, 1.0)}]],
		"flare": {"peak": 1.6, "end": Color(0.6, 0.4, 1.0), "time": 0.6, "flicker": 0.3}, "sparks": Color(0.8, 0.65, 1.0)},
}
const MARK_FADE := 1.5      ## seconds a mark takes to fade out at the end
const MAX_MARKS := 12       ## marks on the ground at once; the oldest goes when there are more
const GROUND := 16          ## physics layer of the level's own ground (marks lie only on that)

var radius := 3.0                      ## how far the burst reaches, in metres
var tint := Color(1.0, 0.6, 0.15)      ## its main colour
var spark_tint := Color.WHITE          ## multiplies the spark colours (white = fire colours)
var flash_strength := 0.5              ## how solid the flash starts out (0 to 1)
var element := ""                      ## which element it is ("" = a plain puff: flash and sparks only)
var life := 2.4                        ## seconds until it removes itself

@onready var sparks: CPUParticles3D = $Sparks
@onready var flash: MeshInstance3D = $Flash
@onready var light: OmniLight3D = $Light


# --- Shared layers ---------------------------------------------------------------------

## A ring that races outward, lying flat.
func _ring(color: Color, reach: float, time: float) -> void:
	var ring := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * reach * 2.0
	ring.mesh = quad
	var material := _shader(RING, {"tint": color})
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = -0.18   # bursts are centred a little above the ground; the ring hugs it
	add_child(ring)
	var tween := create_tween()
	tween.tween_method(func(v: float): material.set_shader_parameter("progress", v), 0.0, 1.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(ring.queue_free)


## The light flares and cools as `row` (from FLARES) says; an empty row is a plain flash.
func _flare(row: Dictionary) -> void:
	if row.is_empty():
		create_tween().tween_property(light, "light_energy", 0.0, 0.4).set_ease(Tween.EASE_OUT)
		return
	var peak: float = light.light_energy * row["peak"]
	var flicker: float = row["flicker"]
	var tween := create_tween().set_parallel()
	tween.tween_property(light, "light_color", row["end"], row["time"]).from(Color(1.0, 0.97, 0.9))
	tween.tween_method(func(v: float): light.light_energy = peak * pow(1.0 - v, 2.0) * (1.0 + randf_range(-flicker, flicker)), 0.0, 1.0, row["time"])


## Leaves the mark in `row` (from MARKS) on the ground under the burst, if the ground is
## near enough. The mark belongs to the world, not the burst, so it outlives it.
func _ground_mark(row: Dictionary) -> void:
	if row.is_empty() or get_parent() == null:
		return
	var from := global_position + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, global_position + Vector3.DOWN * (radius * 0.8 + 0.5), GROUND)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return
	var marks := get_tree().get_nodes_in_group("burst_mark")
	while marks.size() >= MAX_MARKS:   # the oldest goes; out of the group now, so a burst in the same frame does not count it
		var oldest: Node = marks.pop_front()
		oldest.remove_from_group("burst_mark")
		oldest.queue_free()
	var mark := MeshInstance3D.new()
	mark.add_to_group("burst_mark")
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0 * row["size"]
	mark.mesh = quad
	var material := _shader(MARK, {"tint": row["color"], "glow": row["glow"], "pattern": row["pattern"], "seed": randf() * 10.0, "grow": 0.0, "hot": row.get("hot", 0.0)})
	material.render_priority = -1   # under the patches the element leaves (flames, ice), not over them
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mark)
	var up: Vector3 = hit["normal"]
	var side := up.cross(Vector3.FORWARD).normalized() if absf(up.z) < 0.99 else Vector3.RIGHT
	mark.global_transform = Transform3D(Basis(side, up, side.cross(up)), hit["position"] + up * 0.05)
	if row.has("smoke"):
		_smoke_curl(mark, row["smoke"])
	var tween := mark.create_tween().set_parallel()
	tween.tween_method(func(v: float): material.set_shader_parameter("grow", v), 0.0, 1.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(func(v: float): material.set_shader_parameter("heat", v), 1.0, 0.0, row["glow_time"])
	tween.tween_method(func(v: float): material.set_shader_parameter("fade", v), 0.0, 1.0, MARK_FADE).set_delay(row["linger"])
	tween.chain().tween_callback(mark.queue_free)


## A thin curl of grey smoke rising from a fresh mark for `seconds` (run 284), then thinning out.
const CURL_BITS := 16
const CURL_SIZE := 0.19
const CURL_RISE := 0.9       ## metres a second it rises
const CURL_COLOR := Color(0.38, 0.38, 0.42, 0.65)
func _smoke_curl(mark: Node3D, seconds: float) -> void:
	var curl := _particles(CURL_BITS, 1.6, CURL_COLOR, CURL_SIZE, false, false)
	curl.name = "MarkSmoke"
	curl.one_shot = false
	curl.explosiveness = 0.0
	curl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	curl.emission_sphere_radius = 0.12
	curl.direction = Vector3.UP
	curl.spread = 12.0
	curl.gravity = Vector3(0.25, 0.0, 0.0)   # a slight drift sideways, so it curls
	curl.initial_velocity_min = CURL_RISE * 0.7
	curl.initial_velocity_max = CURL_RISE
	curl.scale_amount_min = 0.8
	curl.scale_amount_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.6))
	curl.scale_amount_curve = grow
	curl.color_ramp = _fade(CURL_COLOR, Color(CURL_COLOR, 0.0))
	curl.reparent(mark, false)   # _particles puts it on the burst; it belongs to the mark, which outlasts the burst
	curl.position = Vector3.ZERO
	curl.emitting = true
	get_tree().create_timer(seconds, false).timeout.connect(func():
		if is_instance_valid(curl):
			curl.emitting = false)


## The signatures a burst of `element` is drawn with, as [name, strength, look]: a blend's
## BLEND_LOOKS row if it has one, else each essence's own (a blend's two a little smaller).
static func layers(element: String, parts: Array) -> Array:
	if BLEND_LOOKS.has(element):
		return BLEND_LOOKS[element]["layers"].map(func(layer): return [layer[0], 1.0, layer[1]])
	if parts.is_empty():
		return [[element, 1.0, {}]]
	return parts.map(func(essence): return [essence, BLEND_STRENGTH, {}])


## The row of `table` for the first of `essences` that has one, or an empty row.
func _first_row(table: Dictionary, essences: Array) -> Dictionary:
	for essence in essences:
		if table.has(essence):
			return table[essence]
	return {}


## Smoke in the element's colour that outlasts everything else.
func _smoke() -> void:
	var grey := tint.lerp(Color(0.62, 0.62, 0.64), 0.6)
	var smoke := _particles(clampi(int(radius * 5.0), 6, 16), 1.9, grey, 0.5, false, false)
	smoke.explosiveness = 0.85
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = radius * 0.45
	smoke.direction = Vector3.UP
	smoke.spread = 60.0
	smoke.gravity = Vector3(0, 0.9, 0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 1.4
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.6 + radius * 0.25
	var swell := Curve.new()   # puffs swell quickly, then thin away
	swell.add_point(Vector2(0.0, 0.35))
	swell.add_point(Vector2(0.25, 1.0))
	swell.add_point(Vector2(1.0, 1.25))
	smoke.scale_amount_curve = swell
	smoke.color_ramp = _fade(Color(grey.r, grey.g, grey.b, 0.36), Color(grey.r, grey.g, grey.b, 0.0))


## A one-shot puff of ball-shaped particles, already added and started.
## `glow` = drawn additively (light) rather than as solid matter.
func _particles(amount: int, lifetime: float, color: Color, size: float, glow := true, shrink := true) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(amount, 1)
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.lifetime_randomness = 0.5
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if size > 0.0:
		var ball := SphereMesh.new()
		ball.radius = size
		ball.height = size * 2.0
		ball.radial_segments = 6
		ball.rings = 3
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		if glow:
			material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ball.material = material
		particles.mesh = ball
		particles.color = color
	if shrink:
		var curve := Curve.new()
		curve.add_point(Vector2(0.0, 1.0))
		curve.add_point(Vector2(1.0, 0.0))
		particles.scale_amount_curve = curve
	add_child(particles)
	particles.emitting = true
	return particles


func _fade(from: Color, to: Color) -> Gradient:
	var gradient := Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	return gradient


func _shader(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key in values:
		material.set_shader_parameter(key, values[key])
	return material
