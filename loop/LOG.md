# Run log

One row per run, newest at the bottom. `live` is yes, no, pending, or
`not live: <reason>`. The `meter` column is no longer filled in (Nika dropped the usage meter, 2026-11-28); write `-`.

Baseline (setup, 2026-11-28): quick suites 311 checks pass (ink 63, player 187,
forest 16, waves 45). Standard forest picture (`bash loop/shot.sh name=forest
mode=sandbox at=3.0`): draw_calls 815, primitives 369,236, objects 1,740.
Web build: index.pck 10.6 MB, index.wasm 38.0 MB.

| run | date (UTC) | item | result | tests | draw_calls | PR | live | meter |
|---|---|---|---|---|---|---|---|---|
| 1 | 2026-11-28 | ui: Clear the HUD (K key sheet) | done | 322 pass (+hud 11) | 809 | #23 | yes | - |
| 2 | 2026-11-28 | looks: Sky and air (cloud sky, horizon fog, filmic, grade) | done | 331 pass (+atmosphere 9) | 809 | #24 | yes | - |
| 3 | 2026-11-28 | fix/ui: Board text cut off (wrap, locked rows, map split) | done | 349 pass (+board_layout 18) | 809 | #25 | yes (deploy confirmed in run 150) | - |
| 4 | 2026-11-28 | looks: Fire and frost bursts (flame-coloured ball, scorch/rime marks, flare, mist, shards) | done | 367 pass (+bursts 18) | 809 | #26 | yes | - |
| 5 | 2026-11-28 | health: Health run (pieces rules split to `sigil/seal_pieces.gd`, inscription.gd 927 to 820; shot.sh size= fixed, screen= added; every screen pictured; README) | done | 384 pass full, fuzz clean (+seal_pieces 18) | 809 | - | no (nothing player-visible) | - |
| 6 | 2026-11-28 | feel: Hits that land (red hit flash, jolt, fall into scattered bones) | done | 405 pass (+hits 21) | 809 | #27 | yes | - |
| 7 | 2026-11-28 | ui: Title screen (name, mage framed in the forest with key light, mode cards with pictures; settings split to next run) | done | 425 pass (+title 20) | 809 | #28 | yes | - |
| 8 | 2026-11-28 | ui: Settings panel (volume, mouse look speed, full screen; own file, holds in wave runs) | done | 469 pass (+settings 44) | 809 | #29 | yes (deploy confirmed in run 9; PC went offline before the report note was updated) | - |
| 9 | 2026-11-28 | fix: Cards screen overlap (cards and end-of-run screens hide the HUD; shot.sh say=) | done | 473 pass (+hud 4) | 809 | #30 | yes | - |
| 10 | 2026-11-28 | health: Health run (`player/player.gd` 860 to 601: animations to `mage_anim.gd`, beat changes to `cast_change.gd`, keys to `player_keys.gd`; every screen pictured; README) | done | 494 pass full, fuzz clean (+cast_change 21) | 809 | - | no (nothing player-visible) | - |
| 11 | 2026-11-28 | fix: Sound on/off moves into Settings (a row on the panel, same switch as M, kept in wave runs; old mute note carried over once) | done | 520 pass (settings 44 to 69) | 809 | #31 | yes (deploy confirmed in run 12) | - |
| 12 | 2026-11-28 | looks: Water and wind bursts (soaked ground with splashes, grass swept in a spiral, own light flares) | done | 536 pass (bursts 18 to 34) | 809 | #32 | yes (deploy confirmed in run 13) | - |
| 13 | 2026-11-28 | ui: Readable HUD text (K hint as a key cap on a backing, spoken lines on a subtitle backing, firmer outline) | done | 543 pass (hud 15 to 22) | 813 | #33 | yes (deploy confirmed in run 14) | - |
| 14 | 2026-11-28 | content: Delay stamp (fuse ring, goes off a beat later where the mage stood; stamp row split to `sigil/stamp_row.gd`; shot.sh cast=) | done | 579 pass full, fuzz clean (+delay 33) | 813 | #34 | yes (deploy confirmed in run 15) | - |
| 15 | 2026-11-28 | health: Health run (`sigil/inscription.gd` 791 to 677: side columns to `sigil/board_columns.gd`; every screen pictured; README file list complete) | done | 579 pass full, fuzz clean | 813 | - | no (nothing player-visible) | - |
| 16 | 2026-11-28 | ui: No UI text below 12 px (HUD labels 14, board small text 13, card line 14; a test holds the floor) | done | 582 pass | 813 | #35 | yes (deploy confirmed in run 17) | - |
| 17 | 2026-11-28 | looks: Lightning and earth bursts (branching burnt scar with a blue glow; cracked, churned ground; own flares) | done | 592 pass (bursts 34 to 44) | 813 | #36 | yes (deploy confirmed in run 18) | - |
| 18 | 2026-11-28 | ui: Tenth lesson teaches the stamp row (Delay); fix: lesson panel's keys line clipped since run 16 | done | 600 pass | 813 | #37 | yes (deploy confirmed in run 19) | - |
| 19 | 2026-11-28 | content: Shatter stamp (kills burst again, smaller, where they fell; cascades) | done | 626 pass full, fuzz clean (+shatter 21) | 813 | #38 | yes (deploy confirmed in run 20) | - |
| 20 | 2026-11-28 | health: Health run (`sigil/inscription.gd` 677 to 630: mark search to `InkReader.nearest_mark`, reading to `BoardColumns.draw_reading`; every screen pictured; README) | done | 626 pass full, fuzz clean | 813 | - | no (nothing player-visible) | - |
| 21 | 2026-11-28 | looks: Title screen clears the grass in front of its camera | done | 627 pass | 813 | #39 | yes (deploy confirmed in run 22) | - |
| 22 | 2026-11-28 | ui: Wave HUD readable (bar labels and wave counter on dark backings) | done | 629 pass | 815 | #40 | yes (deploy confirmed in run 23) | - |
| 23 | 2026-11-28 | looks: Shatter's look (shards and a crack of light where a shattered kill fell); shot.sh castat= | done | 630 pass | 815 | #41 | yes (deploy confirmed in run 24) | - |
| 24 | 2026-11-28 | content: Pull stamp (creatures dragged in before it goes off); stamp buttons in two rows | done | 652 pass full, fuzz clean (+pull 15) | 815 | #42 | yes (deploy confirmed in run 25) | - |
| 25 | 2026-11-28 | health: Health run (`sigil/inscription.gd` 636 to 617: line finding to `InkReader`; every screen pictured; README) | done | 654 pass full, fuzz clean | 815 | - | no (nothing player-visible) | - |
| 26 | 2026-11-28 | ui: Even cards (every card says scroll or boon; larger card text) | done | 656 pass | 815 | #43 | yes (deploy confirmed in run 27) | - |
| 27 | 2026-11-29 | looks: Casting glow at the staff (spell's colour, grows, flares) | done | 663 pass (+hand_glow 7) | 815 | #44 | yes (deploy confirmed in run 28) | - |
| 28 | 2026-11-29 | content: Return stamp (bolt flies back, bursts smaller in front of the mage) | done | 680 pass full, fuzz clean (+return 18) | 815 | #45 | yes (deploy confirmed in run 29) | - |
| 29 | 2026-11-29 | ui: Pause screen when the mouse is let go (go on, settings, menu) | done | 704 pass (+pause 16) | 815 | #46 | yes (deploy confirmed in run 30) | - |
| 30 | 2026-11-29 | health: Health run (`sigil/inscription.gd` 617 to 597: stamp toggling to `InkReader`, one scroll refusal, header and hint to `BoardColumns`; every screen pictured; README) | done | 707 pass full, fuzz clean | 815 | - | no (nothing player-visible beyond the hint centring) | - |
| 31 | 2026-11-29 | looks: Bolts drawn as colour in their essence (no white wash); shot.sh slow=, loop/bolt_shot.gd | done | 710 pass | 815 | #47 | yes (deploy confirmed in run 32) | - |
| 32 | 2026-11-29 | ui: Lessons point at what to click (pulsing outline on wanted pieces) | done | 730 pass | 815 | #48 | yes (deploy confirmed in run 33) | - |
| 33 | 2026-11-29 | feel: Screen shake in one table with a setting; small kick on big hits; one light per cast | done | 744 pass | 815 | #49 | yes (deploy confirmed in run 34) | - |
| 34 | 2026-11-29 | ui: End-of-run tally (felled, cast, blends), new best, Enter goes again | done | 753 pass (+tally 11) | 815 | #50 | yes (deploy confirmed in run 35) | - |
| 35 | 2026-11-29 | health: Health run (`spells/explosion.gd` 524 to 334: tables and shared layers to `spells/burst_layers.gd`; every screen pictured; README) | done | 753 pass full, fuzz clean | 815 | - | no (nothing player-visible) | - |
| 36 | 2026-11-29 | ui: Board left column spaced by content; pause Settings card names every setting | done | 754 pass | 815 | #51 | yes (deploy confirmed in run 37) | - |
| 37 | 2026-11-29 | looks: Headgear falls among a skeleton's bones; loop/fall_shot.gd | done | 758 pass | 815 | #52 | yes (deploy confirmed in run 38) | - |
| 38 | 2026-11-29 | content: Seal fragments in wave runs (Gio) | done | 768 pass (+fragment 10) | 815 | #53 | yes (deploy confirmed in run 39) | - |
| 39 | 2026-11-29 | looks: Shafts of sunlight through the trees (one draw call) | done | 772 pass | 816 | #54 | yes (deploy confirmed in run 40) | - |
| 40 | 2026-11-29 | health: Health run (`player/player.gd` 589 to 564: dodge to `player/mage_dodge.gd`; every screen pictured; README) | done | 772 pass full, fuzz clean | 816 | - | no (nothing player-visible) | - |
| 41 | 2026-11-29 | ui: Volume row dims and says muted while the sound is off; fix: two tests flaky since run 38 | done | 775 pass | 816 | #55 | yes (deploy confirmed in run 42) | - |
| 42 | 2026-11-29 | content: Aura stamp (Gio's buffs: boons by essence, no line out) | done | 807 pass full, fuzz clean (+aura 23) | 816 | #56 | yes (deploy confirmed in run 43) | - |
| 43 | 2026-11-29 | ui: First-run intro in Waves (three lines, longer first pause, never again) | done | 810 pass | 816 | #57 | yes (deploy confirmed in run 44) | - |
| 44 | 2026-11-29 | looks: Ember, frost and burster skeletons look their own | done | 814 pass | 816 | #58 | yes (deploy confirmed in run 45) | - |
| 45 | 2026-11-29 | health + fix: far ground patches lifted so they show; piece lookup to `SealPieces`; every screen pictured; README complete | done | 818 pass full, fuzz clean | 816 | #59 | yes (deploy confirmed in run 150) | - |
| 46 | 2026-11-29 | looks: Blends leave their own ground marks (11 rows; glowing cracks for magma, lodestone, rupture) | done | all quick pass (+bursts 4) | 816 | #60 | yes (deploy confirmed in run 47) | - |
| 47 | 2026-11-29 | ui: Casting ring's key line in two lines on a backing | done | all quick pass (+hud 11) | 816 | #61 | yes (deploy confirmed in run 48) | - |
| 48 | 2026-11-29 | content: Near a fragment, the HUD says which slot it goes into and what that becomes | done | all quick pass (+fragment 7) | 816 | #62 | yes (deploy confirmed in run 49) | - |
| 49 | 2026-11-29 | looks: Beats burst on the casting ring; flawless sends two gold rings | done | all quick pass (+ring_bursts 12) | 816 | #63 | yes (deploy confirmed in run 50) | - |
| 50 | 2026-11-29 | health: Health run (`sigil/inscription.gd` 592 to 479: pieces-mode mouse to `sigil/board_mouse.gd`; every screen pictured; README) | done | 874 pass full, fuzz clean | 816 | - | no (nothing player-visible) | - |
| 51 | 2026-11-29 | ui: Seal slots bigger, with cost, dimmed while short of mana, a flare on change | done | all quick pass (+hud 3) | 816 | #64 | yes (deploy confirmed in run 52) | - |
| 52 | 2026-11-29 | ui: Board reading moved up under the board | dropped: the longest example's description needs five lines at that width (board layout test); reverted, note in Next | quick tests failed with it (board_layout 2) | 816 | - | no | - |
| 53 | 2026-11-29 | looks: Wet ground marks read in sun (tide line, wetter middle, more spatter; water, steam, mud, storm pool) | done | all quick pass (+bursts 2) | 826 | #65 | yes (deploy confirmed in run 54) | - |
| 54 | 2026-11-29 | ui: Board in a wave run says once per column that dimmed pieces are found in waves (no "scroll not found" on every row) | done | all quick pass (+board_layout 2) | 826 | #66 | yes (deploy confirmed in run 55) | - |
| 55 | 2026-11-29 | health: Health run (`player/player.gd` 574 to 502: beats to `player/mage_beats.gd`; every screen pictured; README) | done | 883 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 56 | 2026-11-29 | ui: Stamps in three rows of wider buttons (room for two more); map 34 px shorter | done | all quick pass (+board_layout 4) | 826 | #67 | yes (deploy confirmed in run 57) | - |
| 57 | 2026-11-29 | content: Grow, the eleventh stamp (bigger burst the further the bolt flew) | done | 916 pass full, fuzz clean (+grow 16) | 826 | #68 | yes (deploy confirmed in run 58) | - |
| 58 | 2026-11-29 | looks: Casting ring gems bigger; the next one swells, glows and lights its window | done | all quick pass (+hud 4) | 826 | #69 | yes (deploy confirmed in run 59) | - |
| 59 | 2026-11-29 | ui: Picture script moves the mouse; title hover pictured; cards between waves rise and light up under the mouse | done | all quick pass (+hud 1) | 826 | #70 | yes (deploy confirmed in run 60) | - |
| 60 | 2026-11-29 | health: Health run (`world/forest.gd` 516 to 431: shapes to `world/forest_meshes.gd`; every screen pictured; README) | done | 921 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 61 | 2026-11-29 | looks: Shatter's shards: some dark, the rest full colour, a little bigger | done | all quick pass (+shatter 1) | 826 | #71 | yes (deploy confirmed in run 62) | - |
| 62 | 2026-11-29 | fix: Board reading stays on screen with the biggest seal; map title on top; layout test checks the bottom | done | all quick pass (+board_layout 2) | 826 | #72 | yes (deploy confirmed in run 63) | - |
| 63 | 2026-11-29 | ui: A hit gem has no small label beside it; misses still say why | done | all quick pass (+hud 2) | 826 | #73 | yes (deploy confirmed in run 64) | - |
| 64 | 2026-11-29 | content: Scatter, the twelfth stamp (five smaller bursts in a ring after it lands) | done | 947 pass full, fuzz clean (+scatter 12) | 826 | #74 | yes (deploy confirmed in run 65) | - |
| 65 | 2026-11-29 | health: Health run (`creatures/skeleton.gd` 492 to 403: attacks to `creatures/skeleton_attack.gd`; every screen pictured; README) | done | 947 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 66 | 2026-11-29 | looks: Grow's picture is a widening wedge | done | all quick pass | 826 | #75 | yes (deploy confirmed in run 67) | - |
| 67 | 2026-11-29 | ui: Empty seal slots show a dashed circle; the chosen empty slot says Q draws a seal there | done | all quick pass (+hud 2) | 826 | #76 | yes (deploy confirmed in run 68) | - |
| 68 | 2026-11-29 | ui: Board map marks a Grow seal's burst with outward arrows | done | all quick pass (+grow 1) | 826 | #77 | yes (deploy confirmed in run 70) | - |
| 69 | 2026-11-29 | looks: Wet marks in deep shade and on grass | checked: they read; no change | - | 826 | - | no (nothing changed) | - |
| 70 | 2026-11-29 | health: Health run (`player/player.gd` 502 to 479: game keys to `PlayerKeys.game_key`; every screen pictured; README) | done | 950 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 71 | 2026-11-29 | ui: Calmer lesson panel; a gold flare when a lesson is passed | done | all quick pass (+hud 2) | 826 | #78 | yes (deploy confirmed in run 72) | - |
| 72 | 2026-11-29 | content: The best wave is kept between visits (Waves card, end screen) | done | all quick pass (+records 7) | 826 | #79 | yes (deploy confirmed in run 73) | - |
| 73 | 2026-11-29 | looks: Delay's fuse shows the whole area, and a wider, taller ring | done | all quick pass (+delay 1) | 826 | #80 | yes (deploy confirmed in run 75) | - |
| 74 | 2026-11-29 | health: HUD records clipped text; every lesson checked against its panel | done | all quick pass (+hud 2) | 826 | - | no (nothing player-visible) | - |
| 75 | 2026-11-29 | health: Health run (`sigil/spell_caster.gd` 460 to 403: value runes to `sigil/rune_values.gd`; every screen pictured; README) | done | 962 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 76 | 2026-11-29 | looks: Fire's tongues of flame to reach past the ball | dropped: no tongues show outside the ball even after start at its skin, faster, longer, no shrinking; reverted, marked blocked with what to check first | quick tests not needed (reverted) | 826 | - | no | - |
| 77 | 2026-11-29 | looks: Trail's first burst waits until clear of the mage | done | all quick pass (+player 1) | 826 | #81 | yes (deploy confirmed in run 78) | - |
| 78 | 2026-11-29 | ui: Pictures on the cards between waves (the mark a scroll teaches; a sign for a boon) | done | all quick pass (+hud 1) | 826 | #82 | yes (deploy confirmed in run 79) | - |
| 79 | 2026-11-29 | content: Blends cast in wave runs kept between visits; count on the Waves card | done | all quick pass (+records 3) | 826 | #83 | yes (deploy confirmed in run 80) | - |
| 80 | 2026-11-29 | health: Health run (`ui/hud.gd` 484 to 445: lesson panel to `ui/hud_lesson.gd`; every screen pictured; README) | done | 967 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 81 | 2026-11-29 | looks: Warmer sun, softer shadow edges | done | all quick pass (+atmosphere 1) | 826 | #84 | yes (deploy confirmed in run 150) | - |
| 82 | 2026-11-29 | health/fix: Screens test (HUD, cards, end, pause at both sizes); fixed spoken line over the ring's keys, touching Mana/Surge labels, long card titles under the picture | done | all quick pass (+screens 50) | 826 | #85 | yes (deploy confirmed in run 83) | - |
| 83 | 2026-11-29 | looks: Steam, firestorm and magma each look like their own thing (BLEND_LOOKS rows) | done | all quick pass (+bursts 8) | 826 | #86 | yes (deploy confirmed in run 84) | - |
| 84 | 2026-11-29 | looks: Rupture, plasma and thunderclap each look like their own thing | done | all quick pass (+bursts 4) | 826 | #87 | yes (deploy confirmed in run 85) | - |
| 85 | 2026-11-29 | health: Health run (`sigil/inscription.gd` 480 to 409: ink input to `sigil/board_ink.gd`; every screen pictured; README) | done | 1030 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 86 | 2026-11-29 | looks: Ice, rain and storm pool each look like their own thing | done | all quick pass (+bursts 4) | 826 | #88 | yes (deploy confirmed in run 150) | - |
| 87 | 2026-11-29 | looks: Mud, blizzard and hail each look like their own thing | done | all quick pass (+bursts 5) | 826 | #89 | yes (deploy confirmed in run 88) | - |
| 88 | 2026-11-29 | looks: Glacier, boulder and lodestone each look like their own thing (all fifteen blends done) | done | all quick pass (+bursts 6) | 826 | #90 | yes (deploy confirmed in run 89) | - |
| 89 | 2026-11-29 | ui/health: Title and settings screens in the overlap test; tagline 2 px clear of the name | done | all quick pass (+screens 28) | 826 | - | no (nothing player-visible beyond 2 px) | - |
| 90 | 2026-11-29 | health: Health run (`ui/hud.gd` 476 to 380: casting ring to `ui/hud_ring.gd`; re-import when a class script changes; every screen pictured; README) | done | 1073 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 91 | 2026-11-29 | looks/ui: The web build's own loading page (name, a seal that fills, tips); dark boot screen | done | all quick pass (+web_shell 12) | 826 | #91 | yes (deploy confirmed in run 92) | - |
| 92 | 2026-11-29 | feel: Shader warm-up at load | dropped: no first-burst stall measurable under software rendering (spikes 34-97 ms without, 46-105 ms with, over 350 ms frames), and its hidden world may build other variants; reverted, marked blocked with what to check first | quick tests not needed (reverted) | 826 | - | no | - |
| 93 | 2026-11-29 | ui/content: A grimoire on the title screen: the fifteen blends, their recipes, which are found | done | all quick pass (+grimoire 16, screens 6) | 826 | #92 | yes (deploy confirmed in run 94) | - |
| 94 | 2026-11-29 | looks: Ground patches drawn as soft-edged, living blobs with a look per kind | done | all quick pass (+patches 23) | 826 | #93 | yes (deploy confirmed in run 95) | - |
| 95 | 2026-11-29 | health: Health run (`spells/explosion.gd` 456 to 352: blend-only layers to `spells/burst_extras.gd`; every screen pictured; README) | done | 1130 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 96 | 2026-11-29 | ui: A soft dark band under the casting ring so it reads over the mage's hat | done | all quick pass (+hud 2) | 826 | #94 | yes (deploy confirmed in run 97) | - |
| 97 | 2026-11-29 | looks: The Bone King's rise and fall as events (gold burst, a column of light, words) | done | all quick pass (+king 11) | 826 | #95 | yes (deploy confirmed in run 98) | - |
| 98 | 2026-11-29 | looks: The Bone King's slam warning: a bright edge at its reach, cracks, a fill that reaches the edge as it lands | done | all quick pass (+king 4) | 826 | #96 | yes (deploy confirmed in run 99) | - |
| 99 | 2026-11-29 | ui: The key sheet's F1 line says what S and G do on the title | done | all quick pass (+hud 1) | 826 | #97 | yes (deploy confirmed in run 100) | - |
| 100 | 2026-11-29 | health: Health run (`player/player.gd` 479 to 404: cast timing to `player/mage_cast.gd`; every screen pictured; README) | done | 1148 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 101 | 2026-11-29 | ui/health: Reactions in one table (`ZONE_CHANGES`); wave runs keep the ones they see (grimoire page next) | done | all quick pass (+reactions 10) | 826 | - | no (nothing player-visible yet) | - |
| 102 | 2026-11-29 | ui: The grimoire's reactions page (tabs; reactions found in wave runs); with run 101's recording | done | all quick pass (+grimoire 9, screens 2) | 826 | #98 | yes (deploy confirmed in run 103) | - |
| 103 | 2026-11-29 | looks: A rim of light on the mage and the skeletons (the material's own rim, no extra pass) | done | all quick pass (+rim 3) | 826 | #99 | yes (deploy confirmed in run 104) | - |
| 104 | 2026-11-29 | looks: Bolts judged from the side: a hot core over the glow, a longer tail that fades out | done | all quick pass (+bursts 2) | 826 | #100 | yes (deploy confirmed in run 105) | - |
| 105 | 2026-11-29 | health: Health run (`sigil/ink_reader.gd` 464 to 400: board mark-editing to `sigil/ink_marks.gd`; every screen pictured; README) | done | 1174 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 106 | 2026-11-29 | content: A shield skeleton that blocks spells from the front (from wave 4) | done | all quick pass (+shield 10) | 826 | #101 | yes (deploy confirmed in run 107) | - |
| 107 | 2026-11-29 | ui: The board's reading sits just under the board when it fits in three lines | done | all quick pass (+board_layout 4) | 826 | #102 | yes (deploy confirmed in run 108) | - |
| 108 | 2026-11-29 | feel: The camera stops at tree trunks, widens a little while running, kicks when a big seal leaves | done | all quick pass (+camera 6) | 826 | #103 | yes (deploy confirmed in run 109) | - |
| 109 | 2026-11-29 | content/fix: A floating wraith (from wave 5); late waves no longer crowd out the kinds tried last | done | all quick pass (+wraith 7) | 826 | #104 | yes (deploy confirmed in run 110) | - |
| 110 | 2026-11-29 | health: Health run (`world/elements.gd` 456 to 373: patches and reactions to `world/patches.gd`; every screen pictured; README) | done | 1201 pass full, fuzz clean | 826 | - | no (nothing player-visible) | - |
| 111 | 2026-11-29 | ui: A "wave cleared" moment (big words and a chime) before the cards | done | all quick pass (+waves 1) | 826 | #105 | yes (deploy confirmed in run 112) | - |
| 112 | 2026-11-29 | feel: The camera's height eases after the mage (jumps and landings no longer jolt the view) | done | all quick pass (+camera 3) | 826 | #106 | yes (deploy confirmed in run 113) | - |
| 113 | 2026-11-29 | looks: Clouds that drift | dropped: `sky_rotation` moves the clouds free but takes the sun disk off the real sun; a cloud layer costs a full-sky shader a frame; marked blocked for Nika | quick tests not needed (nothing changed) | 826 | - | no | - |
| 114 | 2026-11-29 | ui: Health bar with notches, a draining pale stretch for a hit and a flash; the Bone King's bar on a gold panel | done | all quick pass (+hud 1) | 826 | #107 | yes (deploy confirmed in run 115) | - |
| 115 | 2026-11-29 | health/fix: Health run (`sigil/seal.gd` 452 to 331: words to `sigil/seal_words.gd`; every screen pictured); the board's reading no longer touches the left column at 960x540 | done | 1208 pass full, fuzz clean (+board_layout 2) | 826 | #108 | yes (deploy confirmed in run 116) | - |
| 116 | 2026-11-29 | ui: The board's cost line says what a click would cost (the hovered piece, or one size bigger) | done | all quick pass (+board_layout 6) | 826 | #109 | yes (deploy confirmed in run 117) | - |
| 117 | 2026-11-29 | health: A headless wave simulator (`loop/sim_waves.gd`); found a skeleton that never comes, stalling a wave | done | quick tests not needed (a tool; nothing in the game changed) | 826 | - | no (nothing player-visible) | - |
| 118 | 2026-11-29 | fix: Skeletons go round trunks and rocks instead of standing against them (a wave could never end) | done | all quick pass (+detour 1) | 826 | #110 | yes (deploy confirmed in run 119) | - |
| 119 | 2026-11-29 | health: `loop/shot.sh` held keys now move the mage at real speed (physics kept up with the clock); SHOT lines say where the mage is | done | quick tests not needed (a tool; nothing in the game changed) | 826 | - | no (nothing player-visible) | - |
| 120 | 2026-11-29 | health: Health run (`world/forest.gd` 432 to 343: campfire and pollen to `world/ambience.gd`; every screen pictured; README) | done | full pass, fuzz clean (38 suites) | 826 | - | no (nothing player-visible) | - |
| 121 | 2026-11-29 | content: Planned marks past twelve (`loop/MARKS_PLAN.md`: fifteen fit three rows at five across; Mirror, Comet, Siphon) | done | quick tests not needed (a plan; nothing changed) | 826 | - | no (nothing player-visible) | - |
| 122 | 2026-11-29 | looks: Skeletons climbing out of the ground throw up earth (clods, dust, a churned patch) | done | all quick pass (+spawn_dirt 5) | 826 | #111 | yes (deploy confirmed in run 123) | - |
| 123 | 2026-11-29 | ui: The slot glows gold when a seal is written; the board's circle glows while a piece is carried | done | all quick pass (+hud 2) | 826 | #112 | yes (deploy confirmed in run 124) | - |
| 124 | 2026-11-29 | content: Mirror, the thirteenth mark: the whole seal cast again at once, straight behind (stamp row now five across) | done | full pass (+mirror 12; board_layout's width rule now checks names fit) | 826 | #113 | yes (deploy confirmed in run 125) | - |
| 125 | 2026-11-29 | health: skeleton.gd 443 to 365 (its look in creatures/skeleton_look.gd); every screen pictured | done | full pass | 826 | - | no (nothing player-visible) | - |
| 126 | 2026-11-30 | looks: A soft contact shadow under the mage and every skeleton (stays on the ground under a jump or a wraith) | done | all quick pass (+contact_shadow 10) | 833 | #114 | yes (deploy confirmed in run 127) | - |
| 127 | 2026-11-30 | content: Comet, the fourteenth mark: the bolt arcs over cover and comes down past shields | done | full pass (+comet 12, shield 1; fuzz slow, to Health) | 833 | #115 | yes (deploy confirmed in run 128) | - |
| 128 | 2026-11-30 | looks: A hit flashes, and flings a few bits, in the colour of what hit it (red when nothing named) | done | all quick pass (+hit_colour 8) | 833 | #116 | yes (deploy confirmed in run 129) | - |
| 129 | 2026-11-30 | ui: A Bright flashes setting (25% to full) for hit flashes, burst and lightning light, shatter and the casting flare | done | all quick pass (+flashes 8) | 833 | #117 | yes (deploy confirmed in run 130) | - |
| 130 | 2026-11-30 | health: hud.gd 440 to 375 (the seal slots in ui/hud_slots.gd); every screen pictured | done | full pass | 833 | - | no (nothing player-visible) | - |
| 131 | 2026-11-30 | content: Siphon, the fifteenth mark: every creature it kills gives 2 mana back, with a blue spark to the mage | done | full pass (+siphon 11) | 833 | #118 | yes (deploy confirmed in run 132) | - |
| 132 | 2026-11-30 | looks: The training yard gets the forest's sky, light and grade, earth turning to grass, stone blocks and a ring of trees | done | all quick pass (+yard 6) | 833 | #119 | yes (deploy confirmed in run 133) | - |
| 133 | 2026-11-30 | bug (Nika): Esc on the board no longer ends full screen (Keyboard Lock); Backspace also cancels | done | all quick pass (+web_shell 1, player 1) | 833 | #120 | yes (deploy confirmed in run 134) | - |
| 134 | 2026-11-30 | bug (Nika): Boulder's burst no longer looks like a stone pillar (no smoke, faint ball) | done | all quick pass (+bursts 2) | 833 | #121 | yes (deploy confirmed in run 135) | - |
| 135 | 2026-11-30 | bug (Nika): every effect warmed up under the title so the first one does not stall; health: board keys split out, every screen pictured | done | full pass (+warm_up 9) | 833 | #122 | yes (deploy confirmed in run 136) | - |
| 136 | 2026-11-30 | content (Nika): Characters plan from the new KayKit packs (newer models, new enemies, a Knight, multiplayer) | done | quick tests not needed (a plan; nothing changed) | 833 | - | no (nothing player-visible) | - |
| 137 | 2026-11-30 | feel (Nika): Bigger seals hit harder: a burst's hits times 1, 1.5, 2, 3 by size | done | all quick pass (+power 9) | 833 | #123 | yes (deploy confirmed in run 138) | - |
| 138 | 2026-11-30 | health (Nika): The plain skeleton moves to the Skeletons 1.1 minion with the shared animations | done | all quick pass (+rig_anims 6) | 833 | - | no (looks the same; published with the last slice) | - |
| 139 | 2026-11-30 | health (Nika): Every skeleton on the Skeletons 1.1 models with shared animations; game data 11.3 to 6.1 MB | done | all quick pass | 833 | #124 | yes (deploy confirmed in run 140) | - |
| 140 | 2026-11-30 | health (Nika): The mage on the Adventurers 2.0 model (game data 5.3 MB); spell watchers split out; every screen pictured | done | full pass | 833 | #125 | yes (deploy confirmed in run 141) | - |
| 141 | 2026-11-30 | looks (Nika): Frost spikes only where a burst meets the ground; in the air, flying shards of ice | done | all quick pass (+bursts 2) | 833 | #126 | yes (deploy confirmed in run 142) | - |
| 142 | 2026-11-30 | ui (Nika): The board shows a seal's numbers: damage by size, effects and how long, the patch left, reach | done | all quick pass (+seal_numbers 6) | 833 | #127 | yes (deploy confirmed in run 143) | - |
| 143 | 2026-11-30 | content (Nika): The Bone Colossus, the wave 10 boss: slam and axe sweep in turn | done | all quick pass (+colossus 11) | 833 | #128 | yes (deploy confirmed in run 144) | - |
| 144 | 2026-11-30 | looks (Nika): The blizzard whirls snow round the spot | done | all quick pass | 833 | #129 | yes (deploy confirmed in run 145) | - |
| 145 | 2026-11-30 | health: the camera split out of player.gd (435 to 412); every screen pictured | done | full pass | 833 | - | no (nothing player-visible) | - |
| 146 | 2026-11-30 | ui (Nika): A plan for the seal board's uplift (`loop/BOARD_PLAN.md`, six slices) | done | quick tests not needed (a plan; nothing changed) | 833 | - | no (nothing player-visible) | - |
| 147 | 2026-11-30 | content (George, via Nika): The Knight, first slice: C on the title, sword and shield, a three-swing combo | done | all quick pass (+knight 10) | 833 | #130 | yes (deploy confirmed in run 148) | - |
| 148 | 2026-11-30 | ui (Nika): The seal's card at the top right of the board (name, made of, numbers, cost), the map beside it | done | all quick pass | 833 | #131 | yes (deploy confirmed in run 149) | - |
| 149 | 2026-11-30 | ui (Nika): The board's key line: the keys everyone needs first and bright, the rest quieter | done | all quick pass | 833 | #132 | yes (deploy confirmed in run 150) | - |
| 150 | 2026-11-30 | health: movement code to `player/mage_move.gd` (player.gd 428 to 379), every screen pictured | done | all full pass | 833 | - | no | - |
| 151 | 2026-11-30 | content (George, via Nika): The Knight's shield on right click; bug: the saved Knight restored on load | done | all quick pass (+knight 10) | 833 | #133 | yes (deploy confirmed in run 152) | - |
| 152 | 2026-11-30 | ui (Nika's board note, slice E): the map from above shows the stamps and fits every seal; bug: the card's cost ran out of the card | done | all quick pass (+seal_map 12) | 833 | #134 | yes (deploy confirmed in run 153) | - |
| 153 | 2026-11-30 | ui (Nika's board note, slice B): quieter columns, names only, help under the stamps on hover | done | all quick pass (+layout 2) | 833 | #135 | yes (deploy confirmed in run 154) | - |
| 154 | 2026-11-30 | content (George, via Nika): the Knight's E charges the sword with the chosen seal's element for three swings | done | all quick pass (+knight 7) | 833 | #136 | yes (deploy pending) | - |
| 156 | 2026-11-30 | ui (Nika's board note, slice C): the stamps in groups by what they do, a colour each | done | all quick pass (+layout 4) | 833 | #137 | yes (deploy confirmed in run 157) | - |
| 157 | 2026-11-30 | content (George, via Nika): the Knight's dash, shield first, bowling over what it runs into | done | all quick pass (+knight 3) | 833 | #138 | yes (deploy confirmed in run 158) | report note not updated: PC not connected (row added in run 158) |
| 158 | 2026-11-30 | ui (Nika's board note, slice F): one look for every panel (`ui/look.gd`): cards, end, pause, settings, grimoire, board | done | all quick pass (+look 26; king flaky once, passed on rerun) | 833 | #139 | yes (deploy confirmed in run 159) | progress page updated; deleting its old data file was refused, left in place |
| 159 | 2026-11-30 | ui: the rest of the look: the key sheet and lesson panel (quiet) in `Look`'s colours | done | all quick pass (+look 6) | 833 | #140 | yes (deploy confirmed in run 160) | progress page updated; old data files left (deleting them is refused) |
| 160 | 2026-11-30 | health: forces to `world/forces.gd` (elements.gd 394 to 328), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 161 | 2026-11-30 | content (George's Knight): the title's card pictures show the Knight when playing the Knight | done | all quick pass (+title 4) | 833 | #141 | yes (deploy confirmed in run 162) | - |
| 162 | 2026-11-30 | looks: footprints where the hero runs, scuffs where it dodges, fading | done | all quick pass (+footprints 11) | 833 | #142 | yes (deploy confirmed in run 163) | - |
| 163 | 2026-11-30 | health: the flaky King test (it measured after spawns could shove the King) | done | all quick pass | 833 | - | no (test only) | - |
| 164 | 2026-11-30 | ui: the board's map plays the spell in miniature (bolt flies, bursts flash, loops) | done | all quick pass (+seal_map 8) | 833 | #143 | yes (deploy confirmed in run 165) | - |
| 165 | 2026-11-30 | health: the board's drawing to `sigil/board_draw.gd` (inscription.gd 408 to 369), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 166 | 2026-11-30 | fix: skeletons rise apart, and never inside a trunk, rock or prop (they were shoved on rising) | done | all quick pass (+waves 3) | 833 | #144 | yes (deploy confirmed in run 167) | - |
| 167 | 2026-11-30 | content (George's Knight): the Knight's own four lessons in the sandbox, passed by doing each | done | all quick pass (+knight_lessons 15) | 833 | #145 | yes (deploy confirmed in run 168) | - |
| 168 | 2026-11-30 | ui: the board's map shows Trail's bursts along the line, flashing as the bolt passes | done | all quick pass (+seal_map 5) | 833 | #146 | yes (deploy confirmed in run 169) | - |
| 169 | 2026-11-30 | ui: the board's map plays what happens at once together (Mirror, Fork, Scatter, lines out) | done | all quick pass (+seal_map 5) | 833 | #147 | yes (deploy confirmed in run 170) | - |
| 170 | 2026-11-30 | health: the map's playback to `sigil/seal_play.gd` (seal_map.gd 431 to 351); F2's null current_scene under the picture tool; every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 171 | 2026-11-30 | looks (George's Knight): the sword leaves a fading arc as it swings | done | all quick pass (+knight 4) | 833 | #148 | yes (deploy confirmed in run 172) | - |
| 172 | 2026-11-30 | feel: hit-stop on big hits (0.06 s, off when headless) | done | all quick pass (+hit_stop 7) | 833 | #149 | yes (deploy confirmed in run 173) | - |
| 173 | 2026-11-30 | looks: grass leans away from the hero (shader, global uniform; no draw calls added) | done | all quick pass (+grass 4) | 833 | #150 | yes (deploy confirmed in run 174) | - |
| 174 | 2026-11-30 | content: a second arena, the plan (`loop/ARENA_PLAN.md`: frozen ruins, chosen with A, five slices) | done | - (plan only) | 833 | - | no (plan only) | - |
| 175 | 2026-11-30 | health: steps and hurt out of player.gd (398 to 361), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 176 | 2026-11-30 | health: the layout tests measure the real 1280x720 canvas (one helper, `tests/window.gd`) | done | all quick pass (+2) | 833 | - | no (tests only) | - |
| 177 | 2026-11-30 | health (arena plan slice 1): the forest's numbers in one biome table, `world/biomes.gd`; the same forest | done | all quick pass (+biomes 6) | 833 | - | no (nothing visible) | - |
| 178 | 2026-12-01 | content (arena plan slice 2): the frozen ruins biome (snow, bare trees, rocks, straw), behind `biome=` for now | done | all quick pass (+biomes 2) | 833 (ruins 724) | - | no (not reachable yet) | - |
| 179 | 2026-12-01 | looks (arena plan slice 3): the ruins' winter air and falling snow (the forest's unchanged) | done | all quick pass (+biomes 4) | 833 (ruins 724) | - | no (not reachable yet) | - |
| 180 | 2026-12-01 | health: recipe-to-ink to `sigil/ink_writer.gd` (ink_reader.gd 400 to 362), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 181 | 2026-12-01 | ui (arena plan slice 4): A on the title goes to the frozen ruins, with their own card pictures; page text | done | all quick pass (+title 3) | 833 | #151 | yes (deploy confirmed in run 182) | - |
| 182 | 2026-12-01 | ui: the key sheet and pause screen mention C (hero) and A (place) | done | all quick pass | 833 | #152 | yes (deploy confirmed in run 183) | - |
| 183 | 2026-12-01 | looks: the mana bar flashes red on a refused cast, lights as mana comes back | done | all quick pass (+hud 4) | 833 | #153 | yes (deploy confirmed in run 208) | session ended after this run (a fresh session picks up) |
| 184 | 2026-12-01 | looks: skeletons' eyes glow, brightly in their kind's colour for the awkward kinds | done | all quick pass (+eye_glow 4) | 833 | #154 | yes (deploy confirmed in run 185) | - |
| 185 | 2026-12-01 | health: the key sheet out of hud.gd into `ui/hud_keys.gd` (408 to 325), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 186 | 2026-12-01 | looks: the frozen ruins sound of a cold wind with hollow gusts instead of the forest's birds | done | all quick pass (+biomes 1) | 833 | #155 | yes (deploy confirmed in run 187) | - |
| 187 | 2026-12-01 | ui: the end-of-run screen names the run's biggest hit and the seal that dealt it | done | all quick pass (+tally 3) | 833 | #156 | yes (deploy confirmed in run 188) | - |
| 188 | 2026-12-01 | looks: the glowing eyes checked at fighting distance (`loop/crowd_shot.gd`): they read at 9 to 14 m; no change | done | - (picture tool only) | 833 | - | no (nothing changed) | - |
| 189 | 2026-12-01 | feel: a charged Knight swing that fells something bursts 1.6 times as wide | done | all quick pass (+knight 2) | 833 | #157 | yes (deploy confirmed in run 190) | - |
| 190 | 2026-12-01 | health: where a spell goes out of spell_caster.gd into `sigil/spell_aim.gd` (374 to 328), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 191 | 2026-12-01 | feel: slow motion instead of a pause while the board is open, behind `BoardPause.SLOW_MOTION` (default 0: pause, as before) | done | all quick pass (+board_pause 11) | 833 | - | no (default unchanged) | - |
| 192 | 2026-12-01 | health: the fuzz suite measured: about 3.5 min, peak about 580 MB, memory follows live wards and pillars, no leak; no change | done | fuzz clean (244 casts) | 833 | - | no (nothing changed) | - |
| 193 | 2026-12-01 | health: the picture tool no longer takes a picture in the frame that sent a key (an early K seemed lost); keys not let go in the same frame | done | - (tool only) | 833 | - | no (tool only) | - |
| 194 | 2026-12-01 | looks: skeletons rising in the frozen ruins throw up snow, not earth (colours in each biome's `rise` row) | done | all quick pass (+biomes 1) | 833 | #158 | yes (deploy confirmed in run 196) | - |
| 195 | 2026-12-01 | health: the kinds table out of skeleton.gd into `creatures/skeleton_kinds.gd` (372 to 334), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 196 | 2026-12-01 | ui: at 2 health or less the screen's edges pulse a dim red | done | all quick pass (+hud_danger 6) | 833 | #159 | yes (deploy confirmed in run 198) | - |
| 197 | 2026-12-01 | health: the picture tool sends its timed events in time order, so a held mouse button drags on the board | done | - (tool only) | 833 | - | no (tool only) | - |
| 198 | 2026-12-01 | looks: the hero's breath shows in the frozen ruins, a pale puff every couple of seconds | done | all quick pass (+biomes 2) | 833 | #160 | yes (deploy confirmed in run 200) | - |
| 199 | 2026-12-01 | looks: a hit's floating number is in the colour of what hit it | done | all quick pass (+hit_colour 2) | 833 | #161 | yes (deploy confirmed in run 201) | - |
| 200 | 2026-12-01 | health: drawing the card screens out of overlay.gd into `ui/overlay_cards.gd` (369 to 312), every screen pictured | done | all full pass, fuzz clean | 833 | - | no (nothing visible) | - |
| 201 | 2026-12-01 | looks: a wave cleared sweeps a gold band of light behind the words | done | all quick pass (+hud_cleared 5) | 833 | #162 | yes (deploy confirmed in run 203) | - |
| 202 | 2026-12-01 | looks: broken columns and stone rings round the frozen ruins' clearing | done | all quick pass (+biomes 1) | 833 (ruins 782) | #163 | yes (deploy confirmed in run 204) | - |
| 203 | 2026-12-01 | looks: footprints in the frozen ruins are blue-grey and last longer | done | all quick pass (+biomes 2) | 833 | #164 | yes (deploy confirmed in run 204) | - |
| 204 | 2026-12-01 | health: stumps, logs and old stones drawn one MultiMesh per model (forest draw calls 833 to 739, ruins 782 to 649) | done | all quick pass (+biomes 2) | 739 | #165 | yes (deploy confirmed in run 206) | - |
| 205 | 2026-12-01 | health: where things are on the board out of inscription.gd into `sigil/board_layout.gd` (378 to 332), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 206 | 2026-12-01 | ui: a HUD size row in Settings (90% to 125%) | done | all quick pass (+hud_size 6) | 739 | #166 | yes (deploy confirmed in run 207) | - |
| 207 | 2026-12-01 | looks: a boss rising darkens the screen's edges for a moment and sounds a low horn | done | all quick pass (+hud_boss 5) | 739 | #167 | yes (deploy confirmed in run 208) | session ended after this run (a fresh session picks up) |
| 208 | 2026-12-01 | ui: the Waves card shows the best wave of the hero you play now (each hero's kept) | done | all quick pass (+records 7) | 739 (title only) | #168 | yes (deploy confirmed in run 209) | - |
| 209 | 2026-12-01 | looks: ember skeletons light the ground under them, a warm flickering glow | done | all quick pass (+hits 6, warm_up 1) | 739 | #169 | yes (deploy confirmed in run 210) | - |
| 210 | 2026-12-01 | health: the level's props out of forest.gd into `world/forest_props.gd` (371 to 284), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 211 | 2026-12-01 | content: the Knight's shield bash (left click with the shield up: a short stun in front) | done | all quick pass (+shield_bash 13) | 739 | #170 | yes (deploy confirmed in run 212) | - |
| 212 | 2026-12-01 | feel: the hero can be hurt by their own bursts and patches, behind constants that are 0 (off) | done | all quick pass (+self_harm 8) | 739 | - | no (off by default) | - |
| 213 | 2026-12-01 | ui: the end screen's best line and "new best" are the hero's own | done | all quick pass (+records 2) | 739 | #171 | yes (deploy confirmed in run 214) | - |
| 214 | 2026-12-01 | looks: a lightning bolt crackles with tiny blue-white sparks as it flies | done | all quick pass (+bolt_sparks 7) | 739 | #172 | yes (deploy confirmed in run 215) | - |
| 215 | 2026-12-01 | health: the settings panel's drawing out of settings.gd into `ui/settings_panel.gd` (364 to 236), every screen pictured; end screen best counts the session when no hero record | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 216 | 2026-12-01 | ui: the pause screen in a wave run says the wave and the run so far | done | all quick pass (+pause 5) | 739 | #173 | yes (deploy confirmed in run 217) | - |
| 217 | 2026-12-01 | looks: a soft pulsing column of light over a seal fragment, seen from across the clearing | done | all quick pass (+fragment 2, warm_up 1) | 739 | #174 | yes (deploy confirmed in run 218) | - |
| 218 | 2026-12-01 | content: Sentry, a new behaviour stamp (stays where it lands, fires three smaller bolts at the nearest creature); stamp grid 4x4 | done | all full pass, fuzz clean (+sentry 11) | 739 | #175 | yes (deploy confirmed in run 219) | - |
| 219 | 2026-12-01 | looks: frost skeletons lay a faint cold glow on the ground under them | done | all quick pass (+hits 2) | 739 | #176 | yes (deploy confirmed in run 220) | - |
| 220 | 2026-12-01 | health: the example seals out of seal.gd into `sigil/seal_examples.gd` (370 to 347), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 221 | 2026-12-01 | ui: the Waves card flares gold the first time the title shows after a new best | done | all quick pass (+title_flare 6) | 739 | #177 | yes (deploy confirmed in run 222) | - |
| 222 | 2026-12-01 | looks: a pale blue glow on the ground below a floating wraith | done | all quick pass (+wraith 1) | 739 | #178 | yes (deploy confirmed in run 223) | - |
| 223 | 2026-12-01 | looks: the board's map shows Sentry's shots | done | all quick pass (+seal_map 1) | 739 | #179 | yes (deploy confirmed in run 224) | - |
| 224 | 2026-12-01 | looks: Sentry's rune hangs over the spot while its volley fires | done | all quick pass (+sentry 2) | 739 | #180 | yes (deploy confirmed in run 225) | - |
| 225 | 2026-12-01 | health: reading a drawing's recipe out of ink_reader.gd into `sigil/ink_recipe.gd` (362 to 226), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 226 | 2026-12-01 | content: a fifth Knight lesson, the shield bash | done | all quick pass (+knight_lessons 1) | 739 | #181 | yes (deploy confirmed in run 227) | - |
| 227 | 2026-12-01 | feel: the shield bash has its own sound, a wooden thud with a ring of metal | done | all quick pass (+shield_bash 1) | 739 | #182 | yes (deploy confirmed in run 228) | - |
| 228 | 2026-12-01 | looks: a rolling boulder trails dust and small stones | done | all quick pass (+boulder_trail 4) | 739 | #183 | yes (deploy confirmed in run 229) | - |
| 229 | 2026-12-01 | content: a new skeleton kind, the splitter (two splitlings climb out when it falls) | done | all quick pass (+splitter 7) | 739 | #184 | yes (deploy confirmed in run 230) | - |
| 230 | 2026-12-01 | health: who comes in each wave out of waves.gd into `world/wave_lineup.gd` (366 to 324), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 231 | 2026-12-01 | ui: words learned this run are marked new on the board until used | done | all quick pass (+new_tags 6) | 739 | #185 | yes (deploy confirmed in run 232) | - |
| 232 | 2026-12-01 | ui: under the wave counter, the awkward kinds in the fight | done | all quick pass (+hud_kinds 5) | 739 | #186 | yes (deploy confirmed in run 233) | - |
| 233 | 2026-12-01 | looks: sparks circle a stunned skeleton's head | done | all quick pass (+hits 2) | 739 | #187 | yes (deploy confirmed in run 234) | - |
| 234 | 2026-12-01 | ui: the key sheet shows only the keys of the hero you play | done | all quick pass (+hud 3) | 739 | #188 | yes (deploy confirmed in run 235) | - |
| 235 | 2026-12-01 | health: what the keys do in play out of player.gd into `PlayerKeys.handle` (362 to 314), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 236 | 2026-12-01 | looks: the Knight's dash throws up dust | done | all quick pass (+knight 2) | 739 | #189 | yes (deploy confirmed in run 237) | - |
| 237 | 2026-12-01 | content: two new example seals, Mortar and Hive | done | all quick pass | 739 | #190 | yes (deploy confirmed in run 238) | - |
| 238 | 2026-12-01 | looks: the Knight's shield flashes gold when it takes a hit | done | all quick pass (+knight 2) | 739 | #191 | yes (deploy confirmed in run 239) | - |
| 239 | 2026-12-01 | ui: the board's header names the example seal on it | done | all quick pass (+board_layout 2) | 739 | #192 | yes (deploy confirmed in run 240) | - |
| 240 | 2026-12-01 | health: the board map's pen out of seal_map.gd into `sigil/map_pen.gd` (360 to 245), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 241 | 2026-12-01 | looks: a frozen skeleton glints | done | all quick pass (+hits 2) | 739 | #193 | yes (deploy confirmed in run 242) | - |
| 242 | 2026-12-01 | feel: a shield bash that meets something holds the world a moment | done | all quick pass (+hit_stop 3) | 739 | #194 | yes (deploy confirmed in run 243) | - |
| 243 | 2026-12-01 | looks: splitlings climb out in a puff of bone dust | done | all quick pass (+spawn_dirt 1) | 739 | #195 | yes (deploy confirmed in run 244) | - |
| 244 | 2026-12-01 | ui: an arrow at the screen's edge points to an off-screen seal fragment | done | all quick pass (+hud_pointer 4) | 739 | #196 | yes (deploy confirmed in run 245) | - |
| 245 | 2026-12-01 | health: the HUD's health bars out of hud.gd into `ui/hud_health.gd` (358 to 308), every screen pictured | done | all full pass, fuzz clean | 739 | - | no (nothing visible) | - |
| 246 | 2026-12-01 | looks: the bosses have a wider, darker shadow on the ground | done | all quick pass (+contact_shadow 1) | 739 | #197 | yes (deploy confirmed in run 247) | - |
| 247 | 2026-12-01 | content: a new skeleton kind, the burrower (goes under and comes up beside you) | done | all quick pass (+burrower 7) | 739 | #198 | yes (deploy confirmed in run 248) | - |
| 248 | 2026-12-01 | ui: the end screen names what felled you | done | all quick pass (+records 4, knight 1) | 739 | #199 | yes (deploy confirmed in run 249) | - |
| 249 | 2026-12-01 | ui: a Reset to defaults button on the settings panel | done | all quick pass (+settings 11) | 739 | #200 | yes (deploy confirmed in run 250) | - |
| 250 | 2026-12-01 | health: the Knight's shield out of knight.gd into `player/knight_shield.gd` (350 to 264), every screen pictured, pause card says HUD size | done | full pass, fuzz clean (+pause 1) | 739 | #201 | yes (deploy confirmed in run 251) | - |
| 251 | 2026-12-01 | looks: a Thunderclap leaves a ring of crackling sparks on the ground | done | all quick pass (+bursts 6) | 739 | #202 | yes (deploy confirmed in run 252) | - |
| 252 | 2026-12-01 | ui: a hovered stamp shows what it adds to the seal's price | done | all quick pass (+board_layout 6) | 739 | #203 | yes (deploy confirmed in run 253) | - |
| 253 | 2026-12-01 | looks: the mage's hat sways as it runs | done | all quick pass (+hat_sway 11) | 739 | #204 | yes (deploy confirmed in run 254) | - |
| 254 | 2026-12-01 | looks: grass stays pressed flat for a moment where the hero walked | done | all quick pass (+grass_trail 15) | 739 | #205 | yes (deploy confirmed in run 255) | - |
| 255 | 2026-12-01 | health: settings and grimoire input out of overlay.gd into `ui/overlay_menus.gd` (353 to 285), every screen pictured | done | full pass, fuzz clean | 739 | - | no (nothing to see) | - |
| 256 | 2026-12-01 | looks: on the title the hero's head follows the mouse a little | done | all quick pass (+head_turn 8) | 739 | #206 | yes (deploy confirmed in run 257) | - |
| 257 | 2026-12-01 | ui: the pause screen shows the seals in hand | done | all quick pass (+pause 4) | 739 | #207 | yes (no deploy ran for it; deployed with run 258) | - |
| 258 | 2026-12-01 | looks: running steps kick up puffs of snow in the frozen ruins | done | all quick pass (+step_puff 10) | 739 | #208 | yes (deploy confirmed in run 259) | - |
| 259 | 2026-12-01 | ui: the Grimoire counts how often each blend was cast | done | all quick pass (+records 3, grimoire 5) | 739 | #209 | yes (deploy confirmed in run 260) | - |
| 260 | 2026-12-01 | health: the spell tree out of seal.gd into `sigil/seal_tree.gd` (348 to 178), every screen pictured, the picture tool keeps the saved hero and place | done | full pass, fuzz clean | 739 | - | no (nothing to see) | - |
| 261 | 2026-12-01 | ui: the mana bar shows red when the chosen seal costs more than you hold | done | all quick pass (+hud 6) | 739 | #210 | yes (deploy confirmed in run 262) | - |
| 262 | 2026-12-01 | looks: skeletons leave footprints in the snow of the ruins | done | all quick pass (+creature_prints 9) | 739 | #211 | yes (deploy confirmed in run 263) | - |
| 263 | 2026-12-01 | looks: steps in water leave rings of ripples | done | all quick pass (+step_ripple 11) | 739 | #212 | yes (deploy confirmed in run 264) | - |
| 264 | 2026-12-02 | looks: the camera turns part way toward a rising boss | done | all quick pass (+boss_nudge 8) | 739 | #213 | yes (deploy confirmed in run 265) | - |
| 265 | 2026-12-02 | health: detour and burst out of skeleton.gd (351 to 312), pictures load the level as the current scene, every screen pictured | done | full pass, fuzz clean | 739 | - | no (nothing to see) | - |
| 266 | 2026-12-02 | ui: the board's chain buttons show each slot's cost | done | all quick pass (+board_layout 6) | 739 | #214 | yes (deploy confirmed in run 267) | - |
| 267 | 2026-12-02 | ui: the end screen shows a pip per wave reached this session | done | all quick pass (+records 5) | 739 | #215 | yes (deploy confirmed in run 268) | - |
| 268 | 2026-12-02 | looks: the Knight's sword glints now and then while it stands still | done | all quick pass (+sword_glint 10) | 739 | #216 | yes (deploy confirmed in run 269) | - |
| 269 | 2026-12-02 | feel: a big felling hit throws the bones further | done | all quick pass (+bone_fling 5) | 739 | #217 | yes (deploy confirmed in run 270) | - |
| 270 | 2026-12-02 | health: the board's header out of board_columns.gd into `sigil/board_header.gd` (357 to 318), every screen pictured | done | full pass, fuzz clean | 739 | - | no (nothing to see) | - |
| 271 | 2026-12-02 | ui: a gamepad moves, looks, casts and picks seals | done | all quick pass (+pad 13; hits flaked once, passed alone) | 739 | #218 | yes (deploy confirmed in run 272) | - |
| 272 | 2026-12-02 | ui: the pause screen names the chosen seal under the row | done | all quick pass (+pause 2) | 739 | #219 | yes (deploy confirmed in run 273) | - |
| 273 | 2026-12-02 | looks: a skeleton's eyes flare as its attack winds up | done | all quick pass (+eye_flare 7) | 739 | #220 | yes (deploy confirmed in run 274) | - |
| 274 | 2026-12-02 | feel: a landing raises a ring of dust | done | all quick pass (+land_ring 9) | 739 | #221 | yes (deploy confirmed in run 275) | - |
| 275 | 2026-12-02 | health: undo, switch and examples out of inscription.gd into board_keys.gd (341 to 297), the hits test's scatter checks loosened, every screen pictured | done | full pass but for the hits flake (fixed, passes), fuzz clean | 739 | - | no (nothing to see) | - |
| 276 | 2026-12-02 | looks: a thaw leaves ice crystals where the skeleton stood | done | all quick pass (+thaw_crystals 7; player caught a crystal placed at the centre first, fixed) | 739 | #222 | yes (deploy confirmed in run 277) | - |
| 277 | 2026-12-02 | ui: a kind arriving flashes in the HUD's kinds row | done | all quick pass (+hud_kinds 5) | 739 | #223 | yes (deploy confirmed in run 278) | - |
| 278 | 2026-12-02 | ui: a gamepad pauses and chooses on the screens of cards | done | all quick pass (+pad 6) | 739 | #224 | yes (deploy confirmed in run 279) | - |
| 279 | 2026-12-02 | feel: a gamepad rumbles when hurt, on a surge and a big seal | done | all quick pass (+pad 4) | 739 | #225 | yes (deploy confirmed in run 280) | - |
| 280 | 2026-12-02 | health: bounce, push and puffs out of spell_caster.gd into `sigil/spell_small.gd` (337 to 278), every screen pictured | done | full pass, fuzz clean | 739 | - | no (nothing to see) | - |
| 281 | 2026-12-02 | ui: the Grimoire counts how often each reaction happened | done | all quick pass (+grimoire 3, records 1) | 739 | #226 | yes (deploy confirmed in run 282) | - |
| 282 | 2026-12-02 | feel: a soft chime when the mana bar fills up | done | all quick pass (+hud 4) | 739 | #227 | yes (deploy confirmed in run 283) | - |
| 283 | 2026-12-02 | looks: a wind burst in the forest brings leaves swirling down | done | all quick pass (+bursts 4) | 739 | #228 | yes (deploy confirmed in run 284) | - |
| 284 | 2026-12-02 | looks: lightning's scorch smokes for a moment | done | all quick pass (+bursts 3) | 739 | #229 | yes (deploy pending) | - |
