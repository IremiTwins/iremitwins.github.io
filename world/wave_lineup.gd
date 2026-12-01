class_name WaveLineup
extends RefCounted
## Who comes in each wave of a wave run (run 230, out of world/waves.gd, which still answers to
## Waves.lineup): later waves are bigger and mix in more of the awkward kinds, each with its own
## chance by wave (`lineup`'s table), together at most AWKWARD_MOST of a wave; callers take the
## last places from wave 6. A kind that needs an answer the mage does not have (ANSWERS) is not
## sent, so a run can never be stuck facing something it has no way to kill.

const AWKWARD_MOST := 0.85      ## at most this share of a wave is awkward kinds (brutes, embers...); the rest are plain


## What the mage needs at least one of to be able to hurt each awkward kind.
## A kind is only sent once the mage has such a word, so a run can never be
## stuck facing something it has no way to kill.
const ANSWERS := {
	"ember": ["water", "lightning", "earth", "frost"],   # anything but fire and wind
	"brute": ["lightning", "frost"],                       # a stun or a freeze gets past its armour
}


static func can_hurt(kind: String, words: Array) -> bool:
	return not ANSWERS.has(kind) or ANSWERS[kind].any(func(word): return word in words)


## The kinds of skeleton in a wave. Later waves are bigger and mix in more of the awkward kinds.
## `words` is what the mage knows (every word, if not given).
static func lineup(number: int, rng: RandomNumberGenerator, words: Array = Spellbook.WORDS.keys()) -> Array:
	var kinds: Array = []
	# The chance of each awkward kind, in the order they are tried. What is left over is plain minions.
	var chances := {
		"brute": clampf((number - 3) * 0.07, 0.0, 0.2) if can_hurt("brute", words) else 0.0,
		"ember": (0.2 if number < 5 else 0.14) if number >= 2 and can_hurt("ember", words) else 0.0,
		"frost": (0.2 if number < 5 else 0.14) if number >= 3 else 0.0,
		"hexer": clampf((number - 2) * 0.05, 0.0, 0.15),
		"stalker": clampf((number - 3) * 0.05, 0.0, 0.14),
		"burster": clampf((number - 4) * 0.05, 0.0, 0.12),
		"shield": clampf((number - 3) * 0.05, 0.0, 0.14),
		"wraith": clampf((number - 4) * 0.04, 0.0, 0.12),
		"splitter": clampf((number - 5) * 0.05, 0.0, 0.12),   # run 229: from wave 6
		"burrower": clampf((number - 6) * 0.04, 0.0, 0.1),    # run 247: from wave 7
	}
	# Together they may take at most AWKWARD_MOST of the wave; past that they are all scaled
	# down alike, so every kind still comes (the ones tried last were crowded out before).
	var total := 0.0
	for kind: String in chances:
		total += chances[kind]
	if total > AWKWARD_MOST:
		for kind: String in chances:
			chances[kind] *= AWKWARD_MOST / total
	for i in mini(2 + number * 2, 22):
		var roll := rng.randf()
		var chosen := "minion"
		for kind: String in chances:
			roll -= chances[kind]
			if roll < 0.0:
				chosen = kind
				break
		kinds.append(chosen)
	# Callers are few: one from wave 6, two from wave 11. They take the place of the last in line.
	for i in clampi((number - 1) / 5, 0, 2):
		kinds[kinds.size() - 1 - i] = "caller"
	return kinds
