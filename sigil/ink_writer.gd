class_name InkWriter
extends RefCounted
## The other direction from sigil/ink_reader.gd (split out in run 180): a recipe laid out as
## clean marks, as if it had been drawn perfectly. Used for the seals the mage starts with,
## the examples, the lessons' faint seals and the pieces mode, so each is an example to learn from.

const RADIUS := 118.0   ## the tidy circle's radius, in canvas units (the board's CIRCLE_RADIUS)


## Lays a recipe out as clean marks, as if it had been drawn perfectly.
## Used for the spells the mage starts with, so each is an example to learn from.
static func ink_for(recipe: Dictionary) -> Array:
	var marks: Array = []
	var center := Vector2(InkReader.CANVAS / 2.0, InkReader.CANVAS / 2.0 + 8.0)
	var radius := RADIUS
	marks.append(InkReader.with_id({"k": "loop", "c": center, "r": radius}))
	if recipe["ward"]:
		marks.append(InkReader.with_id({"k": "loop", "c": center, "r": radius * 0.68}))
	var essences: Array = []
	for essence in Seal.ESSENCES:
		for i in recipe[essence]:
			essences.append(essence)
	var glyph_size := minf(42.0, 132.0 / maxf(essences.size(), 1.0))
	for i in essences.size():
		var x := (i - (essences.size() - 1) / 2.0) * glyph_size * 1.2
		marks.append(InkReader.with_id({"k": "glyph", "rune": essences[i], "c": center + Vector2(x, -4.0), "s": glyph_size}))
	for i in recipe["dots"]:
		marks.append(InkReader.with_id({"k": "dot", "c": center + Vector2((i - (recipe["dots"] - 1) / 2.0) * 16.0, 44.0)}))
	if recipe["eye"]:
		marks.append(InkReader.with_id({"k": "loop", "c": center + Vector2(0.0, -48.0), "r": 11.0}))
	for i in recipe["tokens"].size():
		marks.append(InkReader.token(recipe["tokens"][i], center + Vector2(-44.0 + i * 30.0, 62.0)))
	var stamps: Array = Seal.TRAITS.keys().filter(func(name): return recipe.get(name, false))
	for i in stamps.size():
		marks.append(InkReader.stamp(stamps[i], center + Vector2((i - (stamps.size() - 1) / 2.0) * 30.0, 90.0)))
	for angle in recipe["arrows"]:
		var out := Vector2(sin(deg_to_rad(angle)), -cos(deg_to_rad(angle)))
		marks.append(InkReader.with_id({"k": "line", "a": center + out * radius * 0.78, "b": center + out * radius * 1.5}))
	for angle in recipe["rows"]:
		var along := Vector2(sin(deg_to_rad(angle)), -cos(deg_to_rad(angle)))
		var aside := along.orthogonal() * radius * 0.5  # off-centre, clear of the essences
		marks.append(InkReader.with_id({"k": "line", "a": center + aside - along * radius * 1.3, "b": center + aside + along * radius * 1.3}))
	return marks
