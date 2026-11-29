# Behaviour marks past twelve (plan, run 121)

Nika's rule: the fun is big stacked spells, and more behaviour (non-elemental) marks are
wanted. The stamp rows held twelve, three rows of four, and were full.

## Room on the board

`StampRow.box` lays the stamps out `ceil(count / ROWS)` across, so fifteen stamps fit the
same three rows at five across: no fourth row (the reading under the board keeps its
place) and no paging (nothing hidden). Measured at 13 px, five across leaves 49.6 px for a
name; the longest now (Bounce, Shatter) are 47, and the three below are 21 to 44. The
board layout test (`tests/test_board_layout.gd`) already fails on a clipped name.

Past fifteen, it would need a fourth row or shorter names; that is a later question.

## The three marks

Each is a `Seal.TRAITS` row (title, text), a scroll in `Spellbook.WORDS` (found in wave
runs), a stamp picture (`SealArt.stamp`), a card picture (`CardArt`), words in
`SealWords.describe`, a cost, a test, and a README row. One per run, with other work
between (at most one new thing in any three runs).

| Order | Mark | What it does | Why it stacks |
|---|---|---|---|
| 1 | **Mirror** | The whole seal is cast again at the same moment, aimed straight behind you. | Doubles anything: lines, rows, orbit, fork, bounce. Mirror with Orbit, or Fork, is the kind of crazy seal the game is for. |
| 2 | **Comet** | The bolt arcs high and drops onto the spot from above: over rocks and walls, and a shield cannot stop it. Slower to land. Needs a line out. | An answer to shield skeletons and cover; with Fork or Scatter, everything comes down from the sky. |
| 3 | **Siphon** | Every creature it kills gives back mana (2 each), so a big seal that clears a crowd pays for itself. | A reason to build the biggest seal you can; with Shatter (kills that burst again) it can feed itself. |

## How each is built

- **Mirror**: in `SpellCaster.cast`, when the tree carries the mark, run it twice, the
  second with `aim` turned 180 degrees (`env["aim"]`). Cost: the seal's cost again, less a
  little (the second copy is free of the casting time). A spell already turning round the
  mage (Orbit) turns both copies.
- **Comet**: a bolt with an arc: it rises to `COMET_HEIGHT` at the middle of its flight
  and lands on the spot (`spells/bolt.gd`, a height curve on its path; no collision on the
  way up). It tells `Elements.infuse` it came from above, which skips the shield rule.
- **Siphon**: the caster already knows what a spell kills (Shatter uses it). On a kill by a
  siphoning spell, `spellbook.mana` gains `SIPHON_MANA`, with a small blue spark flying
  from the fallen creature to the mage.

## For Nika

The names and what they do are a first idea; say so in the playtest notes if any should be
something else, or if one of the other ideas is better: a bolt that slows what it passes,
a burst that leaves a lingering ring, a seal that splits into its two essences one after
the other.
