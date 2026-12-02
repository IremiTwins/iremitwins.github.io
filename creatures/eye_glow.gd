class_name EyeGlow
extends RefCounted
## A skeleton's eyes glow, so it reads at a distance and the awkward kinds can be told apart
## before they are close. The KayKit skeletons already carry their eyes as a mesh of their
## own (a part named "..._Eyes"); this lights that mesh's material in the kind's colour. No
## light, no new mesh, no extra draw call. Plain kinds glow faintly, the awkward kinds
## (everything that is not a plain skeleton) brightly enough to catch the screen's glow.

const EYES := {   ## each kind's eye colour (a kind not listed has `PLAIN_COLOR`)
	"ember": Color(1.0, 0.45, 0.1),
	"frost": Color(0.45, 0.8, 1.0),
	"brute": Color(1.0, 0.25, 0.15),
	"hexer": Color(0.75, 0.35, 1.0),
	"stalker": Color(1.0, 0.15, 0.25),
	"burster": Color(0.55, 1.0, 0.25),
	"caller": Color(1.0, 0.35, 0.9),
	"shield": Color(1.0, 0.75, 0.3),
	"wraith": Color(0.7, 0.85, 1.0),
	"splitter": Color(1.0, 0.9, 0.35),
	"burrower": Color(0.95, 0.55, 0.2),
	"splitling": Color(1.0, 0.9, 0.35),
	"colossus": Color(1.0, 0.2, 0.1),
	"king": Color(1.0, 0.8, 0.25),
}
const PLAIN := ["training", "minion"]           ## the kinds whose eyes only glow faintly
const PLAIN_COLOR := Color(1.0, 0.85, 0.55)     ## a plain skeleton's eyes: a dim warm yellow
const FAINT := 0.6    ## how strongly a plain skeleton's eyes glow (0 = as the model is)
const BRIGHT := 2.6   ## how strongly an awkward kind's eyes glow (above 1, they catch the screen's glow)
const FLARE_ADD := 3.0   ## run 273: how much brighter the eyes get at the end of an attack's wind-up
const FLARE_BACK := 0.25 ## seconds they take to settle again after it
const UNDER := Color(0.25, 0.25, 0.25)   ## how much of the model's own eye colour is left under the glow


## The eye colour and strength for `kind`.
static func of(kind: String) -> Array:
	return [EYES.get(kind, PLAIN_COLOR), FAINT if kind in PLAIN else BRIGHT]


## Lights the eyes of the model under `visual` for `kind`. Called last when a skeleton is
## dressed (creatures/skeleton_look.gd), after the tint and the kind's own glow, so it wins.
static func light(visual: Node3D, kind: String) -> void:
	var eyes := eyes_of(visual)
	if eyes == null:
		return
	var look := of(kind)
	for surface in eyes.mesh.get_surface_count():
		var material := eyes.get_active_material(surface)
		if not material is StandardMaterial3D:
			continue
		var lit: StandardMaterial3D = material.duplicate()
		lit.emission_enabled = true
		lit.emission = look[0]
		lit.emission_energy_multiplier = look[1]
		lit.albedo_color = lit.albedo_color * UNDER   # the model's yellow eyes dimmed, so the kind's colour shows true
		eyes.set_surface_override_material(surface, lit)


## The model's eyes, or null if it has none.
static func eyes_of(visual: Node3D) -> MeshInstance3D:
	for part in visual.find_children("*_Eyes", "MeshInstance3D", true, false):
		return part
	return null


## An attack winds up for `windup` seconds: the eyes brighten all the while, brightest as it
## lands, then settle again (run 273). Returns the tween, or null if the model has no eyes.
static func flare(visual: Node3D, kind: String, windup: float) -> Tween:
	var eyes := eyes_of(visual)
	if eyes == null:
		return null
	var base: float = of(kind)[1]
	var lit: Array = []
	for surface in eyes.mesh.get_surface_count():
		var material = eyes.get_surface_override_material(surface)
		if material is StandardMaterial3D and material.emission_enabled:
			lit.append(material)
	if lit.is_empty():
		return null
	var tween := eyes.create_tween()
	tween.tween_method(func(v: float):
		for material in lit:
			material.emission_energy_multiplier = v, base, base + FLARE_ADD, maxf(windup, 0.05)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(func(v: float):
		for material in lit:
			material.emission_energy_multiplier = v, base + FLARE_ADD, base, FLARE_BACK)
	return tween
