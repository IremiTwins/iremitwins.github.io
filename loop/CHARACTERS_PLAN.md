# Characters from the new KayKit packs (plan, run 136)

Nika added newer KayKit packs in `library/kaykit/` (Adventurers 2.0, Skeletons 1.1,
Character Animations 1.1, Forest Nature, RPG Tools; all CC0) and asked for them to be used
for new enemy types and characters. George asked for a knight to play as, with its own
skills, and a multiplayer mode. This page says what the loop will build, in what order, and
what needs Nika's choice. Nothing in the game changes in this run.

## 1. Move the mage and skeletons to the newer models (do first)

**Why.** Today each character carries its own copy of every animation (Adventurers 1.0,
Skeletons 1.0). Imported, they are most of the game's download: the mage 1.2 MB and each of
the four skeletons 1.8 MB, about 8.5 MB of the 11.3 MB game data (`index.pck`). The newer
models are 0.3 to 0.5 MB each and share one set of animations, of which the game needs
about five files (General, MovementBasic, MovementAdvanced, CombatRanged for casting,
Special for skeletons rising and walking; CombatMelee for their swings). Expected game data
after: about 5 to 6 MB, so a faster first load in the browser.

**What changes.** Animation names (the game uses about 20, e.g. `Idle`, `Walking_A`,
`Running_A`, `Running_Strafe_Left`, `Jump_Start`, `Hit_A`, `Death_A`, `Spawn_Ground`,
`Spellcast_Raise`, `Spellcast_Long`, `Spellcast_Shoot`, `Spellcast_Summon`, and the skeletons'
`1H_Melee_Attack_Chop` and `2H_Melee_Attack_Chop`), which become e.g. `Idle_A`,
`Ranged_Magic_Shoot`, `Skeletons_Awaken_Floor`, `Skeletons_Walking`. One table of old name
to new name, in one file, so nothing else needs to know. The rig changes from 41 bones to 23:
the hand bone the staff, glow and shield hang from gets a new name; the rim light, tint,
hit flash and contact shadow work on any mesh and should not care.

**Risks.** The newer models' look is close but not the same (the mage's face, colours); the
title screen and card pictures are made from the game, so they follow. Saves are not
affected. If a needed animation is missing from the shared set, the old model stays for
that character.

**Slices, one a run.** (a) The minion skeleton alone, behind one switch, pictured side by side
with the old one; (b) the other three skeletons and the shield kind; (c) the mage; (d) take
the old models out, measure the download.

## 2. New enemy types the packs give

Each one is a row in `Skeleton.KINDS` plus what it does; at most one new kind every three
runs, as with everything new.

| Idea | From | What it does | Answers |
|---|---|---|---|
| Crossbow skeleton | Skeletons 1.1 `Skeleton_Crossbow`, `Rogue` | Keeps far off and shoots bolts you can see coming, in a straight line; a row or a ward stops them reaching you | Standing still to draw big seals |
| Axe brute | `Skeleton_Axe`, `Warrior` | Slow, spins its axe when close: a ring you must leave | Casting point blank |
| Big skeleton (large rig) | Rig_Large animations on the mannequin | A second boss for wave 10 (already in the backlog): a 2H slam and a smash | Gives the "second boss" item its body |

## 3. A playable Knight (George)

A second character chosen on the title screen, from Adventurers 2.0 `Knight.glb` with a
sword and shield, using the CombatMelee animations. The mage's game is drawing seals; the
Knight's own skills need a design of their own. A first idea to react to:

- **Left click** swings the sword (a short arc in front, 2 damage, a combo of three).
- **Right click** raises the shield: blocks hits and hexes from the front, slows walking.
- **Seals, but few:** the Knight draws seals too, but only one mark of essence and no
  stamps; they "charge" the sword instead of flying (a fire seal makes the next three swings
  burn). So the board still matters, but the Knight is close-up.
- **Dash** (Shift) into a crowd, knocking them back.

Needs Nika's (and George's) say before building: is this the Knight they mean?

## 4. Multiplayer (George)

The site is static (GitHub Pages): there is no game server, and the loop may not add one.
What is possible:

| Kind | How | Cost | Note |
|---|---|---|---|
| Two players, one screen | Split screen, or one shared camera; keyboard and a gamepad (gamepad support is already in the backlog) | Medium: input for two, the HUD twice, the waves sized for two | Works on the site as it is |
| Two browsers, a shared code | WebRTC between the two browsers; one player hosts, the other types a code | Large: every spell, creature and patch kept in step between two machines | Needs a small signalling service to swap the code (a free public one, or copy-paste of a long code by hand); not allowed to be set up by the loop |
| Online, with matchmaking | A real server | Out of reach | Not possible on this site |

The loop's suggestion: two players on one screen, after gamepad support, once the Knight
exists (a mage and a knight together).

## For Nika

Choose in the playtest notes:
1. Go ahead with moving to the newer models (section 1)? The loop will start on it unless told no.
2. Which new enemy first: crossbow skeleton, axe brute, or the big one as the wave 10 boss?
3. Is the Knight above what George means? Anything to change?
4. Multiplayer: two players on one screen, or not now?
