# Asset library (not in the game)

Whole free asset packs to build from, added at Nika's request (2026-11-30). The `.gdignore`
file makes Godot skip this folder, so nothing here is imported or goes into the web download.

To use something: copy only the files needed into the game's folders (e.g.
`characters/<name>/`), with `SOURCE.txt` and `LICENSE.txt` beside them, as for every asset.
Each pack's `contents.png` shows everything in it.

| Pack (all CC0) | Folder | What is in it |
|---|---|---|
| Adventurers 2.0 | `kaykit/adventurers-2.0/` | Barbarian, Knight, Mage, Ranger (new), Rogue, Rogue_Hooded; swords, axes, bows, crossbows, shields, staff, wand, spellbooks, quiver |
| Skeletons 1.1 | `kaykit/skeletons-1.1/` | Skeleton_Mage, Minion, Rogue, Warrior; axe, blade, crossbow, staff, shields, arrows |
| Character Animations 1.1 | `kaykit/animations-1.1/` | `Rig_Medium/` (8 files, ~150 animations) and `Rig_Large/` (6 files); a plain mannequin for each rig |
| Forest Nature 1.0 | `kaykit/forest-nature-1.0/` | trees, bare trees, bushes, rocks, grass (the game already uses a few, in `nature/kaykit/`) |
| RPG Tools Bits 1.0 | `kaykit/rpg-tools-1.0/` | anvil, lantern, torch, maps, journals, tools |

## How the newer characters differ from the ones in the game

The game's mage and skeletons (`characters/`) are the older versions (Adventurers 1.0,
Skeletons 1.0): 41-bone rig, every animation baked into each model, about 3.5-4.7 MB each.

The newer ones here use KayKit's 23-bone rig and carry **no animations**. All of them share
the animation files in `animations-1.1/Rig_Medium/` (load those as an AnimationLibrary on
the character's AnimationPlayer). Each model is about 0.3-0.5 MB, so a switch would make the
web download much smaller. Animation names changed, e.g. `Idle` is `Idle_A`, `Spellcast_Shoot`
is `Ranged_Magic_Shoot`, `Spellcasting` is `Ranged_Magic_Spellcasting`, skeleton rising is
`Skeletons_Awaken_Floor`, skeleton walk is `Skeletons_Walking`. Old 1.0 animations do not fit
the new rig, and the reverse.

| Rig_Medium file | Animations |
|---|---|
| General | Idle_A/B, Hit_A/B, Death_A/B, Spawn_Air, Spawn_Ground, Throw, Interact, PickUp, Use_Item |
| MovementBasic | Walking_A/B/C, Running_A/B, Jump_* |
| MovementAdvanced | Dodge_*, Running_Strafe_*, Walking_Backwards, Crouching, Sneaking, Crawling |
| CombatMelee | 1H, 2H and dual-wield attacks, Block, Melee_*_Idle, kick, punch |
| CombatRanged | 1H/2H aim, shoot, reload; Bow draw/release; Ranged_Magic_Raise, _Shoot, _Spellcasting, _Spellcasting_Long, _Summon |
| Special | Skeletons_Awaken_*, Skeletons_Death, _Resurrect, _Idle, _Taunt, _Walking, _Spawn_Ground; EXPERIMENTAL_Medium_Transform |
| Simulation | Cheering, Waving, Sit_*, Lie_*, Push_Ups |
| Tools | Chop, Dig, Hammer, Fishing_*, Lockpick, Work_* |

`Rig_Large` is a bigger body (the large mannequin) with its own short set: melee, 2H slam,
smash, dodge, flexing and a transform. Good for a boss built on the large mannequin.
