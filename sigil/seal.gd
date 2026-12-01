class_name Seal
extends RefCounted
## What a drawn seal means.
##
## A seal is one circle. What you draw decides the spell:
##
##   INSIDE the circle: what it is made of
##     fire, frost, water, wind, lightning, earth. More marks, bigger burst.
##     Two different essences BLEND into a new element (fire + water = steam).
##     All fifteen blends, and what each does, are in world/elements.gd.
##
##   AROUND and IN it: how it behaves
##     a line out of the circle     it FLIES: one bolt per line, the way the line points
##     a line right through it      it SPREADS into a row, laid the way the line runs
##     a ring inside                it WAITS: a ward that goes off under whoever steps in
##     dots                         it REPEATS: one more pulse per dot
##     a small loop (an eye)        it SEEKS the nearest creature
##     another slot's seal          it CHAINS: that seal goes off from wherever this one does
##   and sixteen stamped marks (TRAITS below):
##     fork      where the bolt lands it SPLITS into three that fly on
##     bounce    it JUMPS on to the next nearest creature, three times
##     trail     the bolt LEAVES its burst all along its path
##     orbit     it CIRCLES: the spell goes off eight times, turning all the way round you
##     curse     it STICKS to a creature and goes off when that creature falls
##     delay     it WAITS a beat where it would go off (a fuse ring closes in), then goes
##     shatter   whatever it KILLS bursts again, smaller, where it fell
##     pull      it DRAGS the creatures around it in to the middle just before it goes off
##     return    the bolt COMES BACK toward the mage and bursts again, smaller, in front of them
##     aura      with no line out it WRAPS the mage in its essence for a while (a boon)
##     grow      the further the bolt FLIES, the bigger it bursts where it lands
##     scatter   where it lands, five smaller bursts POP UP in a ring around it, one after another
##     mirror    the whole seal is cast TWICE at the same moment: once ahead, once straight behind you
##     comet     the bolt ARCS high and drops onto the spot: over cover, and no shield stops it
##     siphon    every creature it KILLS gives back a little mana
##     sentry    where it lands it STAYS and fires three smaller bolts at the nearest creature, a beat apart
##
## With no line out, the spell happens where you stand.
##
## The reading of a drawing is a small "recipe" Dictionary (see empty_recipe).
## This file turns a recipe into plain words and into the spell tree the
## engine casts (see runes.gd). It is the only place that knows both.

## Every essence, in the order the board lists them.
const ESSENCES := ["water", "earth", "frost", "fire", "wind", "lightning"]

const COLORS := {
	"fire": Color("ff8a4a"),
	"frost": Color("bfe6ff"),
	"water": Color("4f9df0"),
	"wind": Color("8fe0c8"),
	"lightning": Color("ffe45c"),
	"earth": Color("c39a6b"),
	"ring": Color("dda43a"),
	"ward": Color("a68cf2"),
	"arrow": Color("e9e6da"),
	"row": Color("e9e6da"),
	"dot": Color("e9e6da"),
	"eye": Color("f07ba3"),
	"token": Color("dda43a"),
	"stamp": Color("6fd6c4"),
}

## The stamped marks: behaviours that change where or when the spell happens.
const TRAITS := {
	"fork": {"title": "Fork", "text": "Where the bolt lands it splits into three smaller ones that fly on. Needs a line out."},
	"bounce": {"title": "Bounce", "text": "After it lands it jumps to the next nearest creature, three times. Needs a line out."},
	"trail": {"title": "Trail", "text": "The bolt leaves its burst all along its path, not only at the end. Needs a line out."},
	"orbit": {"title": "Orbit", "text": "The spell goes off eight times, turning a full circle around you."},
	"curse": {"title": "Curse", "text": "It sticks to the nearest creature and goes off when that creature falls."},
	"aura": {"title": "Aura", "text": "With no line out, it wraps you in its essence for a while: a boon, not a burst."},
	"return": {"title": "Return", "text": "After it lands, the bolt flies back and bursts again, smaller, in front of you. Needs a line out."},
	"pull": {"title": "Pull", "text": "Just before it goes off, creatures around it are dragged in to the middle. One burst, a whole crowd."},
	"shatter": {"title": "Shatter", "text": "Whatever it kills bursts again where it fell, one size smaller, and that can kill again."},
	"delay": {"title": "Delay", "text": "It waits a beat where it would go off, a ring closing in, then goes off. A trap, a timed blast."},
	"grow": {"title": "Grow", "text": "The further the bolt flies before it lands, the bigger its burst, up to twice as wide. Needs a line out."},
	"scatter": {"title": "Scatter", "text": "After it lands, five smaller bursts pop up in a ring around it, one after another. Needs a line out."},
	"mirror": {"title": "Mirror", "text": "The whole seal is cast twice at once: once the way you aim, once straight behind you."},
	"comet": {"title": "Comet", "text": "The bolt arcs high and drops onto the spot: over walls, and past shields. Needs a line out."},
	"siphon": {"title": "Siphon", "text": "Every creature it kills gives back 2 mana. A big seal that clears a crowd pays for itself."},
	"sentry": {"title": "Sentry", "text": "It stays where it lands and fires at the nearest creature: three smaller bolts, a beat apart. Needs a line out."},
}

## Where Scatter's five smaller bursts go around the spot, in degrees from the aim (spell_caster's orbit_reach away).
const SCATTER_TURNS := [0.0, 72.0, 144.0, 216.0, 288.0]

## How many smaller bolts a Sentry fires from where it landed, one per pulse (run 218).
const SENTRY_SHOTS := 3

## Where Mirror's second copy is aimed, in degrees from the first (straight behind).
const MIRROR_TURN := 180.0

## Bursts get bigger with every essence mark: 1 = small, 2 = wide, 3 = huge, 4 or more = vast.
const SIZE_RUNES := ["orb", "dome", "vault", "expanse"]
const SIZE_WORDS := ["small", "wide", "huge", "vast"]
## The essences in the order the board lists them down its left side.
const ESSENCE_ORDER := ["fire", "frost", "water", "wind", "lightning", "earth"]
## Elements that are named as a thing rather than as a burst of something.
const THINGS := ["boulder", "glacier", "thunderclap", "firestorm", "blizzard", "stormpool"]
## Where a ward watches: a wide circle around where it is laid.
const WARD_AREA := "dome"
## A row is this many bursts long.
const ROW_LENGTH := 5
## One seal can set off another, which can set off another... this many levels deep.
const MAX_CHAIN_DEPTH := 3


static func empty_recipe() -> Dictionary:
	var recipe := {"arrows": [], "rows": [], "ward": false, "dots": 0, "eye": false, "tokens": []}
	for stamp in TRAITS:
		recipe[stamp] = false
	for essence in ESSENCES:
		recipe[essence] = 0
	return recipe


## A recipe written out by hand, e.g. Seal.recipe({"fire": 1, "arrows": [0.0]}).
static func recipe(parts: Dictionary) -> Dictionary:
	var result := empty_recipe()
	result.merge(parts, true)
	return result


static func essence_count(recipe: Dictionary) -> int:
	var total := 0
	for essence in ESSENCES:
		total += recipe[essence]
	return total


## The different essences this seal holds.
static func essences_of(recipe: Dictionary) -> Array:
	return ESSENCES.filter(func(e): return recipe[e] > 0)


## What the seal is made of once its essences have blended: one essence, or
## the blend of two different ones. "" if it holds no essence.
## (A seal blends two kinds at most. The board never lets a third in.)
static func element_of(recipe: Dictionary) -> String:
	var kinds := essences_of(recipe)
	if kinds.is_empty():
		return ""
	return kinds[0] if kinds.size() == 1 else Elements.blend_of(kinds[0], kinds[1])


## The element's name in lower case, e.g. "fire", "storm pool".
static func element_word(recipe: Dictionary) -> String:
	var element := element_of(recipe)
	return Elements.INFO[element]["name"].to_lower() if element != "" else ""


## 0, 1 or 2: index into SIZE_RUNES / SIZE_WORDS.
static func size_index(recipe: Dictionary) -> int:
	return clampi(essence_count(recipe) - 1, 0, SIZE_RUNES.size() - 1)


static func burst_radius(recipe: Dictionary) -> float:
	return Runes.R[SIZE_RUNES[size_index(recipe)]]["reach"]


## True once the seal holds something, so there is a spell to cast.
## (A seal holding only another slot's seal counts: it passes the cast along.)
static func is_complete(recipe) -> bool:
	return recipe != null and (essence_count(recipe) > 0 or not recipe["tokens"].is_empty())


# --- Recipe -> spell tree: sigil/seal_tree.gd (run 260) -----------------------------

## The spell the engine casts for this recipe, or null if the seal is still empty (SealTree.build).
static func to_tree(recipe, slots: Array = [], anchor = null, chain: Array = []):
	return SealTree.build(recipe, slots, anchor, chain)


## Seals to load on the board and take apart (sandbox, key E): in sigil/seal_examples.gd (run 220).
const EXAMPLES := SealExamples.ALL


static func cost(recipe, slots: Array = [], own_slot := -1) -> int:
	return Runes.cost(to_tree(recipe, slots, null, [own_slot] if own_slot >= 0 else []))
