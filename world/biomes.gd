class_name Biomes
extends RefCounted
## The places the level can be built as (loop/ARENA_PLAN.md, run 177): each is one row of
## numbers world/forest.gd builds from (the ground's colours, which models grow and how many,
## the flowers' petals, the sound of the place). The forest is the first; the frozen ruins come
## next. `current` says which one the level builds.

const FOREST := {
	"name": "Forest",
	"ground": [Color(0.33, 0.56, 0.22), Color(0.5, 0.58, 0.24), Color(0.42, 0.33, 0.22)],   ## grass, dry grass, worn earth (the clearing and steep slopes)
	"trees": ["Tree_1_B", "Tree_1_C", "Tree_2_C", "Tree_2_D", "Tree_2_E", "Tree_3_B", "Tree_3_C",
	"Tree_4_A", "Tree_4_B", "Tree_4_B", "Tree_4_C", "Tree_4_C", "Tree_Bare_1_C", "Tree_Bare_2_B"],   ## a name listed twice grows twice as often
	"tree_count": 300,
	"leaf_shades": [Color(1, 1, 1), Color(1, 1, 1), Color(0.9, 0.95, 0.85), Color(1.15, 1.05, 0.7), Color(0.85, 1.0, 1.05), Color(1.3, 0.8, 0.55)],   ## most plain green; a few yellow, a few blue-green, one in a while turning red
	"rocks": ["Rock_3_G", "Rock_3_J", "Rock_3_K", "Rock_3_L", "Rock_3_N", "Rock_3_P", "Rock_3_R", "Rock_1_J", "Rock_1_N"],
	"rock_count": 45,
	"bushes": ["Bush_1_D", "Bush_1_F", "Bush_1_G", "Bush_2_E", "Bush_4_C", "Bush_4_E", "Bush_4_F", "Bush_3_B"],
	"bush_count": 110,
	"grass": ["Grass_1_B", "Grass_1_B", "Grass_2_B", "Grass_2_B", "Grass_1_A", "Grass_2_A", "Grass_1_C"],   ## mostly the simple tufts: there are thousands
	"grass_count": 2200,
	"mushroom_count": 50,
	"petals": [Color(0.95, 0.9, 0.4), Color(0.9, 0.5, 0.75), Color(0.95, 0.95, 1.0)],
	"flower_count": 260,
	"ambient": "ambient_forest",   ## the loop of sound behind it all
}

const ALL := {"forest": FOREST}

static var current := "forest"   ## which place the level builds


## The place the level builds now.
static func now() -> Dictionary:
	return ALL.get(current, FOREST)
