class_name SelfHarm
extends RefCounted
## Whether the hero can be hurt by their own magic (run 212). The hero has always been immune:
## a burst they are caught in only shoves them, and their own ground patches do nothing to them.
## Both numbers below are 0 (off) until Nika says otherwise; turn one up and standing in your
## own fireball or steam starts to cost health, as a skeleton's hit does (only in a wave run,
## with the same moment of grace after a hit, and the Knight's shield does not stop it).

const SPELLS := 0    ## health a burst of a harmful element takes from the hero caught in it (0 = immune)
const PATCHES := 0   ## health a harmful patch takes each time it would hurt a creature standing in it (0 = immune)
static var spells := SPELLS     ## what the game uses: the constant, unless a test sets it
static var patches := PATCHES
## The elements whose burst hurts what it catches (world/elements.gd `infuse`): the rest only
## soak, chill, slow, shove or drag, and never hurt the hero.
const HARMFUL := ["fire", "lightning", "firestorm", "magma", "rupture", "plasma", "stormpool", "hail", "thunderclap"]


## A burst of `element` went off with the hero (`caster`) among `bodies`: hurt them if set to.
## Returns the health it took.
static func burst(caster: Node3D, element: String, bodies: Array) -> int:
	if spells <= 0 or not element in HARMFUL or not caster in bodies or not caster.is_in_group("player"):
		return 0
	caster.hurt(spells)
	return spells


## A patch hurt the creatures standing in it this tick, and `body` is in it: if `body` is the
## hero, hurt them if set to. Returns the health it took.
static func patch(body: Node3D) -> int:
	if patches <= 0 or not body.is_in_group("player"):
		return 0
	body.hurt(patches)
	return patches
