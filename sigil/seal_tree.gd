class_name SealTree
extends RefCounted
## From a seal's recipe to the spell tree the engine casts (run 260, out of sigil/seal.gd, which
## keeps the recipe, its numbers and `Seal.to_tree`, which calls `build`): where it goes off,
## what happens where it lands (forks, bounces, scatter, a sentry, a return), what happens at a
## point (rows, pulses, chained seals), and the stamps that wrap it (curse, shatter, siphon,
## pull, delay, echoes, mirror, orbit). The spell tree's nodes are sigil/runes.gd's.

## The spell the engine casts for this recipe, or null if the seal is still empty.
##   slots      every spell slot's recipe, so chained seals can be looked up
##   anchor     for a chained seal: the point node where the parent seal went off
##   chain      the slot numbers already being built (stops a seal from holding itself)
static func build(recipe, slots: Array = [], anchor = null, chain: Array = []):
	if not Seal.is_complete(recipe):
		return null
	var chained := anchor != null
	var at = anchor if chained else Runes.make("pos", [Runes.make("self")])
	var arrows: Array = recipe["arrows"]
	# Where a line out sends the spell: where the mage looks, or (for a chained seal) ahead of where it started.
	var target := Runes.make("ahead", [at]) if chained else Runes.make("gaze")
	if recipe["eye"]:
		target = Runes.make("seek", [target])

	var spell
	if recipe["aura"] and arrows.is_empty() and not recipe["ward"] and not chained and Seal.essence_count(recipe) > 0:
		# No line out: a boon on the mage instead of a burst (player/mage_aura.gd).
		spell = Runes.make("aura", [Runes.make(Seal.element_of(recipe))])
		spell["n"] = Seal.essence_count(recipe)
		return spell
	if recipe["ward"]:
		var near = Runes.make("beside", [at]) if recipe["mirror"] else at
		var where = target if not arrows.is_empty() else (Runes.make("seek", [near]) if recipe["eye"] else near)
		spell = Runes.make("ward", [Runes.make(Seal.WARD_AREA, [where]),
			placed(recipe, Runes.make("pos", [Runes.make("it")]), slots, chain)])
	elif not arrows.is_empty():
		var on_landing = landing(recipe, slots, chain)
		if recipe["grow"] and Seal.essence_count(recipe) > 0:
			# Everything where it lands is as much bigger as the bolt flew far (spell_caster's grow_*).
			on_landing = Runes.make("grow", [on_landing])
		if recipe["trail"] and Seal.essence_count(recipe) > 0 and not recipe["comet"]:   # a comet is too high to leave a trail
			# What is left along the way is the plain burst: no rows, pulses or chains.
			var behind := burst(recipe, Runes.make("here"))
			spell = Runes.make("traildart", [at, target, on_landing, behind]) if chained else Runes.make("trailbolt", [target, on_landing, behind])
		else:
			spell = Runes.make("dart", [at, target, on_landing]) if chained else Runes.make("bolt", [target, on_landing])
			if recipe["comet"]:
				spell["comet"] = true   # it flies in an arc and comes down from above (spell_caster's comet_*)
	else:
		# No line out: it happens at the mage (or, orbiting or mirrored, a few steps out from the mage).
		var where = Runes.make("beside", [at]) if recipe["orbit"] or recipe["mirror"] else at
		spell = placed(recipe, Runes.make("seek", [where]) if recipe["eye"] else where, slots, chain)
	# Several lines out, or one that doesn't point straight ahead: repeat once per line, turned its way.
	if arrows.size() > 1 or (arrows.size() == 1 and absf(arrows[0]) > 0.5):
		spell = Runes.make("echo", [spell])
		spell["turns"] = arrows.duplicate()
	if recipe["mirror"]:
		# All of it again at the same moment, turned straight round (spell_caster runs both with no gap).
		spell = Runes.make("echo", [spell])
		spell["turns"] = [0.0, Seal.MIRROR_TURN]
		spell["gap"] = 0.0
	if recipe["orbit"]:
		spell = Runes.make("orbit", [spell])
		spell["n"] = Runes.ORBIT_STEPS
	return spell


## What happens at one point, with a curse if the seal has one: the effect is
## then held back until the creature nearest that point falls.
## With a shatter, whatever it fells bursts again (smaller, no other stamps, no chains) where
## it fell. With a pull, the creatures around are dragged in first. With a delay, all of it
## waits a beat before that.
static func placed(recipe: Dictionary, point: Dictionary, slots: Array, chain: Array):
	var result = effect_at(recipe, point, slots, chain) if not recipe["curse"] \
		else Runes.make("curse", [point, effect_at(recipe, Runes.make("pos", [Runes.make("it")]), slots, chain)])
	if recipe["shatter"] and Seal.essence_count(recipe) > 0:   # a seal of chains only has nothing to shatter
		var smaller := shrunk(recipe)
		for stamp in Seal.TRAITS:
			smaller[stamp] = false
		smaller["tokens"] = []
		smaller["siphon"] = recipe["siphon"]   # what the shards kill still gives mana back
		# It shatters again while it can still get smaller: a three-mark seal goes three deep.
		smaller["shatter"] = Seal.essence_count(smaller) < Seal.essence_count(recipe)
		result = Runes.make("shatter", [result, placed(smaller, Runes.make("here"), slots, chain)])
	if recipe["siphon"] and Seal.essence_count(recipe) > 0:
		result = Runes.make("siphon", [result])   # each kill gives mana back (spell_caster's siphon_*)
	if recipe["pull"] and Seal.essence_count(recipe) > 0:
		result = Runes.make("pull", [result])
	return Runes.make("wait", [result]) if recipe["delay"] else result


## The recipe one size smaller: one mark fewer of each essence that has more than one... as
## long as one mark is left in all.
static func shrunk(recipe: Dictionary) -> Dictionary:
	var smaller := recipe.duplicate(true)
	for essence in Seal.essences_of(smaller):
		if Seal.essence_count(smaller) > 1:
			smaller[essence] -= 1
	return smaller


## What happens where a bolt lands: the seal's effect, then any forking and bouncing.
static func landing(recipe: Dictionary, slots: Array, chain: Array):
	var parts: Array = [placed(recipe, Runes.make("here"), slots, chain)]
	if recipe["fork"]:
		# Three smaller bolts fly on from where this one landed, fanned out. They do not fork again.
		var smaller := shrunk(recipe)
		smaller["fork"] = false
		var onward := Runes.make("dart", [Runes.make("here"), Runes.make("ahead", [Runes.make("here")]), placed(smaller, Runes.make("here"), slots, chain)])
		var fan := Runes.make("echo", [onward])
		fan["turns"] = [-35.0, 0.0, 35.0]
		parts.append(fan)
	if recipe["bounce"]:
		parts.append(Runes.make("bounce", [placed(recipe, Runes.make("here"), slots, chain)]))
	if recipe["scatter"] and Seal.essence_count(recipe) > 0:
		# A moment after it lands, five smaller bursts pop up in a ring around the spot (no other stamps, no chains).
		var smaller := shrunk(recipe)
		for stamp in Seal.TRAITS:
			smaller[stamp] = false
		smaller["tokens"] = []
		var ring := Runes.make("echo", [placed(smaller, Runes.make("beside", [Runes.make("here")]), slots, chain)])
		ring["turns"] = Seal.SCATTER_TURNS.duplicate()
		parts[0] = Runes.make("then", [parts[0], ring])
	if recipe["sentry"] and Seal.essence_count(recipe) > 0:
		# Run 218: it stays where it landed and fires smaller bolts at the nearest creature, a beat
		# apart (each picks the nearest again as it goes; no other stamps, no chains).
		var shot := shrunk(recipe)
		for stamp in Seal.TRAITS:
			shot[stamp] = false
		shot["tokens"] = []
		var volley := Runes.make("pulse", [Runes.make("dart", [Runes.make("here"), Runes.make("seek", [Runes.make("here")]), placed(shot, Runes.make("here"), slots, chain)])])
		volley["n"] = Seal.SENTRY_SHOTS
		volley["sentry"] = true   # the caster hangs its rune over the spot while it fires (run 224)
		parts.append(volley)
	if recipe["return"]:
		# One bolt back from where it landed, bursting smaller a few steps short of the mage.
		var back := shrunk(recipe)
		for stamp in ["fork", "bounce", "return", "curse"]:
			back[stamp] = false
		parts.append(Runes.make("dart", [Runes.make("here"), Runes.make("homeward", [Runes.make("here")]), placed(back, Runes.make("here"), slots, chain)]))
	return all_of(parts)


## Everything that happens at one point: the burst (spread into rows and
## repeated in pulses if the seal says so), then any chained seals.
static func effect_at(recipe: Dictionary, point: Dictionary, slots: Array, chain: Array):
	var parts: Array = []
	if Seal.essence_count(recipe) > 0:
		var rows: Array = recipe["rows"]
		var blast := burst(recipe, Runes.make("spot", [point]) if not rows.is_empty() else point)
		if not rows.is_empty():
			var lines: Array = []
			for angle in rows:
				var row := Runes.make("row", [blast])
				row["n"] = Seal.ROW_LENGTH
				row["gap"] = Seal.burst_radius(recipe) * 1.5
				row["angle"] = angle
				lines.append(row)
			blast = all_of(lines)
		if recipe["dots"] > 0:
			blast = Runes.make("pulse", [blast])
			blast["n"] = recipe["dots"] + 1
		parts.append(blast)
	for slot in recipe["tokens"]:
		# A chained seal goes off from this point. One that would loop back on itself fizzles (a hole).
		var blocked: bool = slot in chain or chain.size() >= Seal.MAX_CHAIN_DEPTH or slot >= slots.size()
		parts.append(null if blocked else build(slots[slot], slots, point, chain + [slot]))
	return all_of(parts)


## The seal's element poured into the area around `point`.
static func burst(recipe: Dictionary, point: Dictionary) -> Dictionary:
	var area := Runes.make(Seal.SIZE_RUNES[Seal.size_index(recipe)], [point])
	return Runes.make("infuse", [Runes.make(Seal.element_of(recipe)), area])


## Joins effects so they all happen together.
static func all_of(effects: Array):
	var joined = effects[0]
	for i in range(1, effects.size()):
		joined = Runes.make("both", [joined, effects[i]])
	return joined
