class_name CameraShake
extends RefCounted
## How hard the camera shakes, and for what. Every shake is one row here, and all of them
## are scaled by the Screen shake setting (ui/settings.gd), so a player who dislikes it can
## turn it down or off. The mage (player/player.gd) asks for a kick by name; bursts ask by
## size and distance.

## Kicks by name, in metres of jitter at their start.
const KICKS := {
	"beat": 0.05,       ## a beat hit while casting
	"hurt": 0.16,       ## the mage is hit
	"surge": 0.25,      ## a surge cast goes
	"big_hit": 0.07,    ## the mage's spell lands a big hit on a creature
	"big_cast": 0.08,   ## a big seal (BIG_CAST mana or more) leaves the mage
}
const BIG_HIT := 3              ## damage in one hit that counts as big
const BIG_CAST := 25            ## a seal costing this much mana or more kicks the camera as it leaves
const BURST_PER_METRE := 0.09   ## a burst shakes this much per metre of its reach...
const BURST_MOST := 0.3         ## ...up to this
const BURST_FADE := 22.0        ## and not at all from this many metres away
const SETTLE := 0.7             ## metres of jitter that die away each second

var amount := 0.0               ## how hard it shakes right now


## A named kick (see KICKS), scaled by the setting. A bigger shake already going wins.
func kick(name: String) -> void:
	amount = maxf(amount, KICKS[name] * Settings.shake)
	PadInput.rumble(name)   # and a gamepad rumbles for the big ones (player/pad_input.gd, run 279)


## A burst of this reach, this far away.
func burst(reach: float, distance: float) -> void:
	amount = maxf(amount, clampf(reach * BURST_PER_METRE * (1.0 - distance / BURST_FADE), 0.0, BURST_MOST) * Settings.shake)


## Dies away; returns the jitter for this frame (x across, y up).
func step(delta: float) -> Vector2:
	amount = move_toward(amount, 0.0, delta * SETTLE)
	return Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amount
