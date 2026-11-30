# Asset library (not in the game)

Whole free asset packs kept here to build from. The `.gdignore` file makes Godot skip
this folder entirely, so nothing here is imported or goes into the web download.

To use something: copy only the files needed into the game's folders (e.g.
`characters/<name>/`), with `SOURCE.txt` and `LICENSE.txt` beside them, as for every asset.

| Pack | Folder | Characters | Props |
|---|---|---|---|
| KayKit Adventurers 1.0 (CC0) | `kaykit/adventurers/` | Barbarian, Knight, Mage, Rogue, Rogue_Hooded | swords, axes, crossbows, shields, staff, wand, spellbooks, quiver, mugs, smokebomb |
| KayKit Skeletons 1.0 (CC0) | `kaykit/skeletons/` | Skeleton_Mage, Skeleton_Minion, Skeleton_Rogue, Skeleton_Warrior | axe, blade, crossbow, staff, quiver, four shields, arrows |

All nine characters share one rig. Animations are inside each `.glb`: 76 in every
Adventurers model, 95 in every Skeletons model (the 76 plus Spawn_Ground, Spawn_Air,
Skeletons_Awaken_*, Death_C_Skeletons_Resurrect, Spellcast_Summon, Taunt, Idle_Combat,
Running_C, Walking_D_Skeletons and the like). Shared ones include 1H/2H/dual-wield melee
attacks, ranged aim/shoot/reload, Block, Dodge_*, Hit_A/B, Death_A/B, Jump_*, Cheer,
Spellcast_*, Throw, Sit_*, Lie_*, Walking_*, Running_*.
