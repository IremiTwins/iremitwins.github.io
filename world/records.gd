class_name Records
extends RefCounted
## What the game keeps between visits that is not a seal or a setting: for now, the
## furthest wave ever reached in a wave run (shown on the title's Waves card and on the
## end-of-run screen). It lives in its own small file, so no older save has to change.
## Tests turn saves off (Spellbook.use_saves), and then nothing is read or written.

static var path := "user://records.cfg"   ## a variable only so tests can point it elsewhere
static var best_wave := 0   ## the furthest wave ever reached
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


## A wave run has reached `wave`: keep it if it is the furthest yet.
static func reached(wave: int) -> void:
	load_once()
	if wave <= best_wave:
		return
	best_wave = wave
	if Spellbook.use_saves:
		var cfg := ConfigFile.new()
		cfg.load(path)   # keep anything else the file holds
		cfg.set_value("records", "best_wave", best_wave)
		cfg.save(path)


## The furthest wave ever reached (0 if no wave run yet).
static func best() -> int:
	load_once()
	return best_wave
