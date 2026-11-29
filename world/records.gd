class_name Records
extends RefCounted
## What the game keeps between visits that is not a seal or a setting: the furthest wave
## ever reached in a wave run (shown on the title's Waves card and on the end-of-run
## screen), the blends ever cast in a wave run (the count is on the Waves card), and the
## reactions seen in a wave run that turned one patch into another ("puddle>steam").
## It lives in its own small file, so no older save has to change.
## Tests turn saves off (Spellbook.use_saves), and then nothing is read or written.

static var path := "user://records.cfg"   ## a variable only so tests can point it elsewhere
static var best_wave := 0   ## the furthest wave ever reached
static var blends: Array = []   ## the blends ever cast in a wave run (element names)
static var reactions: Array = []   ## the reactions seen in a wave run, as "from>to" (Elements.reactions())
static var _loaded := false


## Reads the file once per session.
static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	if not Spellbook.use_saves:
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		best_wave = maxi(best_wave, int(cfg.get_value("records", "best_wave", 0)))
		var kept = cfg.get_value("records", "blends", [])
		if kept is Array:
			for blend in kept:
				if blend is String and Elements.BLENDS.values().has(blend) and not blend in blends:
					blends.append(blend)
		var seen = cfg.get_value("records", "reactions", [])
		var known: Array = Elements.reactions().map(func(r): return key(r["from"], r["to"]))
		if seen is Array:
			for reaction in seen:
				if reaction is String and reaction in known and not reaction in reactions:
					reactions.append(reaction)


## A wave run has reached `wave`: keep it if it is the furthest yet.
static func reached(wave: int) -> void:
	load_once()
	if wave <= best_wave:
		return
	best_wave = wave
	_save()


## Blends cast in a wave run: keep any not seen before. Returns how many were new.
static func cast_blends(found: Array) -> int:
	load_once()
	var fresh := found.filter(func(b): return Elements.BLENDS.values().has(b) and not b in blends)
	if fresh.is_empty():
		return 0
	blends.append_array(fresh)
	_save()
	return fresh.size()


## How a reaction is kept: "from>to".
static func key(from: String, to: String) -> String:
	return from + ">" + to


## A patch turned into another in a wave run: keep it if it is new. Returns whether it was.
static func found_reaction(from: String, to: String) -> bool:
	load_once()
	var reaction := key(from, to)
	if reaction in reactions:
		return false
	reactions.append(reaction)
	_save()
	return true


static func _save() -> void:
	if not Spellbook.use_saves:
		return
	var cfg := ConfigFile.new()
	cfg.load(path)   # keep anything else the file holds
	cfg.set_value("records", "best_wave", best_wave)
	cfg.set_value("records", "blends", blends)
	cfg.set_value("records", "reactions", reactions)
	cfg.save(path)


## The furthest wave ever reached (0 if no wave run yet).
static func best() -> int:
	load_once()
	return best_wave
