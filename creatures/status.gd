class_name Status
extends Node
## What a creature is currently suffering from: wet, burning, chilled,
## frozen, stunned, mired. Add this as a child named "Status" and elements
## can act on the creature.
##
## The states react with each other. That is where spell combos come from:
##   wet + frost      -> frozen solid
##   chilled + frost  -> frozen solid
##   frozen + a shove -> shatters (heavy damage)
##   frozen + fire    -> thaws, left wet
##   wet + fire       -> dries off, no burn
##   burning + water or frost -> put out
##   wet + lightning  -> double damage, and the lightning leaps on to other wet creatures
##
## This node only tracks the states and tints the creature. It reports
## damage through the `damaged` signal; the creature decides what damage means.

signal damaged(amount: int)
signal shrugged_off(what: String)   ## something was tried that this creature is immune to

const WET_TIME := 9.0
const BURN_TIME := 3.2
const BURN_TICK := 1.5      ## seconds between burn damage
const CHILL_TIME := 6.0
const FREEZE_TIME := 4.5
const STUN_TIME := 1.3
const SHATTER_DAMAGE := 3
const SHATTER_FORCE := 5.0  ## a shove at least this strong breaks a frozen creature
const FLASH_COLOR := Color(1.0, 0.32, 0.22, 0.75)   ## the colour a hit paints over the creature for a moment (alpha = how strong). Pale bones barely show white, so it is a hot red.
const FLASH_TIME := 0.14    ## seconds the flash takes to fade
## A spell's hit flashes in its element's colour instead (hit_tint), pushed to at least this
## much saturation so pale ones (frost, wind) still show on pale bones.
const HIT_SATURATION := 0.7

const TINTS := {
	"frozen": Color(0.7, 0.9, 1.0, 0.7),
	"burning": Color(1.0, 0.45, 0.1, 0.5),
	"stunned": Color(1.0, 0.95, 0.4, 0.5),
	"wet": Color(0.2, 0.45, 1.0, 0.35),
	"chilled": Color(0.6, 0.8, 1.0, 0.35),
	"mired": Color(0.4, 0.28, 0.15, 0.45),
}

var wet := 0.0       ## seconds left of each state; 0 = not in that state
var burning := 0.0
var chilled := 0.0
var frozen := 0.0
var stunned := 0.0
var mired := 0.0     ## stuck in mud or magma: barely able to walk
var on_ice := 0.0    ## seconds of sliding left; a patch of ice keeps topping this up

## What this creature shrugs off, and what hurts it more (set by the creature itself).
var immune: Array = []        ## states it cannot be put in: "burning", "chilled", "frozen"
var burn_damage := 1          ## damage per burn tick (2 for creatures made of ice)
var hurt_by_water := false    ## true for creatures made of fire: a soaking hurts

var _burn_clock := 0.0
var _overlay := StandardMaterial3D.new()
var _meshes: Array = []
var _shown := ""
var _flash := StandardMaterial3D.new()
var _flash_left := 0.0      ## seconds left of a hit flash
## The colour of what is hurting it right now (an element's), set by whatever hurts it just
## before it does (world/elements.gd, world/zone.gd, a burn, a zap). Used up by the next
## flash; with none, a hit flashes FLASH_COLOR.
var hit_tint := Color(0, 0, 0, 0)
## How hard the spell hurting it right now hits (Elements.POWER_BY_SIZE): set by a burst for its
## own hits, then back to 1, so burns and patches hit as usual.
var power := 1.0


## Call once with the creature's model so the states can tint it.
func setup(model: Node) -> void:
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## A hit: the creature flashes for a moment, over whatever state it is in, in the colour
## of what hit it (hit_color).
func flash() -> void:
	_flash_left = FLASH_TIME
	_flash.albedo_color = hit_color()
	_flash.albedo_color.a = Settings.flash(_flash.albedo_color.a)   # the Bright flashes setting
	hit_tint = Color(0, 0, 0, 0)
	for mesh in _meshes:
		mesh.material_overlay = _flash


## The colour the next hit flashes: hit_tint made vivid, or FLASH_COLOR when nothing set one.
func hit_color() -> Color:
	if hit_tint.a <= 0.0:
		return FLASH_COLOR
	var vivid := Color.from_hsv(hit_tint.h, maxf(hit_tint.s, HIT_SATURATION), maxf(hit_tint.v, 0.85))
	return Color(vivid, FLASH_COLOR.a)


## Whether a hit flash is showing right now.
func flashing() -> bool:
	return _flash_left > 0.0


func _physics_process(delta: float) -> void:
	for state in ["wet", "chilled", "frozen", "stunned", "mired", "on_ice"]:
		set(state, maxf(get(state) - delta, 0.0))
	if burning > 0.0:
		burning = maxf(burning - delta, 0.0)
		_burn_clock += delta
		if _burn_clock >= BURN_TICK:
			_burn_clock = 0.0
			hit_tint = TINTS["burning"]
			hurt(burn_damage)
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_flash.albedo_color.a = Settings.flash(FLASH_COLOR.a) * _flash_left / FLASH_TIME
		if _flash_left <= 0.0:
			_shown = "-"   # put the state's tint (or none) back
	_show(worst())


## The state that matters most right now ("" if none). Decides the tint.
func worst() -> String:
	for state in ["frozen", "burning", "stunned", "wet", "chilled", "mired"]:
		if get(state) > 0.0:
			return state
	return ""


func can_move() -> bool:
	return frozen <= 0.0 and stunned <= 0.0


## 1 normally; slower when chilled, much slower when mired.
func speed_factor() -> float:
	return (0.3 if mired > 0.0 else 1.0) * (0.5 if chilled > 0.0 else 1.0)


## Back to normal (used when the creature respawns).
func clear() -> void:
	for state in ["wet", "burning", "chilled", "frozen", "stunned", "mired", "on_ice"]:
		set(state, 0.0)


# --- What elements do to the creature ---------------------------------------------

func hurt(amount: int) -> void:
	damaged.emit(ceili(amount * power))


## Water. Puts out fire.
func soak() -> void:
	burning = 0.0
	if hurt_by_water and wet <= 0.0:
		hit_tint = TINTS["wet"]
		hurt(2)
	wet = WET_TIME


## Fire. Returns what happened: "thawed", "dried" or "burning".
func ignite() -> String:
	if "burning" in immune:
		shrugged_off.emit("fire")
		return "immune"
	if frozen > 0.0:
		frozen = 0.0
		wet = WET_TIME
		return "thawed"
	if wet > 0.0:
		wet = 0.0
		return "dried"
	chilled = 0.0
	if burning <= 0.0:
		_burn_clock = 0.0
	burning = BURN_TIME
	return "burning"


## Frost. Returns what happened: "doused", "frozen" or "chilled".
func chill() -> String:
	if burning > 0.0:
		burning = 0.0
		return "doused"
	if "chilled" in immune:
		shrugged_off.emit("frost")
		return "immune"
	if wet > 0.0 or chilled > 0.0 or frozen > 0.0:
		freeze()
		return "frozen"
	chilled = CHILL_TIME
	return "chilled"


## Frozen solid, whatever state it was in.
func freeze() -> void:
	if "frozen" in immune:
		return
	wet = 0.0
	chilled = 0.0
	burning = 0.0
	frozen = FREEZE_TIME


## Lightning. Returns true if the creature was wet (so the lightning leaps on).
func zap() -> bool:
	var was_wet := wet > 0.0
	stun(STUN_TIME)
	hit_tint = TINTS["stunned"]
	hurt(2 if was_wet else 1)
	return was_wet


func stun(seconds: float) -> void:
	stunned = maxf(stunned, seconds)


## Stuck in something thick. Lasts only while it keeps being topped up.
func mire(seconds: float) -> void:
	mired = maxf(mired, seconds)


## A shove of the given strength. A frozen creature shatters. Returns true if it did.
func jolt(strength: float) -> bool:
	if frozen <= 0.0 or strength < SHATTER_FORCE:
		return false
	frozen = 0.0
	hit_tint = TINTS["frozen"]
	hurt(SHATTER_DAMAGE)
	var creature := get_parent() as Node3D
	if creature != null:
		Sound.at(creature.get_parent(), "shatter", creature.global_position, 3.0)
	return true


func _show(state: String) -> void:
	if state == _shown or _flash_left > 0.0:
		return
	_shown = state
	if state != "":
		_overlay.albedo_color = TINTS[state]
	for mesh in _meshes:
		mesh.material_overlay = _overlay if state != "" else null
