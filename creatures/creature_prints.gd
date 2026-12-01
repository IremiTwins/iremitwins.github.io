class_name CreaturePrints
extends RefCounted
## Where the place's row says so (the frozen ruins' snow: "creature_prints" in world/biomes.gd),
## skeletons leave footprints too (run 262): fainter than the hero's, all in one shared trail on
## the level (player/footprints.gd, one draw call for every skeleton's), a print every EVERY
## metres walked on the ground, left and right in turn.

const COUNT := 64            ## prints on the ground at once, for every skeleton together
const FAINT := 0.6           ## times the hero's darkness
const EVERY := 0.7           ## metres a skeleton walks between prints
const PACE := 0.4            ## metres a second: slower than this leaves none
const GONE := "prints_gone"  ## the meta on a skeleton: metres walked since its last print
const NAME := "CreaturePrints"


## True where skeletons leave prints.
static func here() -> bool:
	return Biomes.now().get("creature_prints", false)


## The level's shared trail (made the first time a skeleton needs it).
static func trail(world: Node) -> Footprints:
	var found := world.get_node_or_null(NAME) as Footprints
	if found == null:
		found = Footprints.new()
		found.name = NAME
		found.count = COUNT
		found.faint = FAINT
		world.add_child(found)
	return found


## One physics frame of `body` (a skeleton) walking: a print when it has gone far enough.
static func step(body: CharacterBody3D, delta: float) -> void:
	var pace := Vector2(body.velocity.x, body.velocity.z).length()
	if not body.is_on_floor() or pace < PACE:
		return
	var gone: float = body.get_meta(GONE, 0.0) + pace * delta
	if gone >= EVERY:
		gone = 0.0
		trail(body.get_parent()).stamp(body.global_position, body.velocity)
	body.set_meta(GONE, gone)
