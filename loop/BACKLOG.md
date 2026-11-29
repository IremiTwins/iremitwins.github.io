# Backlog

Take the top item of **Now**; the loop works through them one after another without
stopping (LOOP.md). When Now is empty, move the next six items up from
**Next**, keeping to the balance rule in `LOOP.md` (of any three in a row, at most one
is new content). Tags: `ui` `looks` `feel` `content` `fix` `health`. An item is one
run; split anything bigger. Add what you notice to Next, and keep Next at ten or more
items by adding new ideas (LOOP.md, step 4.4); do not reorder Now except for
Nika's playtest notes and breakage, which go first.

Written 2026-11-28 from: the hub note's open list, feedback from Nika, Gio and Kiger,
and pictures of the game as it stood (HUD, board, menu at 1280x720 and 960x540).

## Now

- `health` Health run (run 30): full tests and fuzz; shrink the largest file; README up to date; pictures of every screen; add what looks wrong to Next.
- `looks` Bolts in flight: a glowing head, a short trail and a light, each in the essence's colour (look at `spells/bolt.gd` first: keep it to one particle node and one light).
- `ui` Lessons: while a lesson wants a piece, give that piece (essence row, behaviour row or stamp button) a soft pulsing outline on the board, so "click Delay" points at Delay. (Part of the calmer-lessons item.)
- `feel` Screen shake as one named constant (a scale on every shake, default small) and a tiny shake when a big hit lands. Left out of run 6; `player/player.gd` was split in run 10 (now about 600 lines), so the shake could move to its own small file with the camera.

## Next

- `health` `loop/shot.sh` grabs the last drawn frame, and under xvfb the game runs at a few frames a second, so a cast (about 1 s) finishes in two or three frames and is rarely pictured. Add `slow=<factor>` (Engine.time_scale) so casts and bursts can be pictured mid-way.

### Looks
- `looks` Shatter shards in pale colours (lightning yellow, frost white) are lost among the burst's own sparks; give the shards a dark edge or a contrasting core, and picture a fire Shatter seal (add an example with fire) to compare.
- `looks` A blend shows only its first essence's mark (steam = fire's scorch). Give the fifteen blends a mark of their own where it reads better (steam: a wet, steaming patch; magma: glowing cracks), as `MARKS` rows keyed by blend, looked up before the essences.
- `looks` The water burst's wet ring is subtle on the sunlit olive ground: picture it on grass and in shade, and in the 960x540 frame; darken or widen it only if it does not read there.
- `ui` Title screen: cards rise and turn gold under the mouse, but `loop/shot.sh` cannot move the mouse, so the hover has never been pictured. Add `mouse=<seconds>:<x>:<y>` to `loop/shot.gd` and picture it.
- `looks` The fifteen blends: each should read as its own thing, not two effects at once. Three per run.
- `looks` Ember, frost and burster skeletons are the plain model tinted. Give each a distinct look (models from the KayKit Skeletons pack already in `characters/`, plus glow, particles, props).
- `looks` Ground patches (puddle, ice, flames, steam, magma, mud, blizzard): proper shaders with soft edges instead of flat discs.
- `looks` Life in the forest: fireflies or pollen in the air, light shafts, a few landmarks in the clearing (ruin, campfire, standing stones) so places are recognisable.
- `looks` Clouds that drift: the sky is still on purpose (a static sky is baked into the lighting once). Try a slow drift on a separate cloud layer only if it costs nothing in the browser.
- `looks` Lighting: warmer sun, softer shadow edges, rim light on characters so they read against the trees.
- `looks` The Bone King's entrance, slam warning ring and death, made into an event.
- `looks` The casting ring and beats: clearer gems, a satisfying burst on a perfect, a visible "cast twice" moment.
- `looks` A fallen skeleton's bones are plain sticks and a ball; let the brute's helmet, the hexer's hat and the stalker's hood drop among them (the props are separate meshes in the KayKit models).
- `looks` A loading page for the web build (custom HTML shell: name, progress bar, a tip) instead of Godot's default.

- `looks` Fire's tongues of flame mostly stay inside the ball at normal distance; make them reach past it (longer, faster) or drop them.
- `fix` Ground patches (`world/zone.gd`) sit 0.04 to 0.06 m above the ground; the burst marks at that height were hidden by depth precision a few metres away and needed a lift towards the camera (`lift` in `spells/fx/ground_mark.gdshader`). Picture the patches at 10 m and give them the same lift if they flicker or vanish.

### UI and UX
- `health` A layout test for the HUD's lesson panel caught run 16's clipped line only by eye: extend `clipped`-style recording (as the board has) to `ui/hud.gd`'s `_text` so every HUD string that overflows its box is caught.
- `looks` The Fuse example's bolt lands far off (the gaze reaches 40 m), so its ring is small on screen; picture a delayed seal at 8 to 10 m and thicken `RING_WIDTH` in `spells/fuse.gd` if it does not read.
- `ui` Settings: the volume bar does not change when Sound is off. Dim the volume row while the sound is off so the panel shows why nothing plays.
- `ui` Wave HUD: health as hearts or a proper bar, wave number and count left, boss bar styling, a clear "wave cleared" beat.
- `ui` Cards between waves: art per card, what it does in one line, keyboard and mouse both obvious.
- `ui` End of run screen: wave reached, best, kills by element, blends used, one button to go again.
- `ui` Board: hover tooltips on every piece, live cost with what it would cost one size up, a clear "sealed" confirmation, drag feedback.
- `ui` Board: the "what it will do" preview should play the spell in miniature, not show a static diagram.
- `ui` A grimoire: the fifteen blends and the reactions found so far, shown as a page that fills in ("Blends found: 0 of 15" deserves a home).
- `ui` Lessons: a calmer panel, a pointer at the thing to click, a small celebration on each pass.
- `ui` Seal slots on the HUD: bigger, with cost and a ready state; mouse wheel change shown clearly.
- `ui` One visual style for every panel: a shared theme resource (fonts, panel style, colours per essence) replacing per-screen styling.
- `ui` Settings: rebind keys; colour-blind friendly essence shapes; UI scale; reduce shake and flashes.
- `ui` First minute in Waves: a three-line intro the first time, never again.
- `ui` The cast-ring key line under the crosshair is long and small (12px, 90 characters); shorten it or split it in two now that K has the full list.
- `ui` Gamepad support for moving, casting and the menus (board can stay mouse only).

### Feel and balance
- `feel` Camera: smoother follow, no clipping into trees, a slight pull back when running, a kick on big casts.
- `health` A headless wave simulator (`tests/sim_waves.gd`): scripted seals against waves 1 to 15, printing a table of time to clear and health lost. Balance is untuned; this gives numbers to tune by.
- `feel` Tune wave sizes, costs and Surge fill from the simulator's table. One pass, then leave it for Nika.
- `feel` The board pauses the fight in wave mode. Try slow motion instead behind a constant; default stays pause until Nika says.
- `feel` The mage is immune to their own spells and ground patches. Add self-effects behind a constant, default off, and list it for Nika's judgment.
- `feel` Shader and effect warm-up at load so the first cast of each kind does not hitch in the browser.

### Content
- `content` More behaviour marks (Nika asked for non-elemental ones): next candidate grow-over-distance (a bolt's burst is bigger the further it flew). Nine stamps now (delay 14, shatter 19, pull 24, return 28); a tenth fits the two rows of five. Past ten, plan a third row or a scrolling row first.
- `content` Buffs on yourself (Gio): a seal with no line out and a new mark gives the mage a timed boon of that essence.
- `content` Dual cast (Kiger): hold two slots and release both.
- `content` Seal pickups in waves (Gio): a dropped fragment that adds a mark to a seal for the run.
- `content` A second arena (frozen ruins or a cavern), chosen from the menu, built in code like the forest.
- `content` Two more foes with their own models: a shielded one that must be flanked or shoved, a flyer that only bolts reach.
- `content` A second boss on wave 10.
- `content` Between runs: something kept (best wave, blends found, a cosmetic for the mage).
- `content` Music: a calm loop and a fight loop made by `audio/make_sounds.py`. Needs Nika's ears; ship quiet by default.
- `content` Knight / melee class (Gio). Large: write a one-page design in `loop/` first, as its own run, and list it for Nika's judgment before building.

### Health
- `health` `spells/explosion.gd` is 512 lines: split the six signatures from the shared layers before it passes 600.
- `health` `sigil/inscription.gd` is 617 lines after run 25 (largest game file; `player/player.gd` 598 next): seams left are the ink stamp toggle (`_toggle_stamp_ink`, could live with `sigil/stamp_row.gd`) and the pieces-mode mouse (`_pieces_mouse`, `_turn_grabbed`).
- `health` Forest scenery as MultiMesh where it is not already, to cut draw calls (baseline 815 in the standard forest picture).
- `health` Tests for the HUD and overlay screens: every screen builds and nothing overlaps at 960x540. (The board has one now: `tests/test_board_layout.gd`; the cards, end-of-run and lesson panels do not.)
- `ui` Board: the left column's "More marks: bigger (up to 4)..." wraps with a lone last word, and the gap above "Blends found" is wide; tidy the left column's spacing.
- `health` `loop/shot.sh keys=4.0:W:2.5` does not move the mage (before and after run 10 alike; presses like Q, K, F work), so casting on the move has never been pictured. Find why held movement keys do nothing there.
- `health` Under load (tests running beside it) `loop/shot.sh` drops key presses at 2.5 s; 4.0 s was safe. Say so at the top of `loop/shot.gd`.
- `ui` Board: in a wave run the six "scroll not found" rows dominate the right column. Consider one line ("Find scrolls in waves to unlock these") over a dimmed block instead.

## Blocked

(none)

## Done

- Run 29: `ui` Pause screen. Letting go of the mouse in play (Esc, or the browser taking the pointer back) pauses: go on (1 or Esc), settings (2, the same panel; Back returns to the pause screen), menu (3). The rule for when it pauses is one function (`should_pause` in `ui/overlay.gd`: only when the game held the mouse, no screen or board is up, the world runs). Key sheet and page text say Esc pauses. `loop/shot.sh` `screen=<s>:paused`. (Also the Next items on a pause menu and settings in game; the key sheet from the pause screen is left out: K works in play.) Test `tests/test_pause.gd`.
- Run 28: `content` Return, the ninth stamp. After it lands, the bolt flies back and bursts again, one size smaller, `return_short` (3 m) in front of the mage (new value rune `homeward`; a dart from the landing). Needs a line out (the board says so). Scroll, a U-turn picture, example "Boomerang". The stamp buttons became rows of five and four (name closer to the picture; `StampRow.title_room` is the one rule tests use). Test `tests/test_return.gd`; full tests and fuzz clean (the full run now takes about 16 minutes).
- Run 27: `looks` The mage, first slice: a glow at the staff's gem while casting (`player/hand_glow.gd`): an orb in the spell's colour with a white-hot core, growing and throbbing as the cast fills, a flare as it goes. Drawn over the mage's own hat and body (the camera is behind them; at the hand itself it was hidden). Note for pictures: `loop/shot.sh` grabs the last drawn frame, and under xvfb a cast finishes in two or three frames, so casts are hard to catch; a capture after `RenderingServer.frame_post_draw` in a small script worked. Test `tests/test_hand_glow.gd`.
- Run 26: `ui` Even cards. Every card after a wave says what kind it is under its title ("a new word for your seals" or "a boon for this run"; boons had none), at 15 px; card text 16 px, four lines at most (`KIND_SCROLL`, `KIND_BOON`, `KIND_SIZE`, `CARD_TEXT_SIZE`, `CARD_TEXT_LINES` in `ui/overlay.gd`). (Also the Next item on the cards' small text.) Test: `tests/test_hud.gd` checks every scroll's and boon's words fit a card.
- Run 25: `health` Health run. `sigil/inscription.gd` 636 to 617: finding the line under the mouse and a line's place in the recipe are `InkReader.line_near` and `InkReader.line_index` (pure functions of the marks), with a new test in `tests/test_ink.gd`. Full tests and fuzz clean (654). Every screen pictured (menu, settings, sandbox, waves, board pieces/ink/waves, key sheet, cards, end of run, menu and board at 960x540): nothing new wrong. README file list complete.
- Run 24: `content` Pull, the eighth stamp. Just before it goes off, creatures within `pull_reach` (2.5 times its reach) are dragged in to the middle (`pull_force`), a ring closing in, and it goes off `pull_delay` (0.35 s) later. New rune `pull` (cost 2); a chain-only seal does not pull. Scroll, picture (arrows in to a dot), example "Whirlpool". The stamp buttons became two rows of four, picture beside name (13 px); the reading under the board moved down to make room (`reading_top()` in `sigil/inscription.gd`). Test `tests/test_pull.gd`; full tests and fuzz clean.
- Run 23: `looks` Shatter's look. A shattered kill throws shards in the essence's colour and a short crack of light where it fell, just before its smaller burst (`spells/shards.gd`, constants `COUNT`, `SPEED`, `LIFE`, `FLASH`, `SHARD`). `loop/shot.sh` gains `castat=<s>:<example>[:<n>]` (what a bolt seal does where it lands, on the n-th nearest creature). In pictures the shards are hard to tell from lightning's own glints (pale yellow on a pale scene); listed for Nika's judgment. Test: `tests/test_shatter.gd` checks the shards appear.
- Run 22: `ui` Wave HUD readable. The Health, Mana and Surge labels and the wave counter top right sit on small dark rounded backings (`backed_text`, `label_rect`, `LABEL_PAD`, `BANNER_SIZE` in `ui/hud.gd`); the surge bar moved up 3 px so its label's backing stays on screen. (Also the Next item on the Mana and Surge labels.) Test: `tests/test_hud.gd` 27 to 29.
- Run 21: `looks` Title screen: grass within `CLEAR_NEAR` (3.2 m) of the title camera is hidden while the menu is up (`Title.clear_near`, shrinks those multimesh copies to nothing; picking a mode reloads the level, so play is unchanged). The blade at the bottom right is gone and the mage stands on clear ground. 2.2 m was tried first and missed the blade (it stood 2.8 m off). Headless, multimesh copies keep no positions, so the picture is the check. Draw calls 813.
- Run 20: `health` Health run. `sigil/inscription.gd` 677 to 630 lines: finding the mark nearest a point is now `InkReader.nearest_mark` (it knows the marks' shapes), and the reading under the board (what it will do, cost, notes) moved to `BoardColumns.draw_reading`. Full tests and fuzz clean (626). Every screen pictured (menu, settings, sandbox, waves, board pieces/ink/waves, key sheet, cards, end of run, menu and board at 960x540): nothing new wrong beyond what Next already holds. README updated.
- Run 19: `content` Shatter, the seventh stamp. Whatever the spell kills within `shatter_window` (1 s, `sigil/spell_caster.gd`) bursts again where it fell, one size smaller (`Seal._shrunk`), with no other stamps or chains; the copy shatters again while it can still get smaller (three marks go three deep). New rune `shatter` (cost 2). Scroll, picture (a dot with shards), example "Domino". The fuzz suite caught a chain-only seal giving an empty copy; such a seal does not shatter. Test `tests/test_shatter.gd`; full tests and fuzz clean. Not pictured in action: the Domino bolt lands far off in `loop/shot.sh` pictures (see Next).
- Run 18: `ui` A tenth lesson, "Stamps: when and where": fire, then click Delay in the stamp row (any stamp passes; a mage who had finished the nine gets it). Also fixed run 16's slip: at 13 px the lesson panel's keys line ran past the panel's edge (live for runs 16 and 17); the panel is 400 wide (`LESSON_WIDTH`) and the line shorter (`LESSON_KEYS`). Tests: `tests/test_hud.gd` checks every lesson's title, instructions and the keys line fit; `tests/test_delay.gd` the stamp lesson; the pieces-mode lesson walk in `tests/test_player.gd` clicks stamps.
- Run 17: `looks` Lightning and earth bursts. Lightning leaves a burnt scar branching out from the strike, its lines glowing blue-white for a moment (`MARKS` pattern 4); earth leaves churned soil with cracks running out and clods round the rim (pattern 5). Lightning flares bright and jittery, earth a warm dusty glow (`FLARES`). Every essence now has a mark and a flare. Draw calls 813. Test: `tests/test_bursts.gd` 34 to 44.
- Run 16: `ui` Smallest text raised. Nothing in the UI is drawn below 12 px in the 1280x720 canvas (9 px in the site's frame; was 8): HUD labels 14 (`LABEL_SIZE` in `ui/hud.gd`), slot numbers, surge, the lesson panel's last line and the ring's key line 13; the board's small text 13 (`SMALL` in `sigil/inscription.gd`), found blends 12, map labels 12; the cards' scroll line 14. The board still fits with no text cut off. (Also the Next item on the lesson panel's 11 px line.) Test: `tests/test_hud.gd` 22 to 25 (one scans every UI script for sizes under 12).
- Run 15: `health` Health run. `sigil/inscription.gd` 791 to 677 lines: the side columns (essences, behaviours, their boxes, the PIECES and BEHAVIOURS tables) moved to `sigil/board_columns.gd`, drawn with the board's own text helpers so cut-off text is still caught. Same board pictures before and after. Full tests and fuzz clean (579). Every screen pictured (menu, settings, sandbox, waves, board pieces/ink/waves, key sheet, cards, end of run, menu and waves at 960x540); three things added to Next. README file list complete (every game script named).
- Run 14: `content` Delay, the sixth stamp. A delayed seal waits `wait_delay` (0.8 s, `sigil/spell_caster.gd`) where it would go off, with a fuse ring in the essence's colour closing in on the spot (`spells/fuse.gd`), then goes off; with no line out it goes off where the mage stood ("held" in the caster's env). New rune `wait` (cost 1) and `Runes.find`. Scroll of the Delay for wave runs, hourglass picture, examples Fuse and Ripple mine. The board's stamp row moved to `sigil/stamp_row.gd` (picture over name, buttons narrow to fit; `inscription.gd` 820 to 791 lines). `loop/shot.sh` gains `cast=<s>:<example name>`. The "Everything" example leaves Delay out: with it the reading ran past three lines. Lesson for stamps not added (see Next). Test `tests/test_delay.gd`; full tests and fuzz clean.
- Run 13: `ui` HUD text readable over the bright world (and the Next item on spoken lines, done in the same place). The top-left hint is a small K key cap and "keys" on a dark rounded backing; the mage's spoken lines sit on a soft dark subtitle backing that fades with them; every HUD string's outline is firmer (`OUTLINE_SIZE` 4 to 5, `OUTLINE_ALPHA` 0.6 to 0.75). All in `ui/hud.gd` (`BACKING`, `BACKING_PAD`, `HINT_SIZE`, `MESSAGE_SIZE`). Pictured at 1280x720 and 960x540. Test: `tests/test_hud.gd` 15 to 22 checks.
- Run 12: `looks` Water and wind bursts. Water leaves soaked ground with splash spots thrown past the puddle it lays and a wet sheen that dries first (`MARKS` pattern 2, 1.7 times the reach, so the soak shows round the puddle, which covers the middle); wind leaves grass and dust swept flat in a spiral (pattern 3). Each flares its own light: water a short cool blue, wind a gusty pale green (`FLARES`). Two patterns in `spells/fx/ground_mark.gdshader`. Draw calls 809. Test: `tests/test_bursts.gd` 18 to 34 checks (every pattern drawn, no two essences share one).
- Run 11: `fix` Sound on/off is a setting. Mute (M) was a spellbook note, so a wave run neither read nor kept it. It now lives in `ui/settings.gd` (`Settings.sound`, kept in `user://settings.cfg`), shows as a Sound row (a switch, "M" beside the label) under Volume on the panel, and M in play is the same switch. The first time there is no `sound` in the settings file, an old save's "muted" note is read once (`_old_mute`). The note is gone from the spellbook. Panel one row taller (`PANEL` height 376). Test: `tests/test_settings.gd` 44 to 69 checks.
- Run 10: `health` Health run. `player/player.gd` 860 to about 600 lines, split along three seams: `player/mage_anim.gd` (which animation plays, the casting-while-walking copies, the model setup; the cast speeds are one table, `CAST_SPEED`), `player/cast_change.gd` (what a beat does to the spell, now testable without a mage; `MAX_LIVE_MARKS`, `MAX_LIVE_BOLTS`, `BOLT_SPREAD`) and `player/player_keys.gd` (every key). Nothing a player can see changed: same pictures of a cast before and after, draw calls 809. Full tests and fuzz clean; every screen pictured at 1280x720 and the menu and sandbox at 960x540; README file list brought up to date. Test `tests/test_cast_change.gd`.
- Run 9: `fix` Cards screen overlap. The cards and end-of-run screens now hide the HUD while they are up (as the board does) and show it again on a pick, so the spoken line cannot sit on the cards' hint; one place, `ui/overlay.gd`. (In this run's own pictures the HUD did not show under the dim at all, but with the screen lifted while paused it was there with the line: renderer timing, not a fix.) `loop/shot.sh` gains `say=`. Test: 4 checks in `tests/test_hud.gd`, which fail without the change.
- Run 8: `ui` Settings panel. A Settings button under the title screen's cards (or S) opens a panel in their place: volume (0 to 100%, reaches the sound at once), mouse look speed (0.25x to 3x, scales `mouse_sensitivity`) and full screen; arrow keys or the mouse, bars click and drag; Esc or Back returns. Kept in `user://settings.cfg`, not the spellbook's notes as first planned: a wave run never loads or writes the spellbook, so settings there would have been lost; old saves untouched. Full screen not kept (browsers allow it only after a click). `ui/settings.gd`; title drawing split into backdrop and cards. Test `tests/test_settings.gd` (the camera turn cannot be checked headless: the mouse cannot be captured there).
- Run 7: `ui` Title screen (first slice; settings split out to Now). The game opens on its name and a tagline over a shade on the left, the mage standing in the forest on the right (own camera, set on the ground, idling while the world is paused, a soft warm key light on the face), and two mode cards each with a picture of that mode (`ui/menu/*.jpg`, taken with the new `hud=0` option of `loop/shot.sh`). HUD hidden while it is up. Everything is a constant in `ui/title.gd`. Test `tests/test_title.gd`.
- Run 6: `feel` Hits that land. Damage numbers and health bars were already there; added a red hit flash over any state's tint (`Status.flash()`, `FLASH_COLOR`, `FLASH_TIME`), a jolt back from the mage (looks only, `KNOCK_DISTANCE`), and a fall that comes apart into scattered bones with a dust puff that settle and sink (`creatures/bone_burst.gd`, one MultiMesh). White was tried first and did not read on pale bones. `loop/shot.sh` gains `hit=`. Test `tests/test_hits.gd`.
- Run 5: `health` Health run. Pieces mode's rules (limits, what a click adds or takes out, the line the board says, the same in ink mode) split out of `sigil/inscription.gd` into `sigil/seal_pieces.gd` (927 to 820 lines); the essence and chain messages had two copies, now one. `loop/shot.sh` makes the window the asked `size=` from the start (it gave cropped pictures and lost key presses) and gains `screen=` for the cards and end-of-run screens. Pictures of every screen at 1280x720 and 960x540; two problems added to Next. README brought up to date. Test `tests/test_seal_pieces.gd`.
- Run 4: `looks` Fire and frost bursts. Fireball drawn as flame colour, not added light (was a pale blob in daylight); flame tongues; scorch mark with cooling embers; frost mist, ice chips when the spikes sink, rime mark with glints; per-essence light flare. Shared tables `FLARES` and `MARKS` in `spells/explosion.gd`, mark shader `spells/fx/ground_mark.gdshader`. `loop/shot.sh` gains `fx=` and `side=`. Test `tests/test_bursts.gd`.
- Run 3: `fix` `ui` Board text no longer cut off. Stamp hint and stamp hover texts wrap to two lines; locked pieces say "scroll not found" in place of their description (no overlap with the slot buttons); map 18 px shorter to make room. Every board string with a width is checked (`clipped`). Map split out to `sigil/seal_map.gd` (`inscription.gd` 988 to 927 lines). Test `tests/test_board_layout.gd`.
- Run 2: `looks` Sky and air. Sky shader with soft still clouds and sun glow (`world/sky.gdshader`), fog in the horizon colour, filmic tonemap, cool-shadow/warm-highlight grade; all settings in `world/atmosphere.gd`. Height fog tried and left at 0 (it washed out the near ground). Test `tests/test_atmosphere.gd`.
- Run 1: `ui` Clear the HUD. Control text gone; "K: keys" hint, K key sheet (H was taken by surge cast, so K). Test `tests/test_hud.gd`.
