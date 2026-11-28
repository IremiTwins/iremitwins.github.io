class_name CastChange
extends RefCounted
## What a key pressed on a beat does to the spell being cast (the rule only; the
## timing of the beats is in player/player.gd). Works on a copy of the recipe.

const MAX_LIVE_MARKS := 4    ## essence marks a spell can hold, counting ones added mid-cast
const MAX_LIVE_BOLTS := 11   ## bolts a spell can throw, counting ones added mid-cast
const BOLT_SPREAD := 30.0    ## degrees between each new pair of bolts and the last


## Returns [did it work, a word or two for the cast bar, the changed recipe].
##   "essence"  one more mark of that essence (`value`): bigger, or a blend if it is a second kind
##   "more"     two more bolts (or, for a spell that does not fly, one bolt: it flies)
##   "bigger"   one more mark of what it already holds
##   "self"     no bolts: it goes off around the mage
## `book` is the Spellbook, asked which essences the mage has the scroll for.
static func apply(recipe: Dictionary, kind: String, value, book) -> Array:
	var changed: Dictionary = recipe.duplicate(true)
	var label := ""
	var kinds := Seal.essences_of(changed)
	match kind:
		"essence":
			if not book.knows(value):
				return [false, "no scroll for " + value, recipe]
			if not value in kinds and kinds.size() >= 2:
				return [false, "two essences at most", recipe]
			if Seal.essence_count(changed) >= MAX_LIVE_MARKS:
				return [false, "full", recipe]
			changed[value] += 1
			label = Seal.element_word(changed)
		"bigger":
			if kinds.is_empty() or Seal.essence_count(changed) >= MAX_LIVE_MARKS:
				return [false, "full" if not kinds.is_empty() else "nothing to grow", recipe]
			changed[kinds[0]] += 1
			label = "bigger"
		"more":
			if changed["arrows"].is_empty():
				changed["arrows"] = [0.0]
				label = "it flies"
			elif changed["arrows"].size() + 2 > MAX_LIVE_BOLTS:
				return [false, "full", recipe]
			else:
				var spread := BOLT_SPREAD
				while changed["arrows"].has(spread):
					spread += BOLT_SPREAD
				changed["arrows"].append_array([-spread, spread])
				label = "%d bolts" % changed["arrows"].size()
		"self":
			if changed["arrows"].is_empty():
				return [false, "already on you", recipe]
			changed["arrows"] = []
			label = "on yourself"
	if not Seal.is_complete(changed):
		return [false, "nothing to change", recipe]
	return [true, label, changed]


## A perfect beat also makes the spell one size bigger, if it can be. Returns the
## grown recipe, or the same one when it cannot grow.
static func grown(recipe: Dictionary) -> Dictionary:
	var kinds := Seal.essences_of(recipe)
	if kinds.is_empty() or Seal.essence_count(recipe) >= MAX_LIVE_MARKS:
		return recipe
	var bigger: Dictionary = recipe.duplicate(true)
	bigger[kinds[0]] += 1
	return bigger
