class_name Waves
extends Node
## Runs a wave run (Game.mode == "waves"): sends skeletons at the mage in
## waves, each bigger than the last, and between waves offers three cards to
## choose one from: a scroll (a new word for seals) or a boon.
##
## In the sandbox this node does nothing.

const SKELETON := preload("res://creatures/skeleton.tscn")

const FIRST_BREAK := 4.0       ## seconds before the first wave
const BREAK := 5.0             ## seconds between choosing a card and the next wave
const SPAWN_NEAR := 17.0       ## skeletons climb out of the ground between these distances from the middle
const SPAWN_FAR := 21.0
const SPAWN_GAP := 1.5         ## metres kept between skeletons rising in the same wave, so none comes up inside another (run 166)
const BOSS_ROOM := 2.0         ## and this much more round a boss (the Colossus is nearly three times a skeleton)
const SPAWN_TRIES := 8         ## places tried before one too close is taken anyway
const SCENERY_ROOM := 0.6      ## metres kept from a trunk, rock or prop (BOSS_ROOM / 2 more for a boss), so none rises inside one
const HEAL_PER_WAVE := 1
const CLEARED_WORDS := "Wave %d cleared"   ## big words as the last skeleton of a wave falls
const CLEARED_COLOR := Color(1.0, 0.85, 0.45)
const CLEARED_PAUSE := 1.0     ## seconds those words have before the cards come up
const BOSS_EVERY := 5          ## a boss comes on every wave that divides by this: the Bone King
const COLOSSUS_EVERY := 10     ## ...and on the waves that divide by this, the Bone Colossus instead
const SPLIT_SPREAD := 1.3     ## metres from a fallen splitter that its splitlings climb out
const AWKWARD_MOST := 0.85      ## at most this share of a wave is awkward kinds (brutes, embers...); the rest are plain
## The very first wave run shows these three lines before wave 1, with a longer pause; never again.
const INTRO := [
	"Skeletons climb out of the ground in waves. Keep them off you.",
	"Left click casts the seal in your hand. 1 to 5 choose another, Q changes it.",
	"Clear a wave to pick a scroll (a new word for your seals) or a boon.",
]
const INTRO_BREAK := 11.0      ## seconds before wave 1 when the intro shows
const MOST_AT_ONCE := 28       ## callers stop raising skeletons when this many stand

## Boons: things a card can give that are not words.
const BOONS := {
	"vigour": {"title": "Vigour", "text": "+3 to your health, and fully healed."},
	"well": {"title": "Deep Well", "text": "+25 to the mana you can hold."},
	"hands": {"title": "Quick Hands", "text": "Every cast is 15% faster."},
	"flow": {"title": "Flow", "text": "Mana comes back 30% faster."},
	"steady": {"title": "Steady", "text": "Beats are 30% easier to hit."},
	"mend": {"title": "Mend", "text": "Heal 5."},
	"feet": {"title": "Light Feet", "text": "Run while you cast, not only walk."},
}

var wave := 0
var state := "off"             ## "off" | "break" | "fighting" | "choosing" | "over"
var break_left := 0.0
var alive: Array = []          ## the skeletons of this wave still standing
var boss: Node                 ## the Bone King, while one stands (the HUD draws its health across the top)
var _met: Array = []           ## the kinds the mage has been told about
## What this run came to, for the end-of-run screen: skeletons felled, seals cast, the
## blends cast at least once (in the order first cast), and its best moment: the biggest
## single hit and the seal that dealt it (the one last cast; the Knight's: "the sword").
var tally := {"felled": 0, "cast": 0, "blends": [], "best_hit": 0, "best_seal": ""}
var _last_seal := ""           ## the name of the seal last cast (count_cast), for the best hit
var intro_left := 0.0          ## seconds the intro still shows (0 = not showing)
var drop_chance := Fragment.DROP_CHANCE   ## the share of falls that leave a seal fragment (tests set 0)
var _rng := RandomNumberGenerator.new()

@onready var mage: Node3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	add_to_group("waves")
	if Game.mode != "waves":
		set_physics_process(false)
		return
	_rng.randomize()
	# The training skeletons have no place in a run.
	for creature in get_tree().get_nodes_in_group("creature"):
		if creature != mage and creature.get("kind") == "training":
			creature.queue_free()
	mage.died.connect(_on_mage_died)
	state = "break"
	break_left = FIRST_BREAK
	if Settings.first_time("waves_intro"):
		break_left = INTRO_BREAK
		intro_left = INTRO_BREAK
	else:
		mage.say("Skeletons are coming. Left click casts. Q changes a seal.", 5.0)


func _physics_process(delta: float) -> void:
	intro_left = maxf(intro_left - delta, 0.0)
	if state != "break":
		return
	break_left -= delta
	if break_left <= 0.0:
		start_wave()


## What the HUD shows at the top of the screen.
func banner() -> String:
	match state:
		"break": return "Wave %d in %d" % [wave + 1, ceili(break_left)]
		"fighting": return "Wave %d     %d left" % [wave, alive.size()]   # (a caller can make this go up)
		"choosing": return "Wave %d cleared" % wave
	return ""


func start_wave() -> void:
	wave += 1
	Game.best_wave = maxi(Game.best_wave, wave)
	Records.reached(wave)   # kept between visits (world/records.gd)
	state = "fighting"
	alive = []
	Sound.ui(self, "chime_lesson", -6.0, 0.7)
	var kinds := lineup(wave, _rng, mage.spellbook.known)
	if wave % BOSS_EVERY == 0:   # a boss, with half the usual crowd
		kinds = kinds.slice(0, kinds.size() / 2)
		boss = _spawn(boss_kind(wave))
		KingEvents.rise(get_parent(), boss.global_position, mage)   # an event, not just one more skeleton (creatures/king_events.gd)
	for kind in kinds:
		_spawn(kind)


## Which boss comes on boss wave `wave`: the Colossus on every COLOSSUS_EVERY-th, else the King.
static func boss_kind(wave: int) -> String:
	return "colossus" if wave % COLOSSUS_EVERY == 0 else "king"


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


## Whether a caller may raise more skeletons.
func has_room() -> bool:
	return state == "fighting" and alive.size() < MOST_AT_ONCE


## Raises one more skeleton in the middle of a wave. Called by callers and the Bone King.
func summon(kind: String, at: Vector3) -> void:
	if has_room():
		_spawn(kind, Vector2(at.x, at.z))


## Brings one skeleton out of the ground: at `where` (x, z) if given, otherwise somewhere around the clearing.
func _spawn(kind: String, where := Vector2.INF) -> Node:
	var skeleton := SKELETON.instantiate()
	skeleton.kind = kind
	skeleton.hostile = true
	# Later waves are tougher as well as bigger. Each Bone King is tougher than the last.
	skeleton.bonus_health = (wave / BOSS_EVERY - 1) * 12 if kind == "king" else (wave / COLOSSUS_EVERY - 1) * 15 if kind == "colossus" else (wave - 1) / 4
	var land := get_node_or_null("../Land")
	var at := _free_spot(kind)
	if where != Vector2.INF:
		at = Vector3(where.x, 0.0, where.y)
	at.y = (land.height(at.x, at.z) if land != null else 0.0) + 0.1
	Elements.place(get_parent(), skeleton, at)
	skeleton.walk_speed *= 1.0 + 0.03 * (wave - 1)   # a little faster every wave
	skeleton.fell.connect(_on_skeleton_fell)
	alive.append(skeleton)
	var word: String = Skeleton_KINDS()[kind].get("word", "")
	if word != "" and not kind in _met:
		_met.append(kind)
		mage.say(word, 6.0)
	return skeleton


## A random place on the ring round the clearing, clear of the skeletons already up (SPAWN_GAP
## from each, and BOSS_ROOM more from a boss, or for one) and of the scenery (SCENERY_ROOM);
## after SPAWN_TRIES, the last tried.
func _free_spot(kind: String) -> Vector3:
	var at := Vector3.ZERO
	for i in SPAWN_TRIES:
		var angle := _rng.randf() * TAU
		var distance := _rng.randf_range(SPAWN_NEAR, SPAWN_FAR)
		at = Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		if spot_clear(at, kind == boss_kind(wave) and wave % BOSS_EVERY == 0):
			break
	return at


## Whether a skeleton coming up at `at` (on the ground plan) has room among those already up,
## and is not inside a trunk, rock or prop.
func spot_clear(at: Vector3, is_boss := false) -> bool:
	var land := get_node_or_null("../Land")
	var ground: float = land.height(at.x, at.z) if land != null else 0.0
	var ball := SphereShape3D.new()
	ball.radius = SCENERY_ROOM + (BOSS_ROOM * 0.5 if is_boss else 0.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = 16   # the scenery the camera stops at: trunks, rocks, props (and the ground, left out below)
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, ground + ball.radius + 0.4, at.z))
	for hit in get_viewport().find_world_3d().direct_space_state.intersect_shape(query, 8):
		if hit["collider"] != null and hit["collider"].name != "Ground":
			return false
	for other in alive:
		if not is_instance_valid(other):
			continue
		var room := SPAWN_GAP + (BOSS_ROOM if is_boss or other == boss else 0.0)
		if Vector2(at.x - other.global_position.x, at.z - other.global_position.z).length() < room:
			return false
	return true


## (The kinds table lives on the skeleton's script.)
static func Skeleton_KINDS() -> Dictionary:
	return preload("res://creatures/skeleton.gd").KINDS


func _on_skeleton_fell(skeleton: Node) -> void:
	alive.erase(skeleton)
	tally["felled"] += 1
	if skeleton == boss:
		KingEvents.fall(get_parent(), skeleton.global_position, mage)
	if _rng.randf() < drop_chance:
		drop_fragment(skeleton.global_position)
	var splits: int = skeleton.get("_traits").get("splits", 0) if skeleton.get("_traits") is Dictionary else 0
	if splits > 0 and state == "fighting":   # run 229: a splitter's splitlings climb out of its bones
		for i in splits:
			var off := Vector2.from_angle(TAU * i / splits + _rng.randf() * 0.6) * SPLIT_SPREAD
			_spawn("splitling", Vector2(skeleton.global_position.x, skeleton.global_position.z) + off)
	if state != "fighting" or not alive.is_empty():
		return
	mage.heal(HEAL_PER_WAVE)
	state = "choosing"
	# A moment to take it in: big gold words and a chime, then the cards.
	mage.beat_pop = {"text": CLEARED_WORDS % wave, "color": CLEARED_COLOR, "time": 1.0}
	Sound.ui(self, "chime_lesson", -3.0, 1.2)
	get_tree().call_group("hud", "wave_cleared")   # a gold sweep behind the words (ui/hud_cleared.gd)
	await get_tree().create_timer(CLEARED_PAUSE, false).timeout
	if state != "choosing" or not is_inside_tree():
		return
	var overlay := get_tree().get_first_node_in_group("overlay")
	if overlay == null:   # nothing to choose with: carry straight on
		chose("")
		return
	overlay.offer_cards(cards())


## Three cards: up to two scrolls for words the mage does not have, and boons to make up the three.
func cards() -> Array:
	var book: Spellbook = mage.spellbook
	var scrolls: Array = Spellbook.WORDS.keys().filter(func(word): return not word in book.known)
	var boons: Array = BOONS.keys().filter(func(boon): return not (boon == "feet" and book.run_while_casting))
	var offer: Array = []
	for i in mini(2, scrolls.size()):
		var word: String = scrolls.pop_at(_rng.randi() % scrolls.size())
		offer.append({"id": word, "title": Spellbook.WORDS[word]["title"], "text": Spellbook.WORDS[word]["text"], "scroll": true})
	while offer.size() < 3:
		var boon: String = boons.pop_at(_rng.randi() % boons.size())
		offer.append({"id": boon, "title": BOONS[boon]["title"], "text": BOONS[boon]["text"], "scroll": false})
	return offer


## Called when the mage has picked a card ("" = none). Applies it and starts the break before the next wave.
func chose(id: String) -> void:
	var book: Spellbook = mage.spellbook
	if Spellbook.WORDS.has(id):
		book.known.append(id)
		mage.say("%s. Press Q to use it in a seal." % Spellbook.WORDS[id]["title"], 6.0)
	match id:
		"vigour":
			mage.max_health += 3
			mage.health = mage.max_health
		"well":
			book.mana_max += 25.0
			book.mana = book.mana_max
		"hands":
			book.cast_haste *= 0.85
		"flow":
			book.regen_fraction *= 1.3
		"steady":
			book.beat_ease *= 1.3
		"mend":
			mage.heal(5)
		"feet":
			book.run_while_casting = true
	state = "break"
	break_left = BREAK


## Leaves a seal fragment at `where`, of an essence the mage has a word for.
func drop_fragment(where: Vector3) -> Fragment:
	var known: Array = Elements.ESSENCES.filter(func(e): return mage.spellbook.knows(e))
	if known.is_empty():
		return null
	var piece := Fragment.new()
	piece.essence = known[_rng.randi() % known.size()]
	var ground = Elements.ground_below(mage, where + Vector3.UP * 2.0)
	Elements.place(get_parent(), piece, ground if ground != null else where)
	return piece


## The mage cast a seal called `seal_name` (player/mage_cast.gd says so as it goes).
func count_cast(tree, seal_name := "") -> void:
	tally["cast"] += 1
	_last_seal = seal_name
	for element in Runes.elements_in(tree):
		if not Elements.parts_of(element).is_empty() and not element in tally["blends"]:
			tally["blends"].append(element)


## A creature took `amount` in one hit (creatures/skeleton.gd): keeps the run's biggest.
func note_hit(amount: int) -> void:
	if amount > tally["best_hit"]:
		tally["best_hit"] = amount
		tally["best_seal"] = "the sword" if Settings.hero == "knight" else _last_seal


## The end-of-run screen's lines about the run (the best hit's only once one landed).
func tally_lines() -> Array:
	var blends: Array = tally["blends"].map(func(b): return Elements.INFO[b]["name"].to_lower())
	var lines := ["Skeletons felled: %d     Seals cast: %d" % [tally["felled"], tally["cast"]],
		("Blends cast: " + ", ".join(blends)) if not blends.is_empty() else "No blends cast this run. Two essences in one seal make one."]
	if tally.get("best_hit", 0) > 0:
		lines.append("Biggest hit: %d%s" % [tally["best_hit"], (", from " + tally["best_seal"]) if tally["best_seal"] != "" else ""])
	return lines


func _on_mage_died() -> void:
	state = "over"
	var overlay := get_tree().get_first_node_in_group("overlay")
	if overlay != null:
		overlay.show_fallen(wave, Game.best_wave, tally_lines())
