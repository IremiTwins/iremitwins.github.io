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
##   and twelve stamped marks (TRAITS below):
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
}

## Where Scatter's five smaller bursts go around the spot, in degrees from the aim (spell_caster's orbit_reach away).
const SCATTER_TURNS := [0.0, 72.0, 144.0, 216.0, 288.0]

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


# --- Recipe -> spell tree ---------------------------------------------------------

## The spell the engine casts for this recipe, or null if the seal is still empty.
##   slots      every spell slot's recipe, so chained seals can be looked up
##   anchor     for a chained seal: the point node where the parent seal went off
##   chain      the slot numbers already being built (stops a seal from holding itself)
static func to_tree(recipe, slots: Array = [], anchor = null, chain: Array = []):
	if not is_complete(recipe):
		return null
	var chained := anchor != null
	var at = anchor if chained else Runes.make("pos", [Runes.make("self")])
	var arrows: Array = recipe["arrows"]
	# Where a line out sends the spell: where the mage looks, or (for a chained seal) ahead of where it started.
	var target := Runes.make("ahead", [at]) if chained else Runes.make("gaze")
	if recipe["eye"]:
		target = Runes.make("seek", [target])

	var spell
	if recipe["aura"] and arrows.is_empty() and not recipe["ward"] and not chained and essence_count(recipe) > 0:
		# No line out: a boon on the mage instead of a burst (player/mage_aura.gd).
		spell = Runes.make("aura", [Runes.make(element_of(recipe))])
		spell["n"] = essence_count(recipe)
		return spell
	if recipe["ward"]:
		var where = target if not arrows.is_empty() else (Runes.make("seek", [at]) if recipe["eye"] else at)
		spell = Runes.make("ward", [Runes.make(WARD_AREA, [where]),
			_placed(recipe, Runes.make("pos", [Runes.make("it")]), slots, chain)])
	elif not arrows.is_empty():
		var on_landing = _landing(recipe, slots, chain)
		if recipe["grow"] and essence_count(recipe) > 0:
			# Everything where it lands is as much bigger as the bolt flew far (spell_caster's grow_*).
			on_landing = Runes.make("grow", [on_landing])
		if recipe["trail"] and essence_count(recipe) > 0:
			# What is left along the way is the plain burst: no rows, pulses or chains.
			var behind := _burst(recipe, Runes.make("here"))
			spell = Runes.make("traildart", [at, target, on_landing, behind]) if chained else Runes.make("trailbolt", [target, on_landing, behind])
		else:
			spell = Runes.make("dart", [at, target, on_landing]) if chained else Runes.make("bolt", [target, on_landing])
	else:
		# No line out: it happens at the mage (or, orbiting, a few steps out from the mage).
		var where = Runes.make("beside", [at]) if recipe["orbit"] else at
		spell = _placed(recipe, Runes.make("seek", [where]) if recipe["eye"] else where, slots, chain)
	# Several lines out, or one that doesn't point straight ahead: repeat once per line, turned its way.
	if arrows.size() > 1 or (arrows.size() == 1 and absf(arrows[0]) > 0.5):
		spell = Runes.make("echo", [spell])
		spell["turns"] = arrows.duplicate()
	if recipe["orbit"]:
		spell = Runes.make("orbit", [spell])
		spell["n"] = Runes.ORBIT_STEPS
	return spell


## What happens at one point, with a curse if the seal has one: the effect is
## then held back until the creature nearest that point falls.
## With a shatter, whatever it fells bursts again (smaller, no other stamps, no chains) where
## it fell. With a pull, the creatures around are dragged in first. With a delay, all of it
## waits a beat before that.
static func _placed(recipe: Dictionary, point: Dictionary, slots: Array, chain: Array):
	var placed = _effect_at(recipe, point, slots, chain) if not recipe["curse"] \
		else Runes.make("curse", [point, _effect_at(recipe, Runes.make("pos", [Runes.make("it")]), slots, chain)])
	if recipe["shatter"] and essence_count(recipe) > 0:   # a seal of chains only has nothing to shatter
		var smaller := _shrunk(recipe)
		for stamp in TRAITS:
			smaller[stamp] = false
		smaller["tokens"] = []
		# It shatters again while it can still get smaller: a three-mark seal goes three deep.
		smaller["shatter"] = essence_count(smaller) < essence_count(recipe)
		placed = Runes.make("shatter", [placed, _placed(smaller, Runes.make("here"), slots, chain)])
	if recipe["pull"] and essence_count(recipe) > 0:
		placed = Runes.make("pull", [placed])
	return Runes.make("wait", [placed]) if recipe["delay"] else placed


## The recipe one size smaller: one mark fewer of each essence that has more than one... as
## long as one mark is left in all.
static func _shrunk(recipe: Dictionary) -> Dictionary:
	var smaller := recipe.duplicate(true)
	for essence in essences_of(smaller):
		if essence_count(smaller) > 1:
			smaller[essence] -= 1
	return smaller


## What happens where a bolt lands: the seal's effect, then any forking and bouncing.
static func _landing(recipe: Dictionary, slots: Array, chain: Array):
	var parts: Array = [_placed(recipe, Runes.make("here"), slots, chain)]
	if recipe["fork"]:
		# Three smaller bolts fly on from where this one landed, fanned out. They do not fork again.
		var smaller := _shrunk(recipe)
		smaller["fork"] = false
		var onward := Runes.make("dart", [Runes.make("here"), Runes.make("ahead", [Runes.make("here")]), _placed(smaller, Runes.make("here"), slots, chain)])
		var fan := Runes.make("echo", [onward])
		fan["turns"] = [-35.0, 0.0, 35.0]
		parts.append(fan)
	if recipe["bounce"]:
		parts.append(Runes.make("bounce", [_placed(recipe, Runes.make("here"), slots, chain)]))
	if recipe["scatter"] and essence_count(recipe) > 0:
		# A moment after it lands, five smaller bursts pop up in a ring around the spot (no other stamps, no chains).
		var smaller := _shrunk(recipe)
		for stamp in TRAITS:
			smaller[stamp] = false
		smaller["tokens"] = []
		var ring := Runes.make("echo", [_placed(smaller, Runes.make("beside", [Runes.make("here")]), slots, chain)])
		ring["turns"] = SCATTER_TURNS.duplicate()
		parts[0] = Runes.make("then", [parts[0], ring])
	if recipe["return"]:
		# One bolt back from where it landed, bursting smaller a few steps short of the mage.
		var back := _shrunk(recipe)
		for stamp in ["fork", "bounce", "return", "curse"]:
			back[stamp] = false
		parts.append(Runes.make("dart", [Runes.make("here"), Runes.make("homeward", [Runes.make("here")]), _placed(back, Runes.make("here"), slots, chain)]))
	return _all(parts)


## Everything that happens at one point: the burst (spread into rows and
## repeated in pulses if the seal says so), then any chained seals.
static func _effect_at(recipe: Dictionary, point: Dictionary, slots: Array, chain: Array):
	var parts: Array = []
	if essence_count(recipe) > 0:
		var rows: Array = recipe["rows"]
		var burst := _burst(recipe, Runes.make("spot", [point]) if not rows.is_empty() else point)
		if not rows.is_empty():
			var lines: Array = []
			for angle in rows:
				var row := Runes.make("row", [burst])
				row["n"] = ROW_LENGTH
				row["gap"] = burst_radius(recipe) * 1.5
				row["angle"] = angle
				lines.append(row)
			burst = _all(lines)
		if recipe["dots"] > 0:
			burst = Runes.make("pulse", [burst])
			burst["n"] = recipe["dots"] + 1
		parts.append(burst)
	for slot in recipe["tokens"]:
		# A chained seal goes off from this point. One that would loop back on itself fizzles (a hole).
		var blocked: bool = slot in chain or chain.size() >= MAX_CHAIN_DEPTH or slot >= slots.size()
		parts.append(null if blocked else to_tree(slots[slot], slots, point, chain + [slot]))
	return _all(parts)


## The seal's element poured into the area around `point`.
static func _burst(recipe: Dictionary, point: Dictionary) -> Dictionary:
	var area := Runes.make(SIZE_RUNES[size_index(recipe)], [point])
	return Runes.make("infuse", [Runes.make(element_of(recipe)), area])


## Seals to load on the board and take apart (sandbox, key E): each shows an idea worth stealing.
const EXAMPLES := [
	{"name": "Wildfire", "note": "Trail: the bolt burns the whole way, not only where it lands.", "seal": {"fire": 1, "wind": 1, "arrows": [0.0], "trail": true}},
	{"name": "Chain lightning", "note": "Bounce: one bolt, four creatures.", "seal": {"lightning": 2, "arrows": [0.0], "bounce": true, "eye": true}},
	{"name": "Hydra", "note": "Fork on three bolts: nine more fly on from where they land.", "seal": {"frost": 2, "arrows": [-30.0, 0.0, 30.0], "fork": true}},
	{"name": "Storm cloak", "note": "Orbit with no line out: the bursts circle you, and spare you.", "seal": {"water": 1, "lightning": 1, "orbit": true}},
	{"name": "Lighthouse", "note": "Orbit with a line out: the bolt is fired all the way round.", "seal": {"fire": 2, "arrows": [0.0], "orbit": true}},
	{"name": "Grudge", "note": "Curse: nothing happens until the marked creature falls. Then everything does.", "seal": {"earth": 1, "wind": 2, "arrows": [0.0], "curse": true, "dots": 1}},
	{"name": "Plague", "note": "Curse and bounce: every creature it jumps to is marked too.", "seal": {"fire": 1, "lightning": 1, "arrows": [0.0], "curse": true, "bounce": true}},
	{"name": "Glacier road", "note": "Trail, fork and a row: a lot of ice, very quickly.", "seal": {"frost": 1, "earth": 1, "arrows": [0.0], "trail": true, "fork": true, "rows": [90.0]}},
	{"name": "Thunder garden", "note": "A seeking ward that sets off rows of lightning, over and over.", "seal": {"lightning": 4, "ward": true, "eye": true, "rows": [90.0], "dots": 4, "arrows": [0.0]}},
	{"name": "Fuse", "note": "Delay with a line out: the bolt lands, a ring closes in, then it bursts. Lure them onto it.", "seal": {"fire": 2, "arrows": [0.0], "delay": true}},
	{"name": "Ripple mine", "note": "Delay with no line out and dots: step away before it goes, then it pulses where you stood.", "seal": {"water": 1, "lightning": 1, "delay": true, "dots": 2}},
	{"name": "Second wind", "note": "Aura with no line out: wind and earth wrap you, fast and hard to hurt, for a while.", "seal": {"wind": 1, "earth": 1, "aura": true}},
	{"name": "Boomerang", "note": "Return: out and back. It bursts where it lands, then again in front of you on the way home.", "seal": {"frost": 2, "arrows": [0.0], "return": true}},
	{"name": "Whirlpool", "note": "Pull: the crowd is dragged in, then a wide burst of water catches them all.", "seal": {"water": 2, "arrows": [0.0], "pull": true}},
	{"name": "Domino", "note": "Shatter on a huge bolt: each kill bursts again, smaller, and those kills burst too.", "seal": {"lightning": 3, "arrows": [0.0], "shatter": true}},
	{"name": "Firework", "note": "Scatter: one bolt, then a ring of five smaller bursts around where it lands. Add dots and the ring pulses too.", "seal": {"fire": 2, "arrows": [0.0], "scatter": true}},
	{"name": "Long shot", "note": "Grow: aim far. A small bolt that has flown the length of the clearing lands twice as wide.", "seal": {"fire": 1, "wind": 1, "arrows": [0.0], "grow": true}},
	{"name": "Everything", "note": "Fork, bounce, trail, orbit and curse at once. Expensive. Try it with a full surge.", "seal": {"fire": 2, "water": 2, "arrows": [-45.0, 0.0, 45.0], "fork": true, "bounce": true, "trail": true, "orbit": true, "curse": true}},
]


## Joins effects so they all happen together.
static func _all(effects: Array):
	var joined = effects[0]
	for i in range(1, effects.size()):
		joined = Runes.make("both", [joined, effects[i]])
	return joined


static func cost(recipe, slots: Array = [], own_slot := -1) -> int:
	return Runes.cost(to_tree(recipe, slots, null, [own_slot] if own_slot >= 0 else []))


# --- Recipe -> plain words ----------------------------------------------------------

static func _list(words: Array) -> String:
	if words.size() <= 1:
		return "".join(words)
	return ", ".join(words.slice(0, -1)) + " and " + words[words.size() - 1]


static func _capital(text: String) -> String:
	return text[0].to_upper() + text.substr(1)


## Where a line at this angle sends the spell, in words.
static func _aim_words(angle: float) -> String:
	if absf(angle) < 20.0:
		return "where you look"
	if absf(angle) > 135.0:
		return "behind you"
	return "to the %s of where you look" % ("right" if angle > 0.0 else "left")


## Sentences saying what casting this seal will do.
static func describe(recipe) -> String:
	if not is_complete(recipe):
		return "Nothing yet."
	var made_of := element_word(recipe)
	var size: String = SIZE_WORDS[size_index(recipe)]
	var burst := "nothing of its own"
	if essence_count(recipe) > 0:
		# Some elements are a thing, not a burst of stuff: "a huge boulder", not "a huge burst of boulder".
		var thing: bool = element_of(recipe) in THINGS
		burst = "a %s %s" % [size, made_of] if thing else "a %s burst of %s" % [size, made_of]
		if not recipe["rows"].is_empty():
			burst = "%s of %s %s" % ["a row" if recipe["rows"].size() == 1 else "%d rows" % recipe["rows"].size(), size,
				made_of + "s" if thing else "bursts of " + made_of]
		if recipe["dots"] > 0:
			burst += ", %d times over" % (recipe["dots"] + 1)
	var arrows: Array = recipe["arrows"]
	var seeking: bool = recipe["eye"]
	var text: String
	if recipe["ward"]:
		var where := "on the nearest creature" if seeking else "at your feet"
		if arrows.size() == 1:
			where = "on the creature nearest to where you look" if seeking else _aim_words(arrows[0])
		elif arrows.size() > 1:
			where = "in %d places around where you look" % arrows.size()
		text = "%s %s and wait%s. The first %d creatures to step in set off %s under them." % [
			"A ward is drawn" if arrows.size() <= 1 else "Wards are drawn", where,
			"s" if arrows.size() <= 1 else "", Runes.WARD_CHARGES, burst]
	elif arrows.is_empty():
		text = "%s %s." % [_capital(burst), "on the nearest creature" if seeking else "around you"]
	elif arrows.size() == 1:
		var aim := "at the creature nearest to where you look" if seeking else _aim_words(arrows[0])
		text = "A bolt flies %s and lands in %s." % [aim, burst]
	else:
		text = "%d bolts fan out the way the lines point%s. Each lands in %s." % [arrows.size(),
			", each at the nearest creature" if seeking else "", burst]
	if essence_count(recipe) == 0:
		# A seal that holds only other seals: say where they go off, not that "nothing" bursts.
		text = "Nothing of its own happens %s." % ("where the bolt lands" if not arrows.is_empty() and not recipe["ward"]
			else "under whoever steps into the ward" if recipe["ward"] else "around you")
	for slot in recipe["tokens"]:
		text += " %s slot %d's seal goes off from there." % ["Then" if essence_count(recipe) > 0 else "But", slot + 1]
	var flies: bool = not arrows.is_empty() and not recipe["ward"]
	if recipe["curse"]:
		text += " Cursed: none of it happens at once. It sticks to the nearest creature and goes off when that creature falls."
	if recipe["trail"] and flies:
		text += " The bolt leaves a %s burst behind it every few steps." % size
	if recipe["fork"] and flies:
		text += " Where it lands it forks into three smaller bolts that fly on."
	if recipe["bounce"] and flies:
		text += " Then it bounces to the next nearest creature, %d times." % Runes.BOUNCES
	if recipe["pull"] and essence_count(recipe) > 0:
		text += " It drags the creatures around it in first."
	if recipe["shatter"] and essence_count(recipe) > 0:   # a seal of chains only has nothing to shatter
		text += " Whatever it kills bursts again, smaller."
	if recipe["delay"]:
		text += " Delayed: each burst waits a beat first."
	if recipe["orbit"]:
		text += " All of this happens %d times over, turning a full circle around you." % Runes.ORBIT_STEPS
	if recipe["aura"] and arrows.is_empty() and not recipe["ward"] and essence_count(recipe) > 0:
		return "It wraps you in %s for %d seconds instead of bursting: %s." % [element_word(recipe), int(MageAura.BASE_TIME + MageAura.TIME_PER_MARK * essence_count(recipe)), _aura_words(recipe)]
	if recipe["return"] and flies:
		text += " Then it flies back toward you and bursts again, smaller."
	if recipe["scatter"] and flies and essence_count(recipe) > 0:
		text += " A moment after it lands, five smaller bursts pop up in a ring around it."
	if recipe["grow"] and flies and essence_count(recipe) > 0:
		text += " The further it flies before it lands, the bigger that burst, up to twice as wide."
	if recipe["aura"] and not arrows.is_empty():
		text += " (Aura works only with no line out.)"
	var idle: Array = ["fork", "bounce", "trail", "return", "grow", "scatter"].filter(func(stamp): return recipe[stamp] and not flies)
	if not idle.is_empty():
		text += " (%s needs a line out, with no ring, to do anything.)" % _capital(_list(idle))
	return text


## What an aura of this seal's essences does, in a few words.
static func _aura_words(recipe: Dictionary) -> String:
	var words := {"fire": "fire bursts around you", "frost": "frost bursts around you", "lightning": "lightning bursts around you",
		"water": "it heals you", "wind": "you move faster", "earth": "hits on you are halved"}
	return " and ".join(essences_of(recipe).map(func(e): return words[e]))


## A short name for a spell slot, e.g. "Fire bolt", "3 water and lightning bolts", "Frost ward".
static func short_name(recipe) -> String:
	if not is_complete(recipe):
		return "Empty"
	var made_of := element_word(recipe) if essence_count(recipe) > 0 else "chain"
	var form := "burst"
	var bolts: int = recipe["arrows"].size()
	if recipe["ward"]:
		form = "ward"
	elif bolts == 1:
		form = "bolt"
	elif bolts > 1:
		return "%d %s bolts" % [bolts, made_of]
	elif not recipe["rows"].is_empty():
		form = "row"
	return _capital(made_of) + " " + form
