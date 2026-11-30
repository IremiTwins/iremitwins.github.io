class_name Runes
extends RefCounted
## The spell engine's language: what a spell is made of and what it costs.
##
## A spell is a tree. Each node is a Dictionary {"r": rune id, "k": [inputs]}.
## An input that is still missing is null (a "hole"); that part fizzles.
## Example, a fireball:
##   Bolt( Gaze, Infuse( Fire, Orb( Landing ) ) )
##
## Players never see this tree. They draw a seal (see seal.gd and
## ink_reader.gd) and the seal is turned into a tree. The tree is what
## spell_caster.gd acts out, and what the mana cost is worked out from.

## Every rune.
##   out   the kind of thing it gives     ins    the kinds of thing it takes
##   c     base mana cost                 slots  plain-word label for each input
##   need  a rune that only exists inside a particular input (see "bind")
##   bind  input index -> the name that input brings into scope
const R := {
	# Points: a place in the world.
	"gaze": {"out": "Pt", "ins": [], "c": 0, "l": "Gaze"},
	"here": {"out": "Pt", "ins": [], "c": 0, "l": "Landing", "need": "land"},
	"pos": {"out": "Pt", "ins": ["Ent"], "c": 1, "l": "Place of", "slots": [""]},
	"seek": {"out": "Pt", "ins": ["Pt"], "c": 2, "l": "Nearest creature", "slots": ["to"]},
	"ahead": {"out": "Pt", "ins": ["Pt"], "c": 0, "l": "Ahead", "slots": ["of"]},
	"spot": {"out": "Pt", "ins": ["Pt"], "c": 0, "l": "Spot", "slots": ["along the row from"]},
	# A few steps out from a point, the way the spell is currently turned (what an orbiting burst circles on).
	"beside": {"out": "Pt", "ins": ["Pt"], "c": 0, "l": "Beside", "slots": [""]},
	# A few steps short of the mage, on the way back from a point (where a returning bolt ends).
	"homeward": {"out": "Pt", "ins": ["Pt"], "c": 0, "l": "Homeward", "slots": ["from"]},
	# Creatures.
	"self": {"out": "Ent", "ins": [], "c": 0, "l": "Self"},
	"it": {"out": "Ent", "ins": [], "c": 0, "l": "Intruder", "need": "ward"},
	# Areas: a ball of space around a point. "reach" is its radius in metres.
	"orb": {"out": "Area", "ins": ["Pt"], "c": 1, "l": "Orb", "reach": 1.5, "slots": ["around"]},
	"dome": {"out": "Area", "ins": ["Pt"], "c": 3, "l": "Dome", "reach": 2.75, "slots": ["around"]},
	"vault": {"out": "Area", "ins": ["Pt"], "c": 6, "l": "Vault", "reach": 4.0, "slots": ["around"]},
	"expanse": {"out": "Area", "ins": ["Pt"], "c": 10, "l": "Expanse", "reach": 5.5, "slots": ["around"]},
	# Essences: what the magic is made of.
	"fire": {"out": "Elem", "ins": [], "c": 0, "l": "Fire"},
	"frost": {"out": "Elem", "ins": [], "c": 0, "l": "Frost"},
	"water": {"out": "Elem", "ins": [], "c": 0, "l": "Water"},
	"wind": {"out": "Elem", "ins": [], "c": 0, "l": "Wind"},
	"lightning": {"out": "Elem", "ins": [], "c": 0, "l": "Lightning"},
	"earth": {"out": "Elem", "ins": [], "c": 0, "l": "Earth"},
	# Blends: what two different essences in one seal become (see world/elements.gd).
	"steam": {"out": "Elem", "ins": [], "c": 1, "l": "Steam"},
	"firestorm": {"out": "Elem", "ins": [], "c": 1, "l": "Firestorm"},
	"magma": {"out": "Elem", "ins": [], "c": 1, "l": "Magma"},
	"rupture": {"out": "Elem", "ins": [], "c": 1, "l": "Rupture"},
	"plasma": {"out": "Elem", "ins": [], "c": 1, "l": "Plasma"},
	"ice": {"out": "Elem", "ins": [], "c": 1, "l": "Ice"},
	"rain": {"out": "Elem", "ins": [], "c": 1, "l": "Rain"},
	"stormpool": {"out": "Elem", "ins": [], "c": 1, "l": "Storm pool"},
	"mud": {"out": "Elem", "ins": [], "c": 1, "l": "Mud"},
	"blizzard": {"out": "Elem", "ins": [], "c": 1, "l": "Blizzard"},
	"hail": {"out": "Elem", "ins": [], "c": 1, "l": "Hail"},
	"glacier": {"out": "Elem", "ins": [], "c": 1, "l": "Glacier"},
	"thunderclap": {"out": "Elem", "ins": [], "c": 1, "l": "Thunderclap"},
	"boulder": {"out": "Elem", "ins": [], "c": 1, "l": "Boulder"},
	"lodestone": {"out": "Elem", "ins": [], "c": 1, "l": "Lodestone"},
	# Effects: things that happen.
	"infuse": {"out": "Effect", "ins": ["Elem", "Area"], "c": 4, "l": "Infuse", "slots": ["with", "into"]},
	"bolt": {"out": "Effect", "ins": ["Pt", "Effect"], "c": 3, "l": "Bolt", "bind": {1: "land"}, "slots": ["toward", "on landing"]},
	# A bolt that starts somewhere other than the mage's hand (used when one seal sets off another).
	"dart": {"out": "Effect", "ins": ["Pt", "Pt", "Effect"], "c": 3, "l": "Dart", "bind": {2: "land"}, "slots": ["from", "toward", "on landing"]},
	# Bolts that leave something behind them as they fly: the last input happens every few steps of the way.
	"trailbolt": {"out": "Effect", "ins": ["Pt", "Effect", "Effect"], "c": 4, "l": "Trailing bolt", "bind": {1: "land", 2: "land"}, "slots": ["toward", "on landing", "leaving behind"]},
	"traildart": {"out": "Effect", "ins": ["Pt", "Pt", "Effect", "Effect"], "c": 4, "l": "Trailing dart", "bind": {2: "land", 3: "land"}, "slots": ["from", "toward", "on landing", "leaving behind"]},
	# From where a bolt landed, jump to the nearest creature not yet hit and do the input there, a few times over.
	"bounce": {"out": "Effect", "ins": ["Effect"], "c": 2, "l": "Bounce", "bind": {0: "land"}, "slots": ["doing"]},
	# Stick to the creature nearest a point. When that creature falls, the input happens where it fell.
	"curse": {"out": "Effect", "ins": ["Pt", "Effect"], "c": 3, "l": "Curse", "bind": {1: "ward"}, "slots": ["on the creature nearest", "when it falls"]},
	# Do the input over and over while the aim turns a full circle (the node carries "n").
	"orbit": {"out": "Effect", "ins": ["Effect"], "c": 0, "l": "Orbit", "slots": ["of"]},
	"ward": {"out": "Effect", "ins": ["Area", "Effect"], "c": 6, "l": "Ward", "bind": {1: "ward"}, "slots": ["watching", "when something enters"]},
	"push": {"out": "Effect", "ins": ["Ent"], "c": 2, "l": "Push", "slots": [""]},
	# Do the first input; any creature it fells within a moment sets off the second where it fell.
	"shatter": {"out": "Effect", "ins": ["Effect", "Effect"], "c": 2, "l": "Shatter", "bind": {1: "land"}, "slots": ["doing", "where each one it fells falls"]},
	# Draw the creatures around where the input will happen in toward it, then do it.
	"pull": {"out": "Effect", "ins": ["Effect"], "c": 2, "l": "Pull", "slots": ["then"]},
	"siphon": {"out": "Effect", "ins": ["Effect"], "c": 3, "l": "Siphon", "slots": ["doing"]},
	# The mage is wrapped in an element for a while (player/mage_aura.gd). The node carries "n": the marks.
	"aura": {"out": "Effect", "ins": ["Elem"], "c": 10, "l": "Aura", "slots": ["of"]},
	# Do the input bigger the further the bolt that brought it here flew (spell_caster's grow_*).
	"grow": {"out": "Effect", "ins": ["Effect"], "c": 2, "l": "Grow", "slots": ["then"]},
	# Hold the input back a beat (spell_caster's wait_delay), then do it.
	"wait": {"out": "Effect", "ins": ["Effect"], "c": 1, "l": "Wait", "slots": ["then"]},
	"both": {"out": "Effect", "ins": ["Effect", "Effect"], "c": 0, "l": "Both", "slots": ["", "and"]},
	"then": {"out": "Effect", "ins": ["Effect", "Effect"], "c": 0, "l": "Then", "slots": ["first", "then"]},
	# Echo repeats its input. A node may carry "turns": one angle in degrees per
	# repeat, which swings the aim left (-) or right (+). Without it, three repeats straight ahead.
	"echo": {"out": "Effect", "ins": ["Effect"], "c": 0, "l": "Echo", "slots": ["repeating"]},
	# Pulse repeats its input in the same place, a beat apart. The node carries "n": how many times.
	"pulse": {"out": "Effect", "ins": ["Effect"], "c": 0, "l": "Pulse", "slots": ["repeating"]},
	# Row repeats its input along a line. The node carries "n" (how many), "gap"
	# (metres between them) and "angle" (degrees from the aim; 0 = running away from the mage).
	"row": {"out": "Effect", "ins": ["Effect"], "c": 0, "l": "Row", "slots": ["of"]},
}

## A ward fires this many times before it fades. Its charges are paid for up front.
const WARD_CHARGES := 3
## Doing something n times costs n^REPEAT_POWER times as much, not n times.
## The power is below 1, so every repeat is cheaper than the one before:
## five times costs about 3.3 times as much. Big, stacked spells are the fun
## of the game, so the price of stacking is kept gentle.
const REPEAT_POWER := 0.75
## Each level of nested repeating multiplies the whole spell's cost by this.
const STRAIN_PER_LEVEL := 1.05
## How many times a bounce jumps, how many bursts a trail is charged for, how many times an orbit fires.
const BOUNCES := 3
const TRAIL_DROPS := 4
const ORBIT_STEPS := 8
## The mana a Siphon gives back for each creature its spell kills (the stamp's words say 2).
const SIPHON_MANA := 2
## What a Comet adds to the price of its bolt (the arc over everything, and past shields).
const COMET_COST := 3


## Builds a spell node. Missing inputs become holes (null).
static func make(rune: String, kids: Array = []) -> Dictionary:
	var inputs: Array = []
	for i in R[rune]["ins"].size():
		inputs.append(kids[i] if i < kids.size() else null)
	return {"r": rune, "k": inputs}


## The angles an Echo node repeats at (three times straight ahead unless it says otherwise).
static func echo_turns(node: Dictionary) -> Array:
	return node.get("turns", [0.0, 0.0, 0.0])


## Mana cost of a spell before strain.
static func raw_cost(node) -> int:
	if node == null:
		return 0
	var costs: Array = node["k"].map(raw_cost)
	var base: int = R[node["r"]]["c"]
	match node["r"]:
		"echo", "pulse", "row", "orbit":
			return ceili(pow(repeats(node), REPEAT_POWER) * costs[0])
		"bounce":
			return base + ceili(pow(BOUNCES, REPEAT_POWER) * costs[0])
		"trailbolt", "traildart":
			var last: int = costs.size() - 1
			var rest := 0
			for i in last:
				rest += costs[i]
			return base + rest + ceili(pow(TRAIL_DROPS, REPEAT_POWER) * costs[last])
		"ward":
			return base + costs[0] + ceili(pow(WARD_CHARGES, REPEAT_POWER) * costs[1])
	var sum := base + (COMET_COST if node.get("comet", false) else 0)
	for c in costs:
		sum += c
	return sum


## How many times a repeating rune runs its input (1 for every other rune).
static func repeats(node: Dictionary) -> int:
	match node["r"]:
		"echo":
			return echo_turns(node).size()
		"pulse", "row":
			return node.get("n", 1)
		"orbit":
			return node.get("n", ORBIT_STEPS)
	return 1


## The first node of rune `rune` in the spell, looking depth first, or null.
static func find(node, rune: String):
	if node == null:
		return null
	if node["r"] == rune:
		return node
	for kid in node["k"]:
		var found = find(kid, rune)
		if found != null:
			return found
	return null


## The first essence used anywhere in the spell, or "" (decides a bolt's colour).
static func first_essence(node) -> String:
	if node == null:
		return ""
	if R[node["r"]]["out"] == "Elem":
		return node["r"]
	for kid in node["k"]:
		var found := first_essence(kid)
		if found != "":
			return found
	return ""


## Every element used anywhere in the spell, once each.
static func elements_in(node, found: Array = []) -> Array:
	if node == null:
		return found
	if R[node["r"]]["out"] == "Elem" and not node["r"] in found:
		found.append(node["r"])
	for kid in node["k"]:
		elements_in(kid, found)
	return found


## How many repeating runes (Echo, Pulse, Row, Ward) are nested inside each other.
static func depth(node) -> int:
	if node == null:
		return 0
	var deepest := 0
	for kid in node["k"]:
		deepest = maxi(deepest, depth(kid))
	return deepest + (1 if node["r"] in ["ward", "bounce"] or repeats(node) > 1 else 0)


## What the mage actually pays to cast the spell.
static func cost(node) -> int:
	return ceili(raw_cost(node) * pow(STRAIN_PER_LEVEL, depth(node)))


## How many inputs in the spell are still missing.
static func hole_count(node) -> int:
	if node == null:
		return 1
	var count := 0
	for kid in node["k"]:
		count += hole_count(kid)
	return count


## The spell tree in words, for debugging and tests,
## e.g. "Bolt toward Gaze, on landing Infuse with Fire, into Orb around Landing".
static func describe(node) -> String:
	if node == null:
		return "?"
	var info: Dictionary = R[node["r"]]
	var text: String = info["l"]
	for i in node["k"].size():
		var label: String = info["slots"][i]
		text += (" " if i == 0 else ", ") + (label + " " if label != "" else "") + describe(node["k"][i])
	return text
