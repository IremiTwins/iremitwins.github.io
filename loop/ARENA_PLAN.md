# A second arena (plan, run 174)

The backlog has long asked for a second place to fight in, "frozen ruins or a cavern, chosen
from the menu, built in code like the forest". This page picks one, says what it is built from,
how it is chosen, and the slices. Choices for Nika are at the bottom.

## Which place

| | Frozen ruins | Cavern |
|---|---|---|
| What it is | The same open ground, in deep winter: snow, bare trees, broken columns, ice | A dark cave: rock walls and a roof, lit by glowing crystals and torches |
| Built from | What the game already has: `world/forest.gd`'s ground and scatter code, KayKit Forest Nature's bare trees (`Tree_Bare_*`) and rocks, Kenney's columns, obelisk and statue head (in `nature/kenney/`) | New wall and roof meshes made in code; the camera needs a roof above it; several lights |
| Cost in the browser | The same as the forest (draw calls about 833): fewer kinds of models, no flowers | More lights (each costs a pass in the compatibility renderer), a closed space the camera must not clip |
| Risk | Low: a second table of numbers for the same builder | Medium to high: the camera, the lighting and the spawn ring all change |
| Fits the game | Frost and ice are already strong looks (runs 141, 144); patches of ice already exist | Spells' light would show off well in the dark |

**Recommended: the frozen ruins first.** It reuses the forest builder, keeps the browser fast,
and can be done in small slices. A cavern can follow later as its own plan.

## How it is chosen

Like the hero (C on the title, run 147): a key on the title screen, **A**, changes the arena
(`Settings.arena`, kept with the settings), the footer says what A changes to, and the level is
built again with it, so the title's own background shows the chosen place. The mode cards stay
as they are (Waves, Sandbox); both modes work in both arenas.

## Slices, one a run

| Slice | Change | The player sees |
|---|---|---|
| 1 | The forest's numbers (colours of the ground, which models, how many, the atmosphere) move into one table, a **biome** (`world/biomes.gd`), with the forest as its first row. Nothing changes on screen. | nothing (health) |
| 2 | The **frozen ruins** row: snowy ground (white to blue-grey, bare earth only where the clearing is trodden), bare trees, more rocks and columns, no flowers, pale frozen grass, the old ring of stones bigger. | a winter level (seen only through a test switch until slice 4) |
| 3 | The ruins' **air**: a colder sky and fog (`world/atmosphere.gd` takes the biome's tints), snow drifting instead of pollen (`world/ambience.gd`), the campfire kept as the one warm light. | snow falling, cold light |
| 4 | **Choosing it**: A on the title, the footer, `Settings.arena`, the title's background; the card pictures for the ruins. | the menu offers the ruins |
| 5 | (Nika's call) **The ruins change the fight**: for example more frost skeletons and fewer embers, patches of ice already on the ground, footprints in the snow deeper and longer. | a different fight, not only a different look |

Each slice keeps the forest exactly as it is (its pictures and draw calls are compared), and the
standard forest picture stays the baseline for the browser's speed.

## For Nika

1. Frozen ruins first (the cavern later), as recommended?
2. Chosen with a key on the title (A, like C for the hero), or would you rather a third card?
3. Should the ruins change the fight (slice 5), or only the look?
4. One best wave for both arenas, or a best wave for each?

The loop starts on slice 1 (no visible change) unless told otherwise; slices 2 to 4 follow.
