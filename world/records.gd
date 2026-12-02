class_name Records
extends RefCounted
## What the game keeps between visits that is not a seal or a setting: the furthest wave
## ever reached in a wave run (shown on the title's Waves card and on the end-of-run
## screen), the blends ever cast in a wave run (the count is on the Waves card), and the
## reactions seen in a wave run that turned one patch into another ("puddle>steam").
## Run 208: the furthest wave is kept for each hero as well (mage, Knight), for the title's
## Waves card; a file from before then has only the overall one, and the card shows that.
## It lives in its own small file, so no older save has to change.
## Tests turn saves off (Spellbook.use_saves), and then nothing is read or written.

static var path := "user://records.cfg"   ## a variable only so tests can point it elsewhere
static var best_wave := 0   ## the furthest wave ever reached, by any hero
static var best_by_hero := {}   ## hero ("mage", "knight") -> the furthest wave they reached (run 208)
const HEROES := ["mage", "knight"]   ## the heroes a record is kept for
static var blends: Array = []   ## the blends ever cast in a wave run (element names)
static var blend_casts := {}   ## blend -> how many wave-run casts have held it (run 259; the grimoire shows it)
static var reaction_counts := {}   ## "from>to" -> how many times it happened in wave runs (run 281; the grimoire shows it)
static var reactions: Array = []   ## the reactions seen in a wave run, as "from>to" (Patches.reactions())
static var fresh_best := ""   ## run 208/221: the hero who reached a new best of their own this visit, until the title has shown it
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
		var per = cfg.get_value("records", "best_by_hero", {})
		if per is Dictionary:
			for hero in HEROES:
				if per.has(hero):
					best_by_hero[hero] = maxi(int(best_by_hero.get(hero, 0)), int(per[hero]))
		var kept = cfg.get_value("records", "blends", [])
		if kept is Array:
			for blend in kept:
				if blend is String and Elements.BLENDS.values().has(blend) and not blend in blends:
					blends.append(blend)
		var counts = cfg.get_value("records", "blend_casts", {})
		if counts is Dictionary:
			for blend in counts:
				if blend in blends:
					blend_casts[blend] = maxi(int(blend_casts.get(blend, 0)), int(counts[blend]))
		var rcounts = cfg.get_value("records", "reaction_counts", {})
		if rcounts is Dictionary:
			for r in rcounts:
				if r is String:
					reaction_counts[r] = maxi(int(reaction_counts.get(r, 0)), int(rcounts[r]))
		var seen = cfg.get_value("records", "reactions", [])
		var known: Array = Patches.reactions().map(func(r): return key(r["from"], r["to"]))
		if seen is Array:
			for reaction in seen:
				if reaction is String and reaction in known and not reaction in reactions:
					reactions.append(reaction)


## A wave run has reached `wave` (played as `hero`, by default the one picked now): keep it if it is the furthest yet,
## overall or for that hero.
static func reached(wave: int, hero := "") -> void:
	load_once()
	if hero == "":
		hero = Settings.hero
	var changed := false
	if wave > best_wave:
		best_wave = wave
		changed = true
	if hero in HEROES and wave > int(best_by_hero.get(hero, 0)):
		best_by_hero[hero] = wave
		fresh_best = hero   # the title's Waves card flares for it (ui/title.gd, run 221)
		changed = true
	if changed:
		_save()


## Blends in a spell cast in a wave run: keep any not seen before, and count one more cast
## for each (once per spell, however often it holds the blend). Returns how many were new.
static func cast_blends(found: Array) -> int:
	load_once()
	var held: Array = []
	for blend in found:
		if Elements.BLENDS.values().has(blend) and not blend in held:
			held.append(blend)
	if held.is_empty():
		return 0
	for blend in held:   # counted before the new ones join `blends` (casts_of reads at least 1 for a found one)
		blend_casts[blend] = casts_of(blend) + 1
	var fresh := held.filter(func(b): return not b in blends)
	blends.append_array(fresh)
	_save()
	return fresh.size()


## How many wave-run casts have held `blend` (a blend found before counts were kept: at least 1).
static func casts_of(blend: String) -> int:
	load_once()
	return maxi(int(blend_casts.get(blend, 0)), 1 if blend in blends else 0)


## How a reaction is kept: "from>to".
static func key(from: String, to: String) -> String:
	return from + ">" + to


## A patch turned into another in a wave run: keep it if it is new. Returns whether it was.
static func found_reaction(from: String, to: String) -> bool:
	load_once()
	var reaction := key(from, to)
	reaction_counts[reaction] = times_seen(reaction) + 1   # counted each time (run 281)
	var fresh := not reaction in reactions
	if fresh:
		reactions.append(reaction)
	_save()
	return fresh


## How many times a reaction ("from>to") has happened in wave runs (one seen before counts were kept: at least 1).
static func times_seen(reaction: String) -> int:
	load_once()
	return maxi(int(reaction_counts.get(reaction, 0)), 1 if reaction in reactions else 0)


static func _save() -> void:
	if not Spellbook.use_saves:
		return
	var cfg := ConfigFile.new()
	cfg.load(path)   # keep anything else the file holds
	cfg.set_value("records", "best_wave", best_wave)
	cfg.set_value("records", "blends", blends)
	cfg.set_value("records", "blend_casts", blend_casts)
	cfg.set_value("records", "reactions", reactions)
	cfg.set_value("records", "reaction_counts", reaction_counts)
	cfg.set_value("records", "best_by_hero", best_by_hero)
	cfg.save(path)


## The furthest wave ever reached (0 if no wave run yet).
static func best() -> int:
	load_once()
	return best_wave


## The furthest wave `hero` ever reached (0 if they have not played a wave run since run 208).
static func best_for(hero: String) -> int:
	load_once()
	return int(best_by_hero.get(hero, 0))
