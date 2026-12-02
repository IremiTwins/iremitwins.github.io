# Little Big Wizard

A Godot 4.5 project built one feature at a time. A mage walks, runs, jumps and
casts spells that are **drawn as seals**. The idea comes from the Sigil design
notes (`NikaVault/Projects/Game Design/Sigil/`).

**To play:** https://iremitwins.com/nika/games/first-3d-game (always the newest build).
The Windows exe in Nika's Battlestation folder is a snapshot from 2026-11-11.
**Source of truth:** this branch (`lbw-source`). An hourly loop works on it; see `loop/LOOP.md`.
**To edit:** Godot 4.5 > Import > pick `project.godot`, then F5.

## Controls

| Key | Does |
|---|---|
| WASD / arrows, Shift, Space | move, run, jump |
| Tap Shift | dodge: a quick hop the way you are moving (backwards if standing still). Nothing can hurt you during it. Not while casting; 0.9 s between dodges. |
| Mouse | look (click the game first; Esc lets go of it and pauses) |
| Left click or F | cast the chosen seal at the crosshair |
| 1 to 5, mouse wheel | choose a spell slot |
| Q | open the inscription board for the chosen slot |
| - and = | less / more mana to hold (20 up to 5000) |
| 0 | unlimited mana on / off |
| T | lessons: put away, bring back, or start again once finished |
| F11 | full screen |
| F1 | the title screen: waves or sandbox |
| F2 | forest / training yard |
| M | sound on / off (also a row in Settings; kept between visits) |
| K | key sheet on / off (until then the top left shows only a small K key and "keys" on a dark backing) |
| Tab (on the board) | pieces / ink |

On the board: Z undoes, X clears, 1 to 5 chains another slot, Enter or Q
seals, Esc or Backspace cancels. The world is paused while it is open. In full screen
in a browser, Esc stays with the game (Keyboard Lock in `web/shell.html`, Chromium browsers):
hold Esc to leave full screen; elsewhere Backspace cancels without ending it. Your seals, mana
setting, lesson progress, found blends and board mode are saved.

## Waves or sandbox

The game opens on a title screen: its name, the mage standing in the forest, and a
card with a picture for each way to play (1 or 2, or click). F1 brings it back at any
time. Its words, layout and the camera behind it are named numbers at the top of
`ui/title.gd`; the card pictures are `ui/menu/*.jpg`, taken with `loop/shot.sh ... hud=0` (the Knight's own, `knight_*.jpg`, show when playing the Knight, and the frozen ruins' own, `*ruins_*.jpg`, there: `Title.picture`). **A** on the title changes the place (run 181): the forest or the frozen ruins (`Settings.arena`, kept with the settings; `world/biomes.gd`); the level is built again as it, both modes work in both, the best wave is one for both. The Waves card shows the best wave of the hero you play now (run 208: "Mage best: wave 7", `Title.best_line`; each hero's is kept in `Records.best_by_hero`; a save from before then shows the overall best) On the title the hero turns its head a little toward the mouse, easing (run 256: `ui/head_turn.gd`, a skeleton modifier: `TURN` 20 degrees, `TILT` 8, `EASE`). The first time the title shows after a new best of the hero you play, the Waves card flares gold, a gold edge swelling out and fading twice (run 221: `FLARE_TIME`, `FLARE_PULSES`, `FLARE_GROW` in `ui/title.gd`; `Records.fresh_best`).

The **Settings** button under the cards (or S) opens a panel in their place: volume,
sound on/off (the same switch as M in play), mouse look speed (0.25x to 3x) and full
screen, or from the pause screen: volume, sound on/off, mouse look speed, screen shake (off to full; every shake in the game follows it), bright flashes (25% to full: a hit's flash, the light of bursts, lightning and the casting flare follow it, `Settings.flash`), HUD size (90% to 125%: the HUD's text, bars and slots, run 206) and full screen. Arrow keys or the mouse; Esc or Back returns to where it was opened from. **Reset to defaults**, beside Back (run 249), puts volume, sound, look speed, shake, flashes and HUD size back as made (`Settings.reset`; full screen, the hero and the place stay); it is dimmed while there is nothing to put back (`Settings.at_defaults`). The bottom buttons are `Settings.BUTTONS`, laid out left to right by `SettingsPanel.BUTTON_ORDER`. Volume, sound on/off, look
speed, shake, flashes and HUD size are kept in `user://settings.cfg`, apart from the
spellbook's save, so they hold in wave runs too; full screen is not kept (a browser
only allows it straight after a click). Sound off used to be a spellbook note; an old
save's note is read once and carried over. Ranges and steps are named numbers at the top
of `ui/settings.gd`; the panel's layout and drawing are `ui/settings_panel.gd`.

The **Grimoire** button beside it (or G) opens two pages in the same place (Tab or the tabs switch; each tab counts what is found). Blends: a tile each, with the two essence marks that make it; a blend ever cast in a wave run (`Records.blends`) is named on its colour, the rest show "?", and the tile under the mouse says what it does or what to cast. A found blend's tile shows in its top right corner how many wave-run casts have held it (run 259: "x14", `Records.casts_of`, kept in `Records.blend_casts`; `COUNT_SIZE`), and its line ends "Cast 14 times." A seen reaction's tile counts likewise how many times it has happened in wave runs, and its line ends "Seen 7 times." (run 281: `Records.times_seen`, `reaction_counts`). Reactions: each way a spell turns one patch into another (`Patches.reactions()`), as the two patches' colours with an arrow, named once seen in a wave run (`Records.reactions`), else "?" with a spell to try. G, Esc or Back return to the title. Layout and words are named at the top of `ui/grimoire.gd`.

**The Knight.** C on the title screen changes who you play (`Settings.hero`, kept with the settings): the Mage, or the Knight (`player/knight.gd`, KayKit Adventurers 2.0 with a sword and a shield, moving with the same shared animations). A left click swings the sword instead of casting: three swings in a row make a combo (`DAMAGE` 2, 2, 3; `SWING_TIME`, `COMBO_WINDOW`), each hitting what is in front within `REACH` (2.4 m) and `ARC` (110 degrees). Holding the right mouse button raises the shield (`block`, run 151): a hit or a hex from in front, within `BLOCK_ARC` (140 degrees), does nothing but shove the Knight back (`BLOCK_SHOVE`), with sparks, a clang and a gold flash on the shield (run 238: `SHIELD_FLASH`, `SHIELD_FLASH_ALPHA`); behind the shield the Knight walks at `BLOCK_SLOW` (half) and cannot run, turned to the crosshair (`Blocking`, with walking legs made for it in `player/mage_anim.gd` as for a cast). A left click with the shield up is a shield bash (run 211; `bash`, the animation `Shield_Bash`; the shield's numbers and where the bash lands are in `player/knight_shield.gd`): what is in front within `BASH_REACH` (1.9 m) and `BASH_ARC` (100 degrees) is stunned for `BASH_STUN` (1.2 s), hurt `BASH_DAMAGE` (1) and shoved back (`BASH_PUSH`); the shield is down for `BASH_TIME` (0.5 s) and the next bash waits `BASH_REST` (1.5 s). One that meets something holds the world still a moment, shorter than a big hit's (run 242: `HitStop.BASH_SECONDS`, 0.04 s). It has its own sound, a heavy wooden thud with a ring of metal (run 227: `bash` at the end of `audio/make_sounds.py`, `BASH_DB`, 6 dB quieter when it meets nothing). Seals still go off with a full surge (H for the Knight). E charges the sword with the chosen seal's element (run 154; `charge`): `CHARGE_COST` mana (8) whatever the seal's size or stamps, for `CHARGES` (3) swings; the blade shows the element's colour (`BLADE_GLOW`, an unlit layer over it) and each charged swing that hits sets off a small burst of it in front (`CHARGE_RADIUS`, `CHARGE_AHEAD`; `Elements.infuse`, sparing the Knight); a charged swing that fells something bursts `FINISH_SCALE` (1.6) times as wide, a finishing flourish (run 189). Tapping Shift is the Knight's dash (run 157): forwards when standing still, `DASH_BOOST` faster than the mage's dodge, the shield held in front (`dashed`); whatever comes within `DASH_REACH` is hurt (`DASH_DAMAGE`) and thrown aside (`DASH_PUSH`), once each per dash. A dash throws up a short trail of dust at the Knight's feet (run 236: `DASH_DUST`, `DASH_DUST_SIZE`; `world/dust_trail.gd`, shared with the rolling boulder). In the sandbox the Knight has five lessons of its own (run 167; `KNIGHT_LESSONS` in `ui/tutorial.gd`, kept in the note `knight_lesson`): a three-swing combo, the shield up, E charging the sword, a dash, and (run 226, last so saved places still mean the same lesson) a shield bash, each passed by doing it once. Each swing leaves a bright arc behind the blade (run 171; `player/sword_trail.gd`: `LIFE`, `DRAW_TIME`, `ALPHA`; `Knight.ARC_STEEL`, or the charged element's colour).

**Warm-up.** A browser builds each shader the first time something using it is drawn, and stalls while it does. So once a visit, while the title screen is up, one of every element's burst, every ground patch, a bolt, a fuse, shards, a hit's bits, a mana spark and a spawn's earth are set off for a moment in the forest itself, behind the title's cards (`world/warm_up.gd`: `DEPTH`, `AT`, `TIME`), with no sound and no shake, then cleared away.

**Pause.** Letting go of the mouse in play (Esc, or the browser taking the pointer back) stops the fight and shows a pause screen: go on (1 or Esc), settings (2), or back to the menu (3). In a wave run it says the run so far (run 216): "Paused on wave 3." (`PAUSED_ON`) over the end screen's lines (felled, cast, blends, the biggest hit; `Waves.tally_lines`). Under the cards it shows the seals in hand, a row of the five slots with their numbers and costs, the chosen one outlined in gold (run 257: `draw_hand`, `HAND_ICON`, `HAND_BELOW` in `ui/overlay_cards.gd`), and under it the chosen one by name and cost, or how to fill it if empty (run 272: `chosen_line`). It is in `ui/overlay.gd` (`PAUSE_CHOICES`, `should_pause`). Its Settings card names the settings from the panel's own rows, in lower case except a word in capitals ("HUD size", run 250: `_in_line`).

**Sandbox** is the game as it was: nothing fights back, every word is
unlocked, mana is yours to set, and the lessons run here.

**Waves** is a run (the very first one opens with three lines on what to do and a
longer pause before wave 1; `INTRO` in `world/waves.gd`, remembered in the settings file):

- You have 10 health. Skeletons run at you and swing; a swing takes half a
  second to land, so you can step away, or stop it by stunning, freezing or
  shoving the skeleton.
- You start with two seals (a fire bolt and a wind burst) and three words:
  fire, wind and the line out. The board greys out everything else.
- Clear a wave and you heal 1 and pick one of three cards: a **scroll** (a
  new essence or behaviour for your seals) or a **boon** (health, mana,
  faster casts, faster mana, easier beats, a heal).
- A kind of skeleton is only sent once you have a word that can hurt it
  (embers need water, lightning, earth or frost; brutes need lightning or
  frost), so a run cannot get stuck. "immune" or "blocked" shows over a
  skeleton when a hit does nothing.
- Each skeleton climbs out of the ground throwing up clods and a ring of dust, leaving a churned patch that fades, in the place's colours (earth in the forest, snow in the frozen ruins: the biome's `rise` row) (`creatures/spawn_dirt.gd`; none for a floating wraith).
- Skeletons walk straight at the mage; one that walks into a trunk or rock for a moment (`BLOCKED_TIME`) angles off to one side (`DETOUR_ANGLE`, for `DETOUR_TIME`) to get round it.
- When the last skeleton of a wave falls, big gold words (`CLEARED_WORDS`) and a chime mark it; the cards come up `CLEARED_PAUSE` (1 s) later.
- Each wave is bigger and a little faster, and every four waves all
  skeletons gain 1 health. Nothing in a run is saved, and a run never
  touches your sandbox seals.
- Every fifth wave a boss comes with half the usual crowd: the **Bone King**, or on every
  tenth wave the **Bone Colossus** (a slam and an axe sweep in turn). Its
  health shows across the top of the screen. Its coming and going are events (`creatures/king_events.gd`): it rises in a burst of gold rock under a tall column of gold light, seen from anywhere in the clearing, with big gold words; it falls the same way, with a kick of the camera.
- A fallen skeleton sometimes (`DROP_CHANCE`, 15%) leaves a **seal fragment**, a
  crystal glowing in an essence you know. Walk into it and the chosen seal gains
  a mark of that essence for the run (bigger, or a blend); a seal that cannot take
  it gives mana instead. A soft column of light in its colour stands over it, pulsing, so it
  is seen over the grass from across the clearing (run 217: `COLUMN_HEIGHT`, `COLUMN_STRENGTH`,
  `world/fragment_column.gdshader`); off screen, an arrow in its colour at the screen's edge points
  to it (run 244, `ui/hud_pointer.gd`: `MARGIN`, `SIZE`, `RANGE`). It fades after a while (`world/fragment.gd`). Within `NOTICE`
  (6 m) the chosen slot glows in its colour and a line beside the slots says what that
  slot would become, so pressing 1 to 5 first picks another.
- When you fall, the end screen shows the wave and what felled you (run 248: "Felled by an ember on wave 6.", `FELLED_BY`, `felled_name` in `ui/overlay.gd`; the player keeps `felled_by`), whether it is a new best for the hero you played (run 213: "Best as the Knight: wave 12", `BEST_AS` in `ui/overlay.gd`; "Best ever" before any hero has a record), and
- Under the end screen's bottom line, a row of pips: one per wave reached this session, this run's filled, an earlier run's further ones hollow, your best ever gold (run 267: `draw_pips`, `PIP_RADIUS`, `PIPS_MOST` in `ui/overlay_cards.gd`).
  the run's tally: skeletons felled, seals cast, and the blends you cast. Enter
  or 1 goes again (`tally` in `world/waves.gd`).

| Skeleton | Health | Hits for | What to know |
|---|---|---|---|
| Plain | 3 | 1 | |
| Ember (red) | 4 | 1 | Does not burn. A soaking does 2 damage. |
| Frost (blue) | 5 | 1 | Cannot be chilled or frozen. Burns twice as hard. |
| Brute (helmet, big) | 9 | 2 | Armour takes 1 off every hit, unless it is stunned or frozen. |
| Hexer (pointed hat), from wave 3 | 3 | 1 | Stays back and throws a slow bolt every few seconds. Step aside, or stand behind a pillar or rock. |
| Stalker (hood), from wave 4 | 2 | 1 | Very fast, runs in a zigzag, strikes quickly. Ice, mud and freezes slow it. |
| Burster (green), from wave 5 | 2 | 2 | Blows up when it reaches you and when it falls, hurting everything close by (3 to other skeletons). |
| Shield (carries a round shield), from wave 4 | 5 | 1 | Blocks any spell landing in front of it (within 70 degrees of where it faces): no harm, no burning, chilling or soaking. Hit it from the side, from behind, or on top of it; lightning, from the sky, gets through, and so does a Comet; a shove still moves it and drops its guard while it staggers (`creatures/shield.gd`). |
| Wraith (pale blue, floating), from wave 5 | 3 | 1 | Floats 2.4 m up, out of reach of spells going off on the ground under it; a bolt flying into it, or a burst up beside it, hits. Throws hexes like a hexer (`creatures/hover.gd`). |
| Splitter (big, golden bones), from wave 6 (run 229) | 5 | 1 | When it falls, two splitlings (small, quick, 1 health) climb out of its bones `SPLIT_SPREAD` (1.3 m) away (`splits` in `creatures/skeleton_kinds.gd`, spawned in `world/waves.gd`), so the wave goes on until they fall too. Splitlings do not split. They climb out throwing up bone chips and pale bone dust, not earth (run 243: `SpawnDirt.BONES`). |
| Burrower (sandy bones, orange eyes), from wave 7 (run 247) | 4 | 1 | Further than `FROM` (7 m) from the mage, it sinks into the ground in a spray of earth (untouchable while under); a bright ring closes in on the ground `BESIDE` (1.9 m) from the mage for `UNDER_TIME` (1.3 s), then it climbs out there; it rests `REST` (6 s) before burrowing again (`creatures/burrow.gd`). |
| Caller (purple hat), from wave 6 | 8 | 0 | Stays back and raises two plain skeletons every 7 seconds. |
| Bone King (gold, huge), on waves 5, 15, 25... | 30, then +12 each time | 3 | Armoured. Slams the ground: a ring warns for a second (a bright edge at its reach, cracks glowing, a fill spreading out that reaches the edge as it lands; `creatures/slam_ring.gdshader`), then everything standing in it is hit. Jump as it lands, or leave the ring. Raises three skeletons at two thirds and one third health. Shoves barely move it. |
| Bone Colossus (ashen, bigger still), on waves 10, 20... (`Waves.boss_kind`, `COLOSSUS_EVERY`) | 40, then +15 each time | 3 | Armoured, the newer Warrior skeleton at 2.9 times. Its attacks take turns: a slam like the King's (a gold ring, reach 5: jump it or leave it) and a sweep (a red ring, reach 3.4, `SWEEP_TINT`: its axe swings round and hits on the ground or in the air, so get out). Raises help like the King. Its name is over its own health bar (`boss_name`). |

Waves are laid out in `world/waves.gd`; the kinds are a table at the top of
`creatures/skeleton.gd`.

A hit shows: the damage floats up as a number, the skeleton flashes red and jolts
back, and a health bar appears over it. A skeleton that falls collapses, then comes
apart into bones that scatter, settle and sink away (a training skeleton gets back
up whole). The feel numbers are constants: `FLASH_COLOR`, `FLASH_TIME` in
`creatures/status.gd`; `KNOCK_DISTANCE`, `KNOCK_TIME` in `creatures/skeleton_look.gd`;
`CRUMBLE_DELAY` in `creatures/skeleton.gd`; the bones' flight in `creatures/bone_burst.gd`. Embers smoulder (rising sparks, bones glowing like coals, and a warm flickering glow on the ground under them, run 209: an unlit additive disc, `creatures/kind_pool.gdshader`, one draw call and no light; `POOL_RADIUS`, `POOL_STRENGTH`, `POOL_FLICKER`), frost skeletons shed frost (falling flakes, a cold glow, and a faint cold rime glow on the ground under them, run 219: `pool_strength` in their `KindFx.FX` row); wraiths lay a pale blue one on the ground below them as they float (run 222; `SkeletonHover.lift` keeps it on the ground), and a burster has a throbbing green core seen through its ribs (`creatures/kind_fx.gd`). A stunned skeleton has a few small yellow sparks circling its head while the stun lasts (run 233, `creatures/stun_stars.gd`: `COUNT`, `RADIUS`, `HEIGHT`, `SPIN`). A frozen one glints: a few small bright diamonds winking on its ice while it is frozen (run 241, `creatures/frost_glint.gd`: `AMOUNT`, `SIZE`, `GLOW`). Every skeleton's eyes glow: faintly for plain ones, brightly in its kind's colour for the awkward kinds (`EYES`, `FAINT`, `BRIGHT` in `creatures/eye_glow.gd`; the model's own eyes mesh lit, no extra draw call). A kind's headgear (the brute's helmet, the hexer's and caller's hat, the stalker's hood) tumbles off and lies among its bones (`PROPS` in `creatures/skeleton_look.gd`). `loop/fall_shot.gd` pictures three falling at once.

A spell's hit flashes the creature in the colour of what hit it (its element's colour, made vivid: `HIT_SATURATION` in `creatures/status.gd`; a burn, a zap or a patch on the ground likewise) and flings a few bits of that colour (`SPARKS`, `SPARK_SPEED`, `SPARK_TIME` in `creatures/skeleton_look.gd`). Its floating number is in that colour too (run 199; `NUMBER_LIGHTEN`); a hit with no element keeps yellow, or orange for 3 or more. A hit with no element (a burster's blast) flashes `FLASH_COLOR` red.

The mage and every skeleton have a soft dark blob on the ground under their feet (a boss's wider and darker, run 246: `HEAVY_SPREAD`, `HEAVY_STRENGTH` in `characters/contact_shadow.gd`), so they sit on the ground even when the sun's shadow falls behind them. In the air (a jump, a floating wraith) it stays on the ground below, fainter and smaller the higher they are, gone at `FADE_HEIGHT` (4 m). `RADIUS` (0.55 m), `STRENGTH` (0.4), `SHRINK` in `characters/contact_shadow.gd`.

## Two ways to make a seal

Press Q to open the board. Tab switches between the two; the choice is saved.

- **Pieces** (the default). Click an essence on the left to put it in the
  circle. Click a behaviour on the right to add it. Drag a line's tip to aim
  it. Right-click anything to take it out. Nothing has to be drawn.
- **Ink.** Draw every mark freehand, as described under "The seal" below.

Both produce the same seal, and a seal made one way can be edited the other.

## Levels

The game starts in the **forest**: rolling ground, a clearing, about 300
trees. F2 switches to the **training yard**, the flat test range with steps
and a wall. The forest is built in code by `world/forest.gd`; the numbers at
the top of that file set its size, hills and how much grows there. The yard
(`main.tscn`) has the forest's sky, light and grade (`world/atmosphere.gd`),
packed earth turning to grass toward the edge with a faint one-metre grid, stone
blocks (`world/yard_stone.gdshader`) and a ring of the forest's trees and rocks
round its edge (`world/yard.gd`: `TREES`, `ROCKS`, `RING_NEAR`, `RING_FAR`).

## The cast bar

Casting takes time: 0.7 seconds for the cheapest seal, up to 2.6 for a costly
one. A ring closes around the crosshair with one to three gems (beats) set in it.
Press a key as the bar crosses a beat and the spell changes on its way out:

| On a beat | Does |
|---|---|
| Left click or F again | Perfect: a quarter of the mana back, the rest of the cast takes half as long, and the spell is one size bigger |
| Z X C V B N | Adds fire / frost / water / wind / lightning / earth. A second kind blends. |
| E | Two more bolts (or one, if the spell did not fly) |
| R | One size bigger |
| G | No bolts: it goes off around you |

The bar is a ring around the crosshair that draws itself like a seal, in the
colour of what is being cast; the beats are gems set in it. A gem that is hit
bursts (gold for a perfect), and a flawless cast sends two gold rings out. Two lines under it
name the beat keys (`RING_KEYS` in `ui/hud.gd`). You can walk
while casting, but not run.

Changes made on a beat are free, every beat hit fills the surge, and hitting
every beat of a cast that has two or more casts the whole spell twice. Each
beat takes one press, and a press off the beat wastes the next beat. Ignoring
the beats costs nothing: the seal is cast as written. The timing numbers are at the top of `player/player.gd`
(how many beats a cast of a given length gets: `BEATS_BY_LENGTH` in `player/mage_beats.gd`);
the limits of a change (most marks, most bolts) at the top of `player/cast_change.gd`.

## Fifteen stamped marks

Besides the six behaviours there are fifteen marks you stamp on (a row of
buttons on the board; in a wave run each needs its scroll):

| Stamp | Does |
|---|---|
| Fork | Where the bolt lands it splits into three smaller bolts that fly on |
| Bounce | After landing it jumps to the next nearest creature, three times |
| Trail | The bolt leaves its burst every few steps of its path, starting once it is clear of the mage (`trail_clear` past its own reach) |
| Orbit | The spell goes off eight times, turning a full circle round you. With no line out, the bursts circle you and spare you |
| Curse | It sticks to the nearest creature and goes off when that creature falls |
| Aura | With no line out it wraps the mage in its essence for a while (6 s plus 2 per mark) instead of bursting: wind speeds you, earth halves hits, water heals, fire, frost and lightning burst round you (sparing you); a blend gives both boons. `player/mage_aura.gd` (Gio's idea) |
| Return | After it lands, the bolt flies back and bursts again, one size smaller, `return_short` (3 m) in front of the mage. Needs a line out |
| Pull | Just before it goes off, creatures within `pull_reach` (2.5 times its reach) are dragged in to the middle (`pull_force`), a ring closing in; it goes off `pull_delay` (0.35 s) later. All three in `sigil/spell_caster.gd` |
| Shatter | Whatever it kills (within `shatter_window`, 1 s) bursts again where it fell, one size smaller; that burst shatters again while it can still get smaller, so a three-mark seal goes three deep |
| Delay | It waits a beat where it would go off (a ring closes in on the spot), then goes off. With no line out it goes off where you stood, not where you went. The wait is `wait_delay` in `sigil/spell_caster.gd`; the ring is `spells/fuse.gd` |
| Grow | The further the bolt flies before it lands, the bigger everything where it lands: past `grow_start` (5 m) each metre adds `grow_per_metre` (5%) to its reach, up to `grow_most` (twice as wide). In `sigil/spell_caster.gd`. Needs a line out |
| Scatter | A moment after the bolt lands (`then_delay`), five smaller bursts pop up one after another in a ring around the spot, `orbit_reach` (3.5 m) out (`Seal.SCATTER_TURNS`). Dots carry over to them. Needs a line out |
| Mirror | The whole seal is cast again at the same moment, turned straight round (`Seal.MIRROR_TURN`, 180°): bolts fly ahead and behind; with no line out the bursts land a few steps ahead and a few behind (`orbit_reach`). With Orbit both copies turn. Costs the seal's price times 2^0.75 (about 1.7), like any repeat |
| Comet | The bolt flies in an arc, as high as `comet_rise` (0.4) of how far it goes (between `comet_low` 3 m and `comet_high` 9 m), and lands on the spot from above. Going over, it touches nothing until `ARC_TOUCH_FROM` (three quarters) of the way, so rocks, walls and creatures in between do not stop it; what it brings down is not stopped by a shield (`above` in `Elements.infuse`). It flies at `ARC_SPEED` (0.7) of a bolt's speed (`spells/bolt.gd`) and adds `Runes.COMET_COST` (3) to the price. Trail does nothing on a comet. Needs a line out |
| Siphon | Each creature the spell kills within `siphon_window` (1.5 s, `sigil/spell_caster.gd`) of it going off gives back `Runes.SIPHON_MANA` (2) mana, once per creature however many repeats watched it, and a blue spark flies from it to the mage (`spells/mana_spark.gd`). A Shatter's shards siphon too. |
| Sentry | Run 218. Where the bolt lands it bursts, then stays and fires `Seal.SENTRY_SHOTS` (3) smaller bolts (one size smaller, no other stamps) at the nearest creature, `pulse_delay` (0.7 s) apart, each picking the nearest again (`seek`, within `seek_range`); with no creature near, a shot fizzles. While it fires, a small glowing diamond in the seal's colour hangs over the spot, turning, and fades after the last shot (run 224, `spells/sentry_rune.gd`: `SIZE`, `HEIGHT`, `HALO`). Examples: Watchtower; Mortar (with Comet) and Hive (with Scatter), run 237. Needs a line out |

Fork, Bounce, Trail, Return, Grow, Scatter and Comet need a line out. On the board, E loads example seals
to take apart (sandbox). Four essence marks now make a fourth size, vast.

## Mana

The blue bar bottom left. A tick on it marks the chosen seal's cost; while there is not enough
mana for it, the tick is red and the missing stretch of the bar is shaded red (run 261:
`SHORT_FILL` in `ui/hud.gd`), and the slot's cost turns red too. The moment the bar fills right up a soft chime plays (run 282: `chime_full` in `audio/make_sounds.py`, `FULL_DB`; not with unlimited mana).

## Surge

A gold bar under the mana bar. It fills as you hurt things (more for
finishing one off) and as you hit beats. When it is full, right click (or H)
casts the chosen seal for nothing, whatever it costs. That is how a seal
worth hundreds of mana gets cast in a wave run.

## What stacking costs

Repeats get cheaper as they pile up: doing something five times costs about
3.3 times as much, and each level of nesting adds 5%. The numbers are
`REPEAT_POWER` and `STRAIN_PER_LEVEL` in `sigil/runes.gd`.

## Sound

Every sound is made from noise and sine waves by `audio/make_sounds.py`
(needs Python with numpy and scipy), so there are no files to license. To
change a sound, edit its recipe there and run the script from inside the
`audio` folder. `audio/sound.gd` plays them: `Sound.at(...)` for a sound at a
place in the world, `Sound.ui(...)` for the board and chimes. A blend sounds
like its two essences together. Each place has its own loop behind it all (`ambient` in its `world/biomes.gd` row): birds in a light wind in the forest, a cold wind with long hollow gusts in the frozen ruins.

## Lessons

A new mage gets ten lessons (top right of the screen), one idea each: a
burst, a bolt, size, blending, a ward, a row, pulses, seeking, chaining, and
a stamp (Delay; any stamp passes it). A mage who had finished the nine gets the tenth.
During a lesson the board shows the lesson's seal faintly to copy whenever its
circle is empty (X empties it). With pieces, what the lesson still wants (an essence, a behaviour, a stamp) has a pulsing green outline (`wanted`, `point_at` in `sigil/board_columns.gd`). A slot's own seal is always kept. A lesson is passed when a seal showing its idea is sealed.

## How a seal works

One circle. Inside it: what the spell is made of. Around it: how it behaves.

| Inside | Does |
|---|---|
| Fire `^` | burns over time, throws things, leaves flames for a moment |
| Frost `v` | chills (half speed) |
| Water `~` | soaks, leaves a puddle |
| Wind (a line that loops over) | shoves hard; in the forest a few leaves come swirling down after it (run 283: `_leaves` in `spells/explosion.gd`, `LEAF_COUNT`, `LEAF_FALL`; a place's `leaves` row) |
| Lightning (a jagged bolt) | stuns and hurts; its scorch mark smokes for a moment (run 284: `_smoke_curl`, the `smoke` key on its `MARKS` row) |
| Earth `M` | a stone pillar pushes up, lifting whatever stood there |

More marks make a bigger burst (1 small, 2 wide, 3 huge, 4 or more vast), and a bigger
burst hits harder: its direct hits are multiplied by `Elements.POWER_BY_SIZE` (1, 1.5, 2, 3;
rounded up), so a stacked seal is the answer to tougher late waves. Burns, patches on the
ground and boulders hit as usual (`Status.power` is set for the burst's own hits only).

## Blends

Two different essences in one seal do not act one after the other. They
become a new element. A seal blends two kinds at most; a third is left out.

| | Fire | Frost | Water | Wind | Lightning |
|---|---|---|---|---|---|
| **Frost** | Rupture | | | | |
| **Water** | Steam | Ice | | | |
| **Wind** | Firestorm | Blizzard | Rain | | |
| **Lightning** | Plasma | Hail | Storm pool | Thunderclap | |
| **Earth** | Magma | Glacier | Mud | Boulder | Lodestone |

| Blend | Does |
|---|---|
| Steam | a cloud that scalds whoever enters, then again every 2 s |
| Firestorm | fire over 1.5x the area, with wind's shove |
| Magma | a pool: burning, barely able to walk, 1 damage every 1.2 s |
| Rupture | 2 damage and a hard blast, nothing left behind |
| Plasma | 3 damage and a stun, in a small area |
| Ice | everything frozen solid at once, ice underfoot |
| Rain | a wide downpour that keeps everything in it wet |
| Storm pool | soaks and shocks, then shocks again every 1.2 s |
| Mud | a bog: whoever is in it can barely walk |
| Blizzard | chills, then freezes whoever stays in it |
| Hail | 2 damage and chilled |
| Glacier | a tall pillar of ice that freezes what it lifts |
| Thunderclap | a 3 s stun and a shove over 1.5x the area; a ring of yellow sparks crackles on the ground for a moment after it (run 251: `_crackle` in `spells/burst_extras.gd`, `CRACKLE_TIME`, `CRACKLE_PER_METRE`) |
| Boulder | a rock rolls the way the spell was heading: 2 damage to each creature it meets. Its burst throws up chunks and dust but no smoke and only a faint ball (`"smoke": false`, `"flash"` in its `BLEND_LOOKS` row), so nothing looks like a pillar |
| Lodestone | everything within 1.5x the area is dragged to the centre |

The board names the blend as you draw it and counts the ones you have cast.

| Around / in it | Means |
|---|---|
| A line across the circle's edge | it flies: one bolt per line, the way the line points (up = where you look) |
| A line right through the circle | it spreads into a row of 5, laid the way the line runs |
| A ring inside | it waits: a ward that goes off under whoever steps in (3 times) |
| Dots | it repeats: one more pulse per dot |
| A small loop (an eye) | it seeks the nearest creature |
| Another slot's seal (keys 1 to 5 on the board) | it chains: that seal goes off from wherever this one does |

No line out: it happens where you stand.

## Reactions

These are not shown in the game; they are there to be found.

| This | meets this | and |
|---|---|---|
| Frost | something wet, or already chilled | it freezes solid |
| Wind or earth | something frozen | it shatters (3 damage) |
| Fire | something frozen | it thaws, left wet |
| Fire | something wet | it only dries off |
| Water or frost | something burning | the fire goes out |
| Lightning | something wet | double damage, and it leaps to other wet creatures within 6 m |
| Fire | a puddle | steam (scalds once) |
| Frost | a puddle | ice (creatures slide on it) |
| Frost | steam | back to a puddle |
| Fire | ice | back to a puddle |
| Lightning | a puddle, steam, rain or a storm pool | it strikes everyone standing in it |
| Frost | rain | a blizzard |
| Frost | mud or a storm pool | ice |
| Fire | rain | steam |
| Water or frost | magma | it goes out |
| Wind | flames | the flames spread wider |
| Wind | steam | blown away |
| Water or frost | flames | put out |

Reactions happen between casts (or between the seals of a chain). Inside one
seal, two essences blend instead.

## Where things are

| File | What |
|---|---|
| `sigil/ink_reader.gd`, `sigil/ink_recipe.gd` | Strokes to marks (`InkReader`: each stroke recognised) to a recipe (`InkRecipe.read`, run 225: what is drawn where; `InkReader.read` passes to it). |
| `sigil/ink_writer.gd` | A recipe laid out as clean marks (`InkWriter.ink_for`), as if drawn perfectly: the starting seals, the examples, the lessons' faint seals, pieces mode. |
| `sigil/ink_marks.gd` | Finding and changing marks on the board: the mark under the mouse, which line or row is where, putting a stamp in or out. |
| `sigil/seal_words.gd` | A seal in plain words: `describe` (what casting it will do, under the board) and `short_name` ("Fire bolt", on the slots and the ring). |
| `sigil/seal.gd`, `sigil/seal_tree.gd`, `sigil/seal_examples.gd` | What a recipe means: words, cost, and the spell tree. The example seals (key E on the board) are `SealExamples.ALL` (run 220), still read as `Seal.EXAMPLES`. The spell tree a recipe makes (`Seal.to_tree`) is built in `sigil/seal_tree.gd` (`SealTree.build`, run 260). |
| `sigil/seal_art.gd` | Draws a seal (board, HUD, cast flash). |
| `sigil/inscription.gd`, `sigil/board_layout.gd` (where things are on the board: its side, corners, the reading's place, screen to canvas), `sigil/board_pause.gd` | The drawing board (UI only). What the fight does while it is open: it pauses, unless `SLOW_MOTION` (0, off) is above 0, when in wave runs it goes on at that speed with the mage standing still (run 191). |
| `characters/rig_anims.gd` | The newer KayKit characters (Skeletons 1.1, Adventurers 2.0) carry no animations; `RigAnims.give` puts an AnimationPlayer on one with the shared Character Animations 1.1 files (`characters/animations/`) under the game's own animation names (`SKELETON` maps them), so nothing else changes. Every skeleton is a Skeletons 1.1 model (`characters/skeleton11/`: the minion in `creatures/skeleton.tscn`, the Warrior, Mage and Rogue in `SkeletonLook.MODELS`), and the mage is the Adventurers 2.0 Mage (`characters/mage2/`, `RigAnims.MAGE`), holding the pack's staff on a bone attachment named as before (`MageAnim.hold_staff`). Game data went from 11.3 to 5.3 MB. |
| `sigil/spell_watch.gd` | The parts of a spell that wait: a Curse waiting for its creature to fall, Shatter and Siphon watching what they hit, a Delay's fuse. |
| `sigil/board_header.gd` (key line) | Above the board, the keys everyone needs in bright 14 px (`KEYS_MAIN`: add a piece or draw, take out, Q seal, Esc or Backspace cancel), then the rest quieter (`KEYS_MORE`: Tab, Z, X, E, 1-5, - = 0), per mode. |
| `sigil/seal_card.gd` | The seal's card, top right of the board (`loop/BOARD_PLAN.md` slice A): its name in its element's colour, what it is made of, its numbers (`SealNumbers`), and its cost at the top right on the name's line (a long name is drawn smaller, down to `NAME_SMALLEST`), on a gold-edged panel; the from-above map sits beside it, narrow (`MAP_WIDTH`; `SealMap.WIDE`). The seal's words stay under the board. |
| `sigil/seal_numbers.gd` | The line of numbers on the seal's card: what each burst hits for at this size (`HITS` times `Elements.POWER_BY_SIZE`, rounded up), what else it does and for how long (`Status` times, a thunderclap's long stun), the patch it leaves and how long it lasts (`Zone.KINDS`), and its reach. |
| `sigil/board_keys.gd` | The board's keys: Enter or Q seals, Esc or Backspace cancels, Z, Tab, E, X, 1 to 5, - = 0. What Z, Tab and E do is here too (run 275: `undo`, `switch_mode`, `load_example`). |
| `sigil/board_mouse.gd` | Pieces mode on the board: what a click, a drag or a right click does (pick a piece up and drop it in, turn a line, take a piece out) and which side-column piece is under the mouse. |
| `sigil/board_ink.gd` | Ink mode on the board (freehand): a left drag draws a stroke that InkReader reads into a mark, a right click erases the nearest mark, a stamp button puts its mark in or takes it out, 1 to 5 chain another slot's seal. |
| `sigil/board_columns.gd`, `sigil/board_header.gd` | The board's drawing around the circle: the header (slot, lesson, keys, an example's name, and the hint on an empty board: `BoardHeader`, run 270), the essences on the left, the six behaviours on the right, by name only (run 153; `ESSENCE_NAME_SIZE`, `PIECE_NAME_SIZE`: the line of help for the one under the mouse shows under the stamps, `help_at`), their boxes (in a wave run a locked one shows only its dimmed name, and each column says once `LOCKED_NOTE`), the hint on an empty board, and the reading under it (what the seal will do, cost, notes). In a wave run, a word learned from a scroll this run and not yet used in a seal has a small gold "new" tag after its name (an essence or behaviour; `new_tag`, `NEW_TAG`) or a gold corner on its stamp (`StampRow.NEW_CORNER`), until a seal uses it (run 231; `Spellbook.learn`, `fresh`, `is_fresh`, `used`). While an example seal (E) is on the board as loaded, the header names it at the right ("Example: Watchtower", run 239: `EXAMPLE_TAG`; `Inscription.example_shown`). Each other slot's chain button shows that slot's seal cost, small under its number (run 266: `slot_cost`, `SLOT_NUMBER_SIZE`, `SLOT_COST_SIZE`). |
| `sigil/stamp_row.gd` | The board's stamp buttons (one per `Seal.TRAITS` entry, in `ROWS` rows (four rows since run 218, `ceil(count / ROWS)` across: four across, sixteen stamps; `HEIGHT` 22, `GAP` 2, so four rows take the room three did), narrowing to fit; `title_room`) and the line beneath them, the board's one place for help: the stamp under the mouse (with its group), else an essence or behaviour under it, else the groups' colours and names and `HINT`. The stamps go in `GROUPS` by what they do (run 156: In flight, Where and when, On a kill, On you; `order()`), each button with its group's colour down its left edge (`EDGE_WIDTH`). Under a hovered stamp's words, in gold, what it adds to the seal on the board (run 252: "Adds 16 mana to this seal (8 to 24).", `price`, `PRICE`), or that it is free or already on. |
| `sigil/seal_pieces.gd` | Pieces mode's rules: what a click adds or takes out, how much one seal holds (`MAX_MARKS`, `MAX_ARROWS`...), and the line the board says about each piece. |
| `sigil/board_draw.gd` | Drawing the board (`BoardDraw.draw`, from the board's `_draw`): the backdrop, the square with the seal and any stroke, the circle glowing while a piece is carried, the seal's card and map, the columns and the reading. Where things are stays in `sigil/inscription.gd`. |
| `sigil/seal_play.gd` | The map playing the spell in miniature (`SealPlay.play`): the steps the map's Pen records, grouped by beat (`beats`), a bright bolt along each line (`FLY_TIME`, `HEAD`), each burst flashing (`BURST_TIME`), Trail's bursts as the bolt passes, then `REST_TIME`. |
| `sigil/seal_map.gd`, `sigil/map_pen.gd` | The board's map (its drawing in metres and what it measures is `MapPen`, run 240): what a seal will do, seen from above, stamps included (`loop/BOARD_PLAN.md` slice E): Orbit's eight turns round you, Mirror's copy behind, Fork's three smaller bolts flying on (`FORK_REACH`, `FORK_FAN`), Scatter's ring (`BESIDE`), Sentry's shots off to one side with "x3" (run 223: `SENTRY_REACH`, `SENTRY_TURN`), Return's bolt back (`RETURN_SHORT`), Comet's bent path (`COMET_BEND`); copies after the first are fainter (`COPY_FADE`). A `Pen` measures the drawing first, then it is fitted into the map (`fitted`, never larger than `SCALE`), so a big seal is drawn smaller instead of running off it. It plays the spell in miniature, looping: a bright bolt flies each line in order and each burst flashes open (`sigil/seal_play.gd`; run 164). Trail shows `TRAIL_DROPS` fainter bursts along the line, flashing as the bolt passes (run 168). What happens at the same moment plays together (`beats`: every line out, Mirror's copy, Fork's three, Scatter's ring); Orbit's turns one after another (run 169). |
| `sigil/runes.gd` | The engine's spell tree and its cost rules. |
| `sigil/spell_caster.gd`, `sigil/rune_values.gd`, `sigil/spell_aim.gd` (where a spell goes: the point under the crosshair, Echo's turn round the mage, the creature nearest a point) | Walks a spell tree: bolts, wards, rows, pulses, chains. The runes that answer a question (where, who, how wide: gaze, landing, ahead, beside, homeward, nearest creature, the four sizes) are `rune_values.gd`. A bounce, a push and the grey puff of a part with nothing to do are `sigil/spell_small.gd` (`SpellSmall`, run 280). |
| `world/forces.gd` | What the elements do by force (`Forces`): shoving away from a burst, Lodestone dragging together, a Boulder set rolling, a pillar of stone or ice pushing up (`EARTH_JOLT`, `BOULDER_SPEED`, `LODESTONE_PULL`). `Elements.infuse` says which and how hard. |
| `world/self_harm.gd` | Whether the hero can be hurt by their own magic (run 212): `SPELLS`, health a burst of a `HARMFUL` element takes from the hero caught in it, and `PATCHES`, health a harmful patch (scald, hurt or zap) takes each time it would hurt a creature in it. Both 0: the hero is immune, as always. Only in a wave run, through the hero's own `hurt`. |
| `world/elements.gd` | The rulebook: every element and blend, and every reaction above. What each spell does to the patches it lands on is one table, `CHANGES` in `world/patches.gd` (with laying and finding patches); `Patches.reactions()` lists the ones that turn one patch into another, and a wave run keeps those it sees (`Records.reactions`, for the grimoire). |
| `world/ambience.gd` | The forest's small life: the campfire by the clearing (flames, a flickering light, `FIRE_ENERGY`) and the pollen drifting round the mage. |
| `world/patches.gd` | The patches spells leave and what spells do to them: the reaction table `CHANGES`, applying it (keeping reactions found in wave runs), `reactions()` for the grimoire, laying a patch (`MAX_ZONES` at once) and finding the patches a spell lands on. |
| `world/zone.gd`, `world/patch.gdshader` | Ground patches (puddle, ice, flames, steam, magma, rain, storm pool, mud, blizzard), one table row each; each row's `look` (one of `LOOKS`) picks how the shader draws it: a soft blob with a wandering edge, water rippling with a tide line (rain with drops, storm pool with arcs), ice cracked with a bright rim, flames rolling, magma's glowing cracks, mist drifting, mud bubbling. Tunables at the top of the shader. |
| `world/pillar.gd`, `boulder.gd`, `arc.gd`, `dust_trail.gd` | Stone and ice pillars, rolling rocks, lightning streaks. A rolling boulder throws up dust and small stones behind it in the place's colours (run 228: `TRAIL_SPEED`, `DUST_AMOUNT`, `STONE_AMOUNT`, `DUST_SIZE`, `DUST_LIGHTER`). |
| `creatures/status.gd` | A creature's states: wet, burning, chilled, frozen, stunned, mired; its state tint and the flash of a hit. |
| `creatures/bone_burst.gd` | A fallen skeleton's bones flying apart and sinking away (made in code, one MultiMesh). |
| `player/spellbook.gd` | The five slots, mana, found blends, saving. |
| `player/mage_beats.gd` | The beats of a cast: how many a cast gets (`BEATS_BY_LENGTH`), a beat nobody pressed for going by, and what a press on one does (the change, the surge, a flawless cast twice). |
| `player/mage_dodge.gd` | The dodge: a tap of Shift, a quick hop (`TAP`, `SPEED`, `SECONDS`, `REST`). |
| `player/mage_aura.gd` | Boons from the Aura stamp: one per essence, a ring round the mage's feet while it lasts (`BASE_TIME`, `PULSE`, `SPEED_UP`, `GUARD`, `HEAL`). |
| `player/hand_glow.gd` | The glow at the staff while casting, and the cast's one light: the colour of what is cast, growing as the cast fills, a flare as it goes (`SIZE`, `GROWTH`, `LIGHT`, `FLARE`, `LIFT`). |
| `player/mage_hurt.gd` | The hero is hurt (`MageHurt.hurt`): only in a wave run, the Knight's shield first, Aura's guard, the flinch, flash, kick and sound, and the fall at no health. |
| `player/mage_move.gd` | How the mage or Knight moves each physics frame: gravity, the jump, walking and running relative to the camera, the dodge, the landing crouch, turning the body, and back to the start after falling off the world; footsteps, the landing thump and footprints (`steps`). |
| `player/mage_camera.gd` | The camera behind the mage: its offset to the right (`SIDE`), the shake about that spot, the view widening while running (`BASE_FOV`, `RUN_FOV`, `FOV_EASE`), and its height easing after the mage's (`FOLLOW_EASE`, `FOLLOW_MOST`). When a boss rises it turns part way toward it, once, eased (run 264: `nudge_toward`, `NUDGE_TIME`, `NUDGE_SHARE`, `NUDGE_MOST`; a look, not a lock: the mouse still turns it; none with Screen shake off). |
| `player/camera_shake.gd` | Every camera shake, one row each (`KICKS`: beat, hurt, surge, big hit; bursts by size and distance), all scaled by the Screen shake setting. A seal costing `BIG_CAST` (25) or more kicks it as it leaves. The camera stops at tree trunks, rocks and props (layer 16), and widens by `RUN_FOV` (6 degrees) while running (`BASE_FOV`, `FOV_EASE` in `player/mage_camera.gd`). Its height eases after the mage's (`FOLLOW_EASE`, at most `FOLLOW_MOST` behind, `player/mage_camera.gd`), so jumps and landings do not jolt the view; sideways it is fixed, so aim is exact. |
| `ui/tutorial.gd` | The ten lessons, and the Knight's four (`KNIGHT_LESSONS`, passed by `did`). |
| `world/biomes.gd` | The places the level can be built as (`Biomes`, `current`): one row each of the ground's colours, which models grow and how many, the flowers' petals, the sound, the air (`air`: sky, fog, sun, for `world/atmosphere.gd`) what drifts round the hero (`motes`: pollen or snow, `world/ambience.gd`), what a rising skeleton throws up (`rise`) whether the hero's breath shows (`breath`: a pale puff every `BREATH_EVERY` seconds, `world/ambience.gd`) how many broken columns and stone rings stand round the clearing's edge (`edge_ruins`, run 202) and the footprints' colour, darkness and life where they differ from `player/footprints.gd`'s (`prints`: blue-grey and longer-lasting in snow, run 203). The forest is the first, the frozen ruins the second (run 178; chosen with A on the title since run 181) (`loop/ARENA_PLAN.md`). |
| `world/forest.gd`, `foliage.gdshader`, `model_foliage.gdshader` | Builds the forest level: ground, trees, rocks, bushes, grass, flowers; makes them sway. The places to find (the camp, the ring of old stones, the frozen ruins' columns, stumps and logs) are stood by `world/forest_props.gd` (`ForestProps`, run 210: `CAMP`, `RUIN`; repeated props drawn one MultiMesh per model, `_prop` with `many`, `_draw_many`, run 204). Grass leans away from the hero within `GRASS_PART` (run 173: the shader's `part` and `lean`, the hero's place in the global uniform `hero_position`, set by the player each frame). The hand-made mushroom and flower shapes (and the helpers that merge simple shapes into one low-poly mesh) are `world/forest_meshes.gd`. |
| `world/light_shafts.gd`, `light_shafts.gdshader` | Shafts of sunlight through the trees round the clearing, slanted with the sun, shimmering; one draw call (`COUNT`, `STRENGTH`). |
| `world/zone.gd`, `world/patch.gdshader` | Ground patches (puddle, ice, flames, magma...): what they do, and how they look (drawn lifted toward the camera so the ground never hides them). |
| `world/atmosphere.gd`, `sky.gdshader` | The forest's sky, clouds, fog, tonemapping and colour grade, and the sun's colour and shadows (`SUN_*`). Every setting is a named number at the top of `atmosphere.gd`. |
| `world/waves.gd`, `world/wave_lineup.gd`, `world/game.gd`, `world/records.gd` | The wave run: what comes in each wave (`WaveLineup`, run 230: each awkward kind's chance in `lineup`, together at most `AWKWARD_MOST`, 85%, of a wave; `ANSWERS`; `Waves.lineup` passes to it), the cards between waves; which mode is being played; the furthest wave ever reached (overall and for each hero, run 208) and the blends ever cast in wave runs, kept between visits in `user://records.cfg` (shown on the Waves card and the end-of-run screen). The end-of-run screen also tells the run's tally (`tally`): skeletons felled, seals cast, blends cast, and its best moment, the biggest single hit and the seal last cast before it (`note_hit`; the Knight's is "the sword"). |
| `ui/overlay.gd`, `ui/overlay_menus.gd` (what keys and clicks do on the settings panel and the grimoire, run 255), `ui/overlay_cards.gd` (drawing the cards, the end of a run and the pause screen: `EDGE_RESTING`, `PICTURE_Y`, `TITLE_Y`, `CARD_TEXT_*`, `LINE_SIZE`), `ui/card_art.gd` | The screens that pause the game: the title, settings, the cards and the end-of-run screen. The HUD is hidden while one is up. Each card between waves has a picture in its corner (`card_art.gd`: a scroll shows the mark it teaches, a boon a sign). A card under the mouse rises (`Title.HOVER_LIFT`) and its edge lights up; the others rest at `EDGE_RESTING`. A card's picture sits at `PICTURE_Y`, above its title (`TITLE_Y`), so long titles run clear of it. |
| `player/knight.gd`, `player/knight_shield.gd` | The Knight: its body, sword and shield, the combo, E's charge and the dash (`Knight`); what the raised shield turns away, its gold flash, and where a shield bash lands, with their numbers (`KnightShield`, run 250). |
| `player/sword_glint.gd` | Now and then, while the Knight stands still, its sword catches the light: a small four-pointed star swells and fades at the blade's tip (run 268: `EVERY_MIN`, `EVERY_MAX`, `TIME`, `SIZE`, `GLOW`; the tip is found as the arc finds it, `SwordTrail.blade_ends`). Not while swinging, blocking, dashing or moving. |
| `player/sword_trail.gd` | The arc a Knight's swing leaves: a ribbon from near the hilt to the tip, sampled each frame of the swing, fading over `LIFE`. |
| `creatures/thaw_crystals.gd` | A frozen creature that thaws leaves a few pale ice shards on the ground where it stood, melting away over `LIFE` (run 276: `COUNT`, `SPREAD`, `SIZE`; one MultiMesh; left by `creatures/frost_glint.gd` when the ice goes; none if it falls while frozen). |
| `creatures/creature_prints.gd` | Where the place's row says `creature_prints` (the frozen ruins), skeletons leave footprints in the snow (run 262): fainter than the hero's (`FAINT`), every skeleton's in one shared trail on the level (`COUNT` 64, one draw call; `player/footprints.gd` with its `count` and `faint`), a print every `EVERY` metres walked. |
| `player/step_ripple.gd` | Each step on a wet patch (a puddle, rain or a storm pool) leaves a pale ring of ripples spreading from the feet (run 263: `REACH`, `TIME`, `TINT`; the bursts' ring shader). |
| `player/step_puff.gd` | Where the place's row says `step_puff` (the frozen ruins), each running step kicks up a small puff of snow behind the feet (run 258: `BITS`, `PUFF_LIFE`, `SIZE`, `KICK`, `SHADE`; the rise row's dust colour a shade darker). |
| `player/grass_trail.gd` | Grass stays pressed flat for a moment where the hero walked (run 254): a place every `SPACING` (0.6 m) walked on the ground, the last `POINTS` (4) kept, each springing back over `LIFE` (2 s), handed to `world/model_foliage.gdshader` as the globals `grass_trail_0`..`3`; how flat is `GRASS_PRESS` in `world/forest.gd`. |
| `player/land_ring.gd` | Landing from a jump or a fall raises a pale ring and a low puff of the ground's dust round the feet, wider the harder the landing (run 274: `MIN_FALL`, `HARD_FALL`, `REACH_MIN`, `REACH_MAX`, `TIME`, `BITS`). |
| `player/pad_input.gd` | A gamepad, first slice (run 271): the left stick moves (on the move actions; clicking it runs), the right stick looks (`LOOK_SPEED`, `PITCH_SHARE`, times the Mouse look speed setting), the right trigger casts and the left surge-casts, once per pull (`pad_cast`, `pad_surge`), A B X Y choose seals 1 to 4 (`FACE_SLOTS`). Start pauses, and on the screens of cards (the title, after a wave, the end and pause screens) the d-pad moves between cards and A takes one, B going on from the pause screen (run 278: `OverlayMenus.pad_input`, `pad_choice`). A gamepad rumbles a little when the hero is hurt, a surge goes and a big seal leaves the hand (run 279: `RUMBLE`, `rumble`, from `CameraShake.kick`; scaled by the Screen shake setting, none with it off). The board and settings stay mouse and keys. On the key sheet. |
| `player/hat_sway.gd` | The mage's hat sways as it runs (run 253): it leans back with speed (`LEAN`, 7 degrees at a run) and its tip swings side to side with the stride (`FLUTTER`, `FLUTTER_RATE`), springing upright on stopping (`SPRING`). The model's hat has no bone, so it is taken off the skin and hung from the head on a pivot at its brim (`BRIM_UP`). Not for the Knight. |
| `player/hit_stop.gd` | Hit-stop: a hit of `CameraShake.BIG_HIT` or more holds the world at `SCALE` for `SECONDS` (0.06 s), then puts the time scale back. Off when headless (tests and the simulator count frames). |
| `player/footprints.gd`, `player/footprint.gdshader` | Prints in the dirt where the hero runs (every `PRINT_EVERY` m, left and right) and long scuffs where it dodges, fading over `LIFE`; one MultiMesh (one draw call), at most `MAX`. `STRENGTH` 0 turns them off. |
| `ui/look.gd` | The game's one look for panels (`Look`): the colours, a panel (shadow, fill, edge; gold and thicker under the mouse), a Back button, a key in a gold-ringed disc, the heading size. The title, settings, grimoire, the cards and pause screens, the seal board and the HUD's key sheet and lesson panel (quieter) all draw with it; essences keep their colours in `Seal.COLORS`. |
| `ui/title.gd`, `ui/menu/` | The title screen's layout, its card pictures, and the camera and light on the mage behind it. |
| `ui/settings.gd`, `ui/settings_panel.gd` | The settings: their values and file, and what each row does (`Settings`); the panel's layout and drawing, and the Settings button on the title (`SettingsPanel`, run 215: `PANEL`, `ROW_*`, `BAR_*`, `row_rect`, `bar_rect`, `draw_panel`, `draw_button`). |
| `ui/grimoire.gd` | The grimoire page on the title screen: the fifteen blends, their recipes, which are found. |
| `audio/` | The sounds, the script that makes them, and `sound.gd` that plays them. |
| `spells/explosion.gd`, `spells/burst_frost.gd`, `spells/burst_extras.gd`, `spells/burst_layers.gd`, `spells/fx/` | What a burst looks like (`explosion.gd`: the six signatures, frost's in `burst_frost.gd` (run 155); `burst_extras.gd`: the layers only blends use; `burst_layers.gd`: the tables and shared layers): flash, shock ring, sparks, smoke, and one signature effect per essence (`_embers`, `_plume`, `_shockwave`, `_downpour`, `_pull` and `_flurry` are extra layers a blend can use). A blend with a `BLEND_LOOKS` row is drawn as its own thing from those signatures in its own colours (steam a white cloud with a rising plume, firestorm a fire whirl flinging embers, magma a dark-crusted molten ball with glowing clods, rupture lilac ice tearing out with a double shockwave (`_shockwave`), plasma pink lightning onto a white-hot core, thunderclap one great stroke and a wide shockwave, ice a dense crown of upright crystals, rain a downpour over the area (`_downpour`), storm pool a splash with blue arcs crackling across it, mud a brown sludge splash with wet clods, blizzard a white whirl with snow whirling round it, rising and spreading (`_flurry`, `FLURRY_TIME`), and drifting down, hail ice stones pelting down (`_downpour` takes `fall`, `stretch`, `size`, `spread`) with cold rings, glacier a tall tower of deep-blue ice (`_frost` takes `tall`, `stand`), boulder big rocks (`_earth` takes `chunk`) and a dust ring, lodestone glowing stones dragged in to the middle (`_pull`) over violet arcs). All fifteen blends have a row; one without would show both of its essences' at `BLEND_STRENGTH`. Frost's spikes rise only where the burst meets the ground (within `FROST_REACH_DOWN` of its reach below it); a frost burst in the air (a bolt hitting high, a floating wraith) throws shards of ice out every way and a thin cold cloud instead (`_frost_in_air`, `AIR_SHARDS`, `AIR_SHARD_SPEED`), so ice, rupture and glacier follow it too. Per-essence light flare (`FLARES`) and lingering ground mark (`MARKS`: fire scorch, frost rime, water soaked ground with a darker tide line at its edge and splashes past it (`WET_` numbers at the top of the shader), wind grass swept in a spiral, lightning a branching burnt scar, earth cracked churned ground; `fx/ground_mark.gdshader`) are one table row each. Eleven blends have a mark row of their own, used before their essences' (steam and mud wet ground, magma and lodestone cracks that glow, firestorm, blizzard and thunderclap swept spirals, plasma a pink scar, rupture lilac cracks, storm pool a charged sheen, glacier rime); ice, rain, hail and boulder use their first essence's. The shaders in `spells/fx/`: `fireball.gdshader`, `ring.gdshader`, `whirl.gdshader` (and `whirl_solid.gdshader`, the same drawn as colour, for firestorm), `ground_mark.gdshader`. |
| `spells/bolt.gd`, `ward.gd`, `seal_flash.gd`, `fuse.gd`, `shards.gd` | A bolt in flight (head, glow, tail and trail in its essence's colour, drawn as colour so it reads in daylight: `DAYLIGHT_GLOW`, `TAIL_ALPHA`, `LIGHT_ENERGY`), a ward on the ground, the seal glowing as it is cast, the Delay mark's closing ring, the Shatter mark's shards. Shatter's shards: `DARK_SHARE` of them dark (`DARK`) so pale ones read against the burst. Its head has a near-white core drawn over its glow (`CORE_HOT`); its tail (`TAIL_LENGTH`, `TAIL_WIDTH`) fades out behind. A bolt carrying lightning crackles as it flies (run 214, `spells/bolt_sparks.gd`: tiny blue-white streaks thrown out and left behind, `CRACKLE`, `AMOUNT`, `LIFE`, `SPEED`; the caster sets the bolt's `element`). `loop/bolt_shot.gd ... side` pictures a bolt from beside its path (`clear` takes the skeletons away first). |
| `creatures/hex.gd`, `props/crate.gd` | The hexer skeleton's slow bolt; a loose crate that comes back if thrown off the world. |
| `player/player.gd` | The mage: its state each frame (moving is `player/mage_move.gd`, the camera `player/mage_camera.gd`), the cast's state and its tuning numbers, being hurt. Starting a cast, the ring's view of it and it running on are `player/mage_cast.gd`; its beats `player/mage_beats.gd`; the dodge `player/mage_dodge.gd`. |
| `player/cast_change.gd` | What a key pressed on a beat does to the spell being cast (more bolts, bigger, an essence, on yourself). |
| `player/mage_anim.gd` | The mage's animations: which one plays, the casting-while-walking copies, the model's setup. |
| `player/player_keys.gd` | Every key, made in code; what each does in play (`handle`, run 235: mouse look, casting or swinging, the shield, beats, the board, seal slots); and what the keys about the game rather than the mage do (`game_key`: mana, menu, lessons, training yard, sound, full screen). |
| `ui/ring_bursts.gd` | What the casting ring does when a beat lands: the gem bursts (green, a perfect gold and bigger), and a flawless cast sends two gold rings out (`LIFE`, `REACH`, `PERFECT_SCALE`, `TWICE_LIFE`, `TWICE_GAP`, `TWICE_REACH`). Drawn by `ui/hud.gd`. |
| `characters/rim_light.gd` | A rim of light on the mage's and the skeletons' edges, so they stand out from the trees: the materials' own rim (`RIM`, `RIM_TINT`), switched on once in the shared materials; no extra pass. |
| `creatures/skeleton.gd`, `creatures/skeleton_kinds.gd` (the kinds table, `KINDS`: a row per kind, its numbers and quirks), `creatures/eye_glow.gd` (each kind's eye colour and glow), `creatures/skeleton_look.gd` (how a skeleton looks: its kind's model, tint, rim light, effects and shield, the jolt of a hit (`KNOCK_*`), the floating hit numbers (`NUMBER_*`) and the bones it comes apart into), `creatures/skeleton_attack.gd` (when and how each kind attacks: the wind-up, a burster's blink, the Bone King's warning ring, drawn by `creatures/slam_ring.gdshader`, the attack landing), `ui/hud.gd`, `ui/hud_boss.gd` (a boss rising: the screen's edges darken a moment, `TIME`, `STRENGTH`, with a low horn, `KingEvents.HORN_DB`), `ui/hud_cleared.gd` (a wave cleared: a soft gold band behind the words, a brighter stripe sweeping across it and a gold line opening out under them, `TIME`, `BAND_ALPHA`, `SWEEP_ALPHA`), `ui/hud_health.gd` (run 245: the mage's health bar and its draining pale stretch, `HEALTH_*`, and a boss's bar across the top, `BOSS_NAME`), `ui/hud_kinds.gd` (run 232: under the wave counter while a wave is fought, the awkward kinds standing, each a dot in its eye colour, its name and how many, most first, at most `MOST`; plain skeletons, splitlings and bosses left out; a kind that just arrived blinks gold with a ring spreading from its dot for `FLASH_TIME`, run 277), `ui/hud_danger.gd` (low health in a wave run: at `AT` (2) health or less the screen's edges pulse a dim red, `STRENGTH`, `PULSE`, `WIDTH`), `ui/hud_keys.gd` (the K hint and the key sheet: `SHEET`, one row per line with the input actions it covers; since run 234 it shows only the hero you play: `rows`, `MAGE_ONLY`, Knight rows marked `Knight: `), `ui/hud_lesson.gd` (the lesson panel, top right in the sandbox: `LESSON_*`, its pass flare), `ui/hud_slots.gd` (the seal slots, bottom left: each seal, its number and cost, red while short (`SHORT`), the flare after a change (`SLOT_SWITCH_TIME`), the gold glow when one is written (`SEALED_TIME`), and the note beside them near a seal fragment), `ui/hud_ring.gd` (the casting ring round the crosshair: its gems, the words by a missed gem, the cast's name and the two key lines under it, `RING_*`, `GEM_*`) | Targets, HUD. HUD text has a dark outline (`OUTLINE_SIZE`, `OUTLINE_ALPHA`); the K hint and the spoken lines sit on dark rounded backings (`BACKING`, `BACKING_PAD`); a spoken line sits `MESSAGE_AT` (75%) of the way down, under the casting ring's key lines. The HUD records each part it draws (`parts`) so a test can check none overlap. Seal slots (`ICON` 64 px) show their cost, red with the seal dimmed while there is not enough mana (`SHORT`), and the chosen one flares for `SLOT_SWITCH_TIME` after a change. The casting ring (`ui/hud_ring.gd`) lies on a soft dark band (`RING_SHADE`, `RING_SHADE_WIDTH`) so it reads over the mage's hat; its gems: `GEM_SIZE`; the next one swells (`GEM_SWELL`, within `GEM_NEAR` of its beat) and glows (`GEM_HALO`); later ones are quieter (`GEM_LATER`). In wave runs the health bar has a notch per point, flashes when hit, and shows what a hit took as a pale stretch that drains away (`HEALTH_LOST`, `HEALTH_HOLD`, `HEALTH_DRAIN` in `ui/hud_health.gd`); the Bone King's bar is on a gold-edged panel. Going round what it walks into is `creatures/skeleton_detour.gd` (`SkeletonDetour`), and a burster's blowing up is `SkeletonAttack.burst` (run 265). A big felling hit throws the bones further, away from the hero (run 269: `felling_blow`; `FLING_PER_HIT`, `FLING_MOST`, `fling_for` in `creatures/bone_burst.gd`). As an attack winds up its eyes brighten, brightest as it lands (run 273: `EyeGlow.flare`, `FLARE_ADD`, `FLARE_BACK`). |
| `characters/` | KayKit models (CC0, Kay Lousberg): the mage and four skeletons (Minion, Mage, Rogue, Warrior). |
| `nature/` | Forest scenery: trees, bushes, grass and rocks from KayKit's Forest Nature Pack; the camp and old stones from Kenney's Nature Kit. Both CC0 (free for anything). `world/forest.gd` and `world/forest_props.gd` list which models are used. |

Players draw seals; the engine runs spell trees. `seal.gd` is the only place
that converts one into the other.

To change a blend: its entry in `INFO` and its branch in `infuse()`, both in
`world/elements.gd`. To add a kind of ground patch: one row in `KINDS` in
`world/zone.gd`.

## Not built yet

Music. Ink or gems as a limited supply, backlash, per-world laws. The mage is
not affected by their own spells, puddles, ice or statuses, only by blows and
shoves. A pause menu. What is planned is in
`loop/BACKLOG.md`.

## Tests

Headless checks, run from the project folder (they print PASS/FAIL lines):

```
godot --headless --path . -s tests/test_ink.gd      # ink reading, on simulated strokes
godot --headless --path . -s tests/test_player.gd   # casting, reactions, all 15 blends, chains, the board, lessons, saving
godot --headless --path . -s tests/test_forest.gd   # the forest level builds and spells work on slopes
godot --headless --path . -s tests/test_waves.gd    # the wave run: menu, health, attacks, skeleton kinds, scrolls, boons
godot --headless --path . -s tests/test_king.gd     # the Bone King's rise and fall: a gold column, burst and words where it comes up and where it falls
godot --headless --path . -s tests/test_ring_bursts.gd   # the casting ring's bursts: a hit bursts once, perfect gold, flawless rings once
godot --headless --path . -s tests/test_hud.gd      # the HUD: no control text by default, K key sheet true and fits at 960x540, hidden under the cards and end screens
godot --headless --path . -s tests/test_atmosphere.gd # the forest's sky and air: static sky, fog matches the horizon, tonemap, grade
godot --headless --path . -s tests/test_hand_glow.gd   # the casting glow: hidden, then in the cast's colour, growing, gone after
godot --headless --path . -s tests/test_aura.gd        # the Aura stamp: boons by essence, a blend gives both, it wears off
godot --headless --path . -s tests/test_fragment.gd    # seal fragments: dropped, its column of light, the HUD's preview, a mark added (or a blend), mana when full, fade
godot --headless --path . -s tests/test_tally.gd       # the end of a run: felled, cast and blends counted, a new best, Enter goes again
godot --headless --path . -s tests/test_pause.gd       # the pause screen: when letting go of the mouse pauses, go on, settings and back, Esc; a wave run's run so far
godot --headless --path . -s tests/test_return.gd      # the Return stamp: a smaller burst a few steps in front of the mage after the first
godot --headless --path . -s tests/test_grow.gd        # the Grow stamp: a burst wider the further its bolt flew, up to grow_most
godot --headless --path . -s tests/test_title_flare.gd # the Waves card flares once after a new best of the hero played
godot --headless --path . -s tests/test_records.gd     # the best wave (overall and each hero's) is kept in its own file, read back, never lowered; the Waves card's line
godot --headless --path . -s tests/test_scatter.gd     # the Scatter stamp: a burst, then five smaller ones in a ring round it
godot --headless --path . -s tests/test_mirror.gd      # the Mirror stamp: the whole seal again at once, straight behind
godot --headless --path . -s tests/test_comet.gd       # the Comet stamp: an arc over a wall, landing on the spot
godot --headless --path . -s tests/test_siphon.gd      # the Siphon stamp: a kill gives mana back, once
godot --headless --path . -s tests/test_yard.gd        # the training yard: the forest's sky and light, a ring of trees, stone blocks
godot --headless --path . -s tests/test_warm_up.gd     # the shader warm-up under the title: every burst and patch once, then cleared
godot --headless --path . -s tests/test_power.gd       # bigger bursts hit harder: 1, 1.5, 2, 3 times by size
godot --headless --path . -s tests/test_rig_anims.gd   # the newer minion and the shared animations under the game's names
godot --headless --path . -s tests/test_seal_numbers.gd # the board's numbers line: damage by size, effects, patches, reach
godot --headless --path . -s tests/test_seal_map.gd     # the board's map: the stamps drawn, and every seal fitted inside it
godot --headless --path . -s tests/test_colossus.gd    # the wave 10 boss: slam and sweep in turn, its own name
godot --headless --path . -s tests/test_knight_lessons.gd   # the Knight's own lessons: shown instead of the seal lessons, passed by doing each
godot --headless --path . -s tests/test_grass_trail.gd  # grass pressed where the hero walked: spacing, how many, springing back, none in the air; only grass
godot --headless --path . -s tests/test_head_turn.gd    # the title's head turn: toward the mouse, within TURN and TILT, easing; none in play
godot --headless --path . -s tests/test_step_puff.gd    # snow puffs from running steps: only in the ruins, only running, behind the feet, gone after their life
godot --headless --path . -s tests/test_creature_prints.gd  # skeletons' prints in snow: only in the ruins, one shared fainter trail, one per EVERY metres walked
godot --headless --path . -s tests/test_step_ripple.gd  # ripples from steps in water: only on wet patches, at the feet, gone after TIME
godot --headless --path . -s tests/test_boss_nudge.gd   # the camera turns part way toward a rising boss: eased, capped, adds to the mouse, none with shake off
godot --headless --path . -s tests/test_sword_glint.gd  # the Knight's sword glints at its tip while it stands still; not behind the shield; none for the Mage
godot --headless --path . -s tests/test_bone_fling.gd   # a big felling hit throws the bones further, away from the hero, up to FLING_MOST
godot --headless --path . -s tests/test_pad.gd         # the gamepad: sticks on the actions, walking, looking, slots, a trigger casting
godot --headless --path . -s tests/test_eye_flare.gd   # a skeleton's eyes flare as its attack winds up, then settle
godot --headless --path . -s tests/test_land_ring.gd   # a landing raises a ring of dust: none when soft, wider when hard, gone soon after
godot --headless --path . -s tests/test_thaw_crystals.gd  # a thaw leaves ice crystals where it stood, melting away; none for one felled while frozen
godot --headless --path . -s tests/test_hat_sway.gd    # the mage's hat: hung from the head where the skin had it, leaning back and swinging while running, upright standing; none for the Knight
godot --headless --path . -s tests/test_knight.gd      # the Knight: its body, sword and shield, the sword's combo hitting in front, the shield blocking from in front, E charging the sword, the dash
godot --headless --path . -s tests/test_hud_pointer.gd # the arrow to an off-screen fragment: none in view, at the edge it lies past, behind too
godot --headless --path . -s tests/test_hud_kinds.gd   # the kinds row under the wave counter: counted, most first, plain ones left out
godot --headless --path . -s tests/test_new_tags.gd    # a word learned in a run is "new" on the board until a seal uses it
godot --headless --path . -s tests/test_burrower.gd    # burrowers from wave 7; far off they go under, a ring warns, they come up beside the mage
godot --headless --path . -s tests/test_splitter.gd    # splitters from wave 6; two splitlings climb out when one falls; they do not split
godot --headless --path . -s tests/test_boulder_trail.gd # a rolling boulder trails dust and stones at its foot, in the place's colours
godot --headless --path . -s tests/test_bolt_sparks.gd # a lightning bolt crackles as it flies; fire and frost do not
godot --headless --path . -s tests/test_self_harm.gd  # the hero immune to their own magic by default; turned up, harmful bursts and patches hurt them, water never
godot --headless --path . -s tests/test_shield_bash.gd # the Knight's shield bash: stuns what is in front, not behind, the shield back up after it, a rest between bashes
godot --headless --path . -s tests/test_hit_colour.gd  # a hit flashes, and flings bits, in the colour of what hit it
godot --headless --path . -s tests/test_flashes.gd     # the Bright flashes setting tones down hit flashes and lights
godot --headless --path . -s tests/test_contact_shadow.gd   # the blob under the mage and skeletons: at the feet, and on the ground below a jump
godot --headless --path . -s tests/test_pull.gd        # the Pull stamp: near creatures dragged in, a ring, then the burst; far ones left alone
godot --headless --path . -s tests/test_shatter.gd     # the Shatter stamp: smaller copies, how deep, a kill bursts again where it fell, a late fall does not
godot --headless --path . -s tests/test_delay.gd       # the Delay stamp: a fuse ring, the burst a beat later where the mage stood; six stamp buttons fit
godot --headless --path . -s tests/test_screens.gd  # the HUD (sandbox and waves), cards, end of run, pause, title and settings: all on screen, no two parts crossing, at 1280x720 and 960x540
# (tests/window.gd sizes the headless window for the layout tests: it starts at 100x100, a 1280x1280 canvas)
godot --headless --path . -s tests/test_board_layout.gd # the board: no text cut off (lessons, stamps, examples, locked pieces), columns fit
godot --headless --path . -s tests/test_seal_pieces.gd # pieces mode's rules: limits, toggles, fan of lines out, pieces and ink say the same
godot --headless --path . -s tests/test_bursts.gd   # burst looks: every essence's and blend's mark lies on the ground, outlive the burst, are capped; light flares
godot --headless --path . -s tests/test_hits.gd     # hits: the flash (and a state's tint coming back), the jolt, the fall into bones that settle and clear
godot --headless --path . -s tests/test_title.gd    # the title screen: the mage framed on the ground in the right half, HUD hidden, cards and text fit
godot --headless --path . -s tests/test_settings.gd # settings: opened by click or S, rows fit, keys and mouse change values in range, sound on/off and M are one switch, kept between sessions, old mute note carried over
godot --headless --path . -s tests/test_grimoire.gd # the grimoire: a tile per blend with its recipe, found or not, lines, G / Esc / Back
godot --headless --path . -s tests/test_reactions.gd # the reactions table: real kinds, listed once, kept in wave runs only, old files read
godot --headless --path . -s tests/test_cast_change.gd # what a beat does to a spell, without a mage; the key and animation tables
godot --headless --path . -s tests/test_fuzz.gd     # hundreds of random scribbles and random seals; takes several minutes
```

Pictures (under xvfb; see the top of each script): `loop/shot.sh` (any screen at set
times, with keys, mouse moves, bursts, casts and fragments), `loop/bolt_shot.gd` (bolts just after they
leave the staff), `loop/fall_shot.gd` (skeletons falling), `loop/king_shot.gd` (the Bone King rising and falling), `loop/clear_shot.gd` (the end of a wave), `loop/kind_shot.gd` (any kind of skeleton up close), `loop/crowd_shot.gd` (a line-up of kinds at fighting distance, then twice as far), `loop/ring_shot.gd` (the casting
ring as the bright point nears each beat, and just after it is hit dead on; a third argument is a spoken line said as the cast starts). `loop/test.sh` and `loop/shot.sh` first import the project again if a script naming a class has changed (`loop/import_if_needed.sh`): a new `class_name` is unknown until then.

**Wave simulator.** `godot --headless --path . -s loop/sim_waves.gd -- loadout=start|strong waves=15 seed=1` plays a wave run with a bot (it aims the camera at the nearest skeleton, casts slot 1, shoves with slot 2 when one is close, backs away inside 6 m, takes the first card or, with `start`, a boon) and prints each wave's kinds, time to clear, health lost and casts. No beats and no board, so it is a weak player: use it to compare before and after a balance change, not as the difficulty itself.

## Rebuilding the playable versions

The web build's page is `web/shell.html` (the Web preset's custom HTML shell): the game's own loading screen, with the name, a seal that fills as the files load, and tips (`TIPS`, `TIP_SECONDS`; keep them true). The boot screen after it is dark with no logo (`application/boot_splash` in `project.godot`). `python3 loop/web_loading_shot.py` pictures the page while it loads, served slowly.

```
godot --headless --path . --export-release "Windows" "build/windows/Little Big Wizard.exe"
godot --headless --path . --export-release "Web" export/web/index.html
```

## Tuning

Select the Player node: movement and cast timing. `Player/Spellbook`: starting
mana. `Player/SpellCaster`: timings and ranges. Rune costs and burst sizes are
in `runes.gd`; forces, damage and durations are constants at the top of
`world/elements.gd`, `creatures/status.gd` and `world/zone.gd`.
