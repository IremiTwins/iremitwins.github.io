class_name MageAura
extends Node3D
## Boons a seal gives the mage (Gio's idea): a seal with the Aura stamp and no line out
## wraps the mage in its essence for a while instead of bursting. One row per essence;
## a blend gives both of its essences' boons. A new aura of the same essence starts the
## time again. The mage (player/player.gd) asks it for speed, guard and pulses.
##
##   fire, frost, lightning   a small burst of it around the mage every PULSE seconds
##                            (the mage is spared): enemies who come close are caught
##   water                    heals HEAL every PULSE seconds (wave runs: health matters)
##   wind                     moves SPEED_UP times as fast
##   earth                    takes GUARD of every hit (rounded down, never below 1)

const BASE_TIME := 6.0      ## seconds an aura lasts...
const TIME_PER_MARK := 2.0  ## ...plus this much for every essence mark in the seal
const PULSE := 1.2          ## seconds between an aura's bursts and heals
const PULSE_REACH := 1.8    ## metres: the bursts around the mage
const HEAL := 1
const SPEED_UP := 1.35
const GUARD := 0.5
const PULSING := ["fire", "frost", "lightning"]
const RING_RADIUS := 0.8    ## the ring round the mage's feet that shows an aura is on

var active := {}            ## essence -> seconds left
var _pulse := 0.0
var _rings := {}            ## essence -> the ring that shows it


## Wraps the mage in `element` (an essence or a blend) for a time set by `marks`.
func add(element: String, marks: int) -> void:
	var parts := Elements.parts_of(element)
	for essence in (parts if not parts.is_empty() else [element]):
		active[essence] = BASE_TIME + TIME_PER_MARK * marks
		if not _rings.has(essence):
			_rings[essence] = _ring(essence)
	_pulse = minf(_pulse, 0.2)   # the first pulse comes almost at once


func has(essence: String) -> bool:
	return active.get(essence, 0.0) > 0.0


## Times the mage's speed.
func speed() -> float:
	return SPEED_UP if has("wind") else 1.0


## A hit of `amount`, after the earth aura has taken its share.
func guarded(amount: int) -> int:
	return maxi(1, int(amount * (1.0 - GUARD))) if has("earth") and amount > 0 else amount


func _process(delta: float) -> void:
	var mage := get_parent()
	for essence in active.keys():
		active[essence] -= delta
		if active[essence] <= 0.0:
			active.erase(essence)
			_rings[essence].queue_free()
			_rings.erase(essence)
	var spin := Time.get_ticks_msec() / 1000.0
	var k := 0
	for essence in _rings:   # the rings turn, one a little above the other
		_rings[essence].rotation.y = spin * (1.5 + k * 0.4)
		_rings[essence].position.y = 0.08 + k * 0.12
		k += 1
	if active.is_empty():
		return
	_pulse -= delta
	if _pulse > 0.0:
		return
	_pulse = PULSE
	for essence in active:
		if essence in PULSING:
			Elements.infuse(mage, essence, mage.global_position + Vector3.UP * 0.5, PULSE_REACH, Vector3.FORWARD, true)
		elif essence == "water":
			mage.heal(HEAL)


func _ring(essence: String) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = RING_RADIUS - 0.06
	torus.outer_radius = RING_RADIUS
	torus.rings = 32
	torus.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Seal.COLORS[essence], 0.75)
	torus.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring
