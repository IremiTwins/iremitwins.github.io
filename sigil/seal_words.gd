class_name SealWords
extends RefCounted
## A seal in plain words, split out of sigil/seal.gd (which holds the recipe rules): what
## casting it will do (describe, shown under the board and in the lessons) and its short
## name (short_name: "Fire bolt", on the slots and the casting ring).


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
	if not Seal.is_complete(recipe):
		return "Nothing yet."
	var made_of := Seal.element_word(recipe)
	var size: String = Seal.SIZE_WORDS[Seal.size_index(recipe)]
	var burst := "nothing of its own"
	if Seal.essence_count(recipe) > 0:
		# Some elements are a thing, not a burst of stuff: "a huge boulder", not "a huge burst of boulder".
		var thing: bool = Seal.element_of(recipe) in Seal.THINGS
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
	if Seal.essence_count(recipe) == 0:
		# A seal that holds only other seals: say where they go off, not that "nothing" bursts.
		text = "Nothing of its own happens %s." % ("where the bolt lands" if not arrows.is_empty() and not recipe["ward"]
			else "under whoever steps into the ward" if recipe["ward"] else "around you")
	for slot in recipe["tokens"]:
		text += " %s slot %d's seal goes off from there." % ["Then" if Seal.essence_count(recipe) > 0 else "But", slot + 1]
	var flies: bool = not arrows.is_empty() and not recipe["ward"]
	if recipe["curse"]:
		text += " Cursed: none of it happens at once. It sticks to the nearest creature and goes off when that creature falls."
	if recipe["trail"] and flies:
		text += " The bolt leaves a %s burst behind it every few steps." % size
	if recipe["fork"] and flies:
		text += " Where it lands it forks into three smaller bolts that fly on."
	if recipe["bounce"] and flies:
		text += " Then it bounces to the next nearest creature, %d times." % Runes.BOUNCES
	if recipe["pull"] and Seal.essence_count(recipe) > 0:
		text += " It drags the creatures around it in first."
	if recipe["siphon"] and Seal.essence_count(recipe) > 0:
		text += " Every creature it kills gives back %d mana." % Runes.SIPHON_MANA
	if recipe["shatter"] and Seal.essence_count(recipe) > 0:   # a seal of chains only has nothing to shatter
		text += " Whatever it kills bursts again, smaller."
	if recipe["delay"]:
		text += " Delayed: each burst waits a beat first."
	if recipe["mirror"] and not (recipe["aura"] and arrows.is_empty() and not recipe["ward"]):
		text += " Mirrored: all of it is cast again at the same moment, straight behind you."
	if recipe["orbit"]:
		text += " All of this happens %d times over, turning a full circle around you." % Runes.ORBIT_STEPS
	if recipe["aura"] and arrows.is_empty() and not recipe["ward"] and Seal.essence_count(recipe) > 0:
		return "It wraps you in %s for %d seconds instead of bursting: %s." % [Seal.element_word(recipe), int(MageAura.BASE_TIME + MageAura.TIME_PER_MARK * Seal.essence_count(recipe)), _aura_words(recipe)]
	if recipe["return"] and flies:
		text += " Then it flies back toward you and bursts again, smaller."
	if recipe["scatter"] and flies and Seal.essence_count(recipe) > 0:
		text += " A moment after it lands, five smaller bursts pop up in a ring around it."
	if recipe["sentry"] and flies and Seal.essence_count(recipe) > 0:
		text += " Where it lands it stays and fires %d smaller bolts at the nearest creature, a beat apart." % Seal.SENTRY_SHOTS
	if recipe["comet"] and flies:
		text += " It arcs high and comes down onto the spot from above: over cover, and no shield stops it."
		if recipe["trail"]:
			text += " (Trail does nothing on a comet: it is too high.)"
	if recipe["grow"] and flies and Seal.essence_count(recipe) > 0:
		text += " The further it flies before it lands, the bigger that burst, up to twice as wide."
	if recipe["aura"] and not arrows.is_empty():
		text += " (Aura works only with no line out.)"
	var idle: Array = ["fork", "bounce", "trail", "return", "grow", "scatter", "comet", "sentry"].filter(func(stamp): return recipe[stamp] and not flies)
	if not idle.is_empty():
		text += " (%s needs a line out, with no ring, to do anything.)" % _capital(_list(idle))
	return text


## What an aura of this seal's essences does, in a few words.
static func _aura_words(recipe: Dictionary) -> String:
	var words := {"fire": "fire bursts around you", "frost": "frost bursts around you", "lightning": "lightning bursts around you",
		"water": "it heals you", "wind": "you move faster", "earth": "hits on you are halved"}
	return " and ".join(Seal.essences_of(recipe).map(func(e): return words[e]))


## A short name for a spell slot, e.g. "Fire bolt", "3 water and lightning bolts", "Frost ward".
static func short_name(recipe) -> String:
	if not Seal.is_complete(recipe):
		return "Empty"
	var made_of := Seal.element_word(recipe) if Seal.essence_count(recipe) > 0 else "chain"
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
