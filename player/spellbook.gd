class_name Spellbook
extends Node
## The mage's spell slots and mana.
##
## Each slot holds a drawn seal. The spellbook reads the ink, works out each
## slot's spell and cost (a seal can chain to other slots, so one slot's cost
## depends on the others), keeps mana, and saves everything between sessions.

## Sent whenever a slot or the mana limit changes.
signal changed

const SLOT_COUNT := 5
const SAVE_PATH := "user://spellbook.save"
const SAVE_VERSION := 1
const MANA_LIMITS := [20.0, 5000.0]

## Tests turn this off so they always start from the same spellbook and leave no file behind.
static var use_saves := true

## The seals a new mage starts with: one example of each basic idea.
const STARTING_SEALS := [
	{"fire": 1, "arrows": [0.0]},                    # a line out: a bolt
	{"water": 1, "lightning": 1, "arrows": [0.0]},   # two essences blend: a storm pool
	{"wind": 1},                                     # nothing else: a burst around you
	{"earth": 1},                                    # earth under your own feet
	{"frost": 1, "ward": true, "arrows": [0.0]},     # a ring inside: a ward
]

@export var mana_max := 60.0              ## the most mana the mage can hold
@export var regen_fraction := 0.1         ## share of the maximum regained each second

var mana := 0.0
var unlimited := false   ## when true, spells cost nothing (for experimenting)
var active := 0          ## the chosen slot, counting from 0
## Each slot: {"marks": the ink, "reading": what InkReader made of it,
##             "name": a short name, "tree": the spell or null, "cost": mana}.
var slots: Array = []

# --- A wave run (Game.mode == "waves") ---
## In a run the mage starts with two seals and a few words, and nothing is saved.
const RUN_SEALS := [{"fire": 1, "arrows": [0.0]}, {"wind": 1}, {}, {}, {}]
const RUN_WORDS := ["fire", "wind", "arrow"]
## The words a scroll can teach: what the scroll is called and what it lets the mage do.
const WORDS := {
	"frost": {"title": "Scroll of Frost", "text": "Frost in your seals and on beats. It chills, then freezes."},
	"water": {"title": "Scroll of Water", "text": "Water in your seals and on beats. It soaks and leaves puddles."},
	"lightning": {"title": "Scroll of Lightning", "text": "Lightning in your seals and on beats. It stuns."},
	"earth": {"title": "Scroll of Earth", "text": "Earth in your seals and on beats. Pillars rise."},
	"row": {"title": "Scroll of the Line", "text": "A line through a seal: five bursts in a row."},
	"ward": {"title": "Scroll of the Ring", "text": "A ring inside a seal: a ward that waits for whoever steps in."},
	"dot": {"title": "Scroll of the Dot", "text": "Dots in a seal: the burst repeats."},
	"eye": {"title": "Scroll of the Eye", "text": "An eye in a seal: it seeks the nearest creature."},
	"token": {"title": "Scroll of Binding", "text": "Chain one seal into another."},
	"fork": {"title": "Scroll of the Fork", "text": "A bolt splits into three where it lands."},
	"bounce": {"title": "Scroll of the Bounce", "text": "A bolt jumps on to the next creature, three times."},
	"trail": {"title": "Scroll of the Trail", "text": "A bolt leaves its burst all along its path."},
	"orbit": {"title": "Scroll of the Orbit", "text": "A spell goes off eight times, all the way round you."},
	"curse": {"title": "Scroll of the Curse", "text": "A spell sticks to a creature and goes off when it falls."},
	"aura": {"title": "Scroll of the Aura", "text": "A seal with no line out wraps you in its essence for a while."},
	"return": {"title": "Scroll of the Return", "text": "A bolt comes back toward you and bursts again on the way."},
	"pull": {"title": "Scroll of the Pull", "text": "A spell drags the creatures around it in before it goes off."},
	"shatter": {"title": "Scroll of the Shatter", "text": "Whatever a spell kills bursts again, smaller, where it fell."},
	"delay": {"title": "Scroll of the Delay", "text": "A spell waits a beat where it would go off, then goes."},
	"scatter": {"title": "Scroll of the Scatter", "text": "Where a bolt lands, five smaller bursts pop up in a ring around it."},
	"grow": {"title": "Scroll of the Grow", "text": "The further a bolt flies, the bigger it bursts where it lands."},
	"siphon": {"title": "Scroll of the Siphon", "text": "Every creature a spell kills gives back a little mana."},
	"comet": {"title": "Scroll of the Comet", "text": "A bolt arcs high and drops from above: over cover, and past shields."},
	"sentry": {"title": "Scroll of the Sentry", "text": "Where a bolt lands it stays and fires three smaller bolts at the nearest creature."},
	"mirror": {"title": "Scroll of the Mirror", "text": "A whole seal is cast twice at once: ahead of you and straight behind."},
}
var known: Array = []      ## the words the mage has in this run (not used outside a run)
var fresh: Array = []      ## words learned from a scroll this run that no seal has used yet (run 231)
var cast_haste := 1.0      ## casts take this share of their usual time (boons lower it)
var beat_ease := 1.0
var run_while_casting := false   ## a boon: otherwise the mage can only walk while casting
## Surge: fills as the mage hurts things and hits beats. When it is full (1.0),
## one seal can be cast for nothing, however much it costs.
var surge := 0.0       ## beats are this many times easier to hit (boons raise it)
## Things worth remembering between sessions that are not seals:
##   "found"   the blends the mage has cast at least once
##   "lesson"  how far through the lessons they are      "lessons_hidden"  true if they put them away
##   "board"   how the mage makes seals: "pieces" (click and drag) or "ink" (drawn by hand)
##   "knight_lesson"  how far through the Knight's own lessons (ui/tutorial.gd, run 167)
## (Sound off was a note here, "muted"; it is a setting now, ui/settings.gd, which reads
## an old save's note once.)
var notes := {"found": [], "lesson": 0, "lessons_hidden": false, "board": "pieces", "knight_lesson": 0}


func _ready() -> void:
	if in_run():
		known = RUN_WORDS.duplicate()
		notes = notes.duplicate(true)
		notes["lessons_hidden"] = true
		for parts in RUN_SEALS:
			slots.append({"marks": InkWriter.ink_for(Seal.recipe(parts)) if not parts.is_empty() else []})
	elif not _load():
		for parts in STARTING_SEALS:
			slots.append({"marks": InkWriter.ink_for(Seal.recipe(parts))})
	_refresh()
	mana = mana_max


func _physics_process(delta: float) -> void:
	mana = minf(mana + mana_max * regen_fraction * delta, mana_max)


func in_run() -> bool:
	return Game.mode == "waves"


## Does the mage have this word? (Outside a run, every word.)
func knows(word: String) -> bool:
	return not in_run() or word in known


## The words a seal uses that the mage does not have yet.
func unknown_in(recipe) -> Array:
	if recipe == null or not in_run():
		return []
	return words_in(recipe).filter(func(word): return not word in known)


## Run 231: a word learned from a scroll this run is "new" on the board until a seal uses it.
func learn(word: String) -> void:
	if not word in known:
		known.append(word)
	if not word in fresh:
		fresh.append(word)


## Whether `word` was learned this run and no seal has used it yet (a "new" tag on the board).
func is_fresh(word: String) -> bool:
	return in_run() and word in fresh


## A seal was made: the words it uses are no longer new.
func used(recipe) -> void:
	if recipe == null:
		return
	var in_it := words_in(recipe)
	fresh = fresh.filter(func(word): return not word in in_it)


## Every word a seal uses: its essences, its pieces, its stamps.
static func words_in(recipe) -> Array:
	var used: Array = Seal.essences_of(recipe)
	var pairs: Array = [["row", not recipe["rows"].is_empty()], ["ward", recipe["ward"]], ["dot", recipe["dots"] > 0], ["eye", recipe["eye"]], ["token", not recipe["tokens"].is_empty()]]
	for stamp in Seal.TRAITS:
		pairs.append([stamp, recipe[stamp]])
	for pair in pairs:
		if pair[1]:
			used.append(pair[0])
	return used


## The chosen slot.
func chosen() -> Dictionary:
	return slots[active]


## Replaces a slot's drawing.
func set_marks(index: int, marks: Array) -> void:
	slots[index] = {"marks": marks}
	_refresh()
	_save()


## Tries to pay for the chosen slot's spell.
## Returns "" if it is paid for and ready to cast, or a sentence saying why not.
## `with_surge`: spend a full surge instead of mana.
func pay_for_chosen(with_surge := false) -> String:
	var slot := chosen()
	if slot["tree"] == null:
		return "Nothing is inscribed in slot %d. Press Q to draw a seal." % (active + 1)
	if with_surge:
		if surge < 1.0:
			return "Surge is %d%% full. It fills as you hurt things and hit beats." % int(surge * 100.0)
		surge = 0.0
		return ""
	if unlimited:
		return ""
	var or_surge := " Surge is full: right click casts it for nothing." if surge >= 1.0 else " A full surge would cast it for nothing."
	if slot["cost"] > mana_max:
		return "This seal costs %d mana and you can only hold %d.%s%s" % [slot["cost"], int(mana_max), "" if in_run() else " Press = for more.", or_surge]
	if slot["cost"] > mana:
		return "Not enough mana: this seal costs %d and you hold %d.%s" % [slot["cost"], int(mana), or_surge if surge >= 1.0 else ""]
	mana -= slot["cost"]
	return ""


## Records the blends used in a spell that has just been cast. Returns the ones that are new.
func discover(tree) -> Array:
	var fresh: Array = []
	for element in Runes.elements_in(tree):
		if not Elements.parts_of(element).is_empty() and not element in notes["found"]:
			notes["found"].append(element)
			fresh.append(element)
	if in_run():
		Records.cast_blends(Runes.elements_in(tree))   # blends cast in wave runs are kept between visits
	if not fresh.is_empty():
		changed.emit()
		_save()
	return fresh


## Changes one of the notes and saves.
func set_note(key: String, value) -> void:
	notes[key] = value
	changed.emit()
	_save()


## Raises (+1) or lowers (-1) the most mana the mage can hold, by one step.
## Steps are 20 up to 200, then 100 up to 1000, then 500.
func step_mana_max(direction: int) -> void:
	var basis := mana_max - (0.5 if direction < 0 else 0.0)  # going down from 200 is a small step
	var step := 20.0 if basis < 200.0 else (100.0 if basis < 1000.0 else 500.0)
	mana_max = clampf(mana_max + direction * step, MANA_LIMITS[0], MANA_LIMITS[1])
	mana = mana_max
	changed.emit()
	_save()


func toggle_unlimited() -> void:
	unlimited = not unlimited
	mana = mana_max
	changed.emit()
	_save()


## Every slot's recipe, in order (null for an unreadable one). Chained seals look each other up in this.
func recipes() -> Array:
	return slots.map(func(slot): return slot["reading"]["recipe"])


## Re-reads every slot. All of them, because chains make slots depend on each other.
func _refresh() -> void:
	for slot in slots:
		slot["reading"] = InkReader.read(slot["marks"])
	var all := recipes()
	for i in slots.size():
		var slot: Dictionary = slots[i]
		slot["tree"] = Seal.to_tree(all[i], all, null, [i])
		slot["cost"] = Runes.cost(slot["tree"])
		slot["name"] = SealWords.short_name(all[i])
	changed.emit()


# --- Saving ------------------------------------------------------------------------

func _save() -> void:
	if not use_saves or in_run():
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_var({"version": SAVE_VERSION, "mana_max": mana_max, "unlimited": unlimited,
		"notes": notes, "marks": slots.map(func(slot): return slot["marks"])})


## Loads the saved spellbook. Returns false if there is none (or it is from another version).
func _load() -> bool:
	if not use_saves or not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var saved = file.get_var() if file != null else null
	# Anything missing or of the wrong shape means the file is not usable: start afresh rather than crash.
	if not saved is Dictionary or saved.get("version") != SAVE_VERSION:
		return false
	var saved_marks = saved.get("marks")
	if not saved_marks is Array or saved_marks.size() != SLOT_COUNT or saved_marks.any(func(marks): return not marks is Array):
		return false
	mana_max = clampf(float(saved.get("mana_max", mana_max)), MANA_LIMITS[0], MANA_LIMITS[1])
	unlimited = bool(saved.get("unlimited", false))
	var saved_notes = saved.get("notes")
	if saved_notes is Dictionary:
		for key in notes:
			if typeof(saved_notes.get(key)) == typeof(notes[key]):
				notes[key] = saved_notes[key]
	for marks in saved_marks:
		# Saved marks keep their old ids; give each a fresh one so ids never clash.
		slots.append({"marks": marks.map(func(mark): return InkReader.with_id(mark))})
	return true
