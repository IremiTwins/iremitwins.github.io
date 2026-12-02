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
	"leaves": true,   ## run 283: a wind burst brings a few leaves swirling down (spells/explosion.gd _leaves)
	"rocks": ["Rock_3_G", "Rock_3_J", "Rock_3_K", "Rock_3_L", "Rock_3_N", "Rock_3_P", "Rock_3_R", "Rock_1_J", "Rock_1_N"],
	"rock_count": 45,
	"bushes": ["Bush_1_D", "Bush_1_F", "Bush_1_G", "Bush_2_E", "Bush_4_C", "Bush_4_E", "Bush_4_F", "Bush_3_B"],
	"bush_count": 110,
	"grass": ["Grass_1_B", "Grass_1_B", "Grass_2_B", "Grass_2_B", "Grass_1_A", "Grass_2_A", "Grass_1_C"],   ## mostly the simple tufts: there are thousands
	"grass_count": 2200,
	"grass_tint": Color(1, 1, 1),   ## times the grass's own colours
	"mushroom_count": 50,
	"petals": [Color(0.95, 0.9, 0.4), Color(0.9, 0.5, 0.75), Color(0.95, 0.95, 1.0)],
	"flower_count": 260,
	"ambient": "ambient_forest",   ## the loop of sound behind it all
	"air": {},                     ## world/atmosphere.gd's sky, fog and light, where they differ (none: the forest is its default)
	"motes": "pollen",             ## what drifts round the hero (world/ambience.gd): "pollen" or "snow"
	"breath": false,               ## the hero's breath shows in the cold (world/ambience.gd)
	"edge_ruins": 0,               ## broken columns and stone rings round the clearing's edge (world/forest.gd)
	"prints": {},                  ## footprints' colour, darkness and life where they differ from player/footprints.gd's (none: the forest is its default)
	"rise": {   ## what a skeleton climbing out of the ground throws up (creatures/spawn_dirt.gd): clods, dust, the churned patch's colour and its cracks
		"clod": Color(0.36, 0.27, 0.19), "dust": Color(0.62, 0.53, 0.42, 0.75),
		"patch": Color(0.18, 0.12, 0.08, 0.9), "cracks": Color(0.5, 0.4, 0.3),
	},
}

## Run 178 (loop/ARENA_PLAN.md slice 2): the same ground in deep winter. Snow, bare trees, more
## rocks, a little pale frozen grass, no flowers or mushrooms.
const FROZEN_RUINS := {
	"name": "Frozen ruins",
	"ground": [Color(0.86, 0.89, 0.94), Color(0.7, 0.76, 0.85), Color(0.36, 0.33, 0.31)],   ## snow, blue-grey snow, trodden earth
	"trees": ["Tree_Bare_1_A", "Tree_Bare_1_B", "Tree_Bare_1_C", "Tree_Bare_2_A", "Tree_Bare_2_B", "Tree_Bare_2_C",
		"Tree_Bare_1_C", "Tree_Bare_2_B", "Tree_4_B", "Tree_4_C"],   ## mostly bare; a few dark evergreens
	"tree_count": 230,
	"leaf_shades": [Color(0.78, 0.8, 0.9), Color(0.68, 0.7, 0.8), Color(0.88, 0.9, 1.0)],   ## cold: darker, bluer bark and needles
	"rocks": ["Rock_3_G", "Rock_3_J", "Rock_3_K", "Rock_3_N", "Rock_3_P", "Rock_1_J", "Rock_1_N", "Rock_1_A", "Rock_2_A", "Rock_2_C"],
	"rock_count": 90,
	"bushes": ["Bush_1_D", "Bush_3_B"],
	"bush_count": 30,
	"grass": ["Grass_1_B", "Grass_2_B"],
	"grass_count": 700,
	"grass_tint": Color(2.0, 1.25, 1.15),   ## dead straw poking through the snow
	"mushroom_count": 0,
	"petals": [Color(0.9, 0.95, 1.0)],
	"flower_count": 0,
	"ambient": "ambient_ruins",   ## run 186: a cold wind with hollow gusts, no birds (audio/make_sounds.py)
	"air": {   ## run 179 (slice 3): a pale winter sky, thicker cold fog, a white low sun
		"sky_top": Color(0.42, 0.53, 0.7), "sky_horizon": Color(0.84, 0.87, 0.92), "sky_ground": Color(0.6, 0.62, 0.66),
		"cloud_cover": 0.68, "fog_density": 0.016, "ambient": Color(0.7, 0.76, 0.88),
		"sun_color": Color(0.92, 0.94, 1.0), "sun_energy": 1.15, "saturation": 0.92,
	},
	"motes": "snow",
	"breath": true,   ## run 198
	"edge_ruins": 16,   ## run 202: so the place reads as ruins, not only a snowy wood
	"prints": {"color": Color(0.24, 0.3, 0.45), "strength": 0.72, "life": 9.0},   ## run 203: deeper, bluer prints in snow, lasting longer
	"step_puff": true,   ## run 258: running steps kick up a puff of snow (player/step_puff.gd)
	"creature_prints": true,   ## run 262: skeletons leave fainter prints in the snow (creatures/creature_prints.gd)
	"rise": {   ## run 194: snow thrown up, a soft white puff, churned snow with a little dark earth in its cracks
		"clod": Color(0.9, 0.92, 0.97), "dust": Color(0.93, 0.95, 1.0, 0.8),
		"patch": Color(0.55, 0.58, 0.66, 0.7), "cracks": Color(0.3, 0.27, 0.25),
	},
}

const ALL := {"forest": FOREST, "frozen_ruins": FROZEN_RUINS}

static var current := "forest"   ## which place the level builds


## The place the level builds now.
static func now() -> Dictionary:
	return ALL.get(current, FOREST)
