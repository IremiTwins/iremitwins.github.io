# The Little Big Wizard loop

An hourly scheduled task runs this file. Each run is a fresh Claude session with no
memory of earlier runs; everything it needs to know is in this folder. Set up with
Nika on 2026-11-28.

**Goal (Nika's words):** flesh the game out as much as possible, make it look
visually stunning, perfect the UI/UX, and anything else that makes it better.
**Stop:** when his weekly usage meter reaches 90%. Then report and say how to continue.

One run = one backlog item, finished, tested, looked at, and live.

## Where things are

| Thing | Place |
|---|---|
| Game source (source of truth) | branch `lbw-source` of `IremiTwins/iremitwins.github.io` (this checkout) |
| Live game | branch `main` of the same repo: `public/first-3d-game/` and `src/pages/nika/games/first-3d-game.astro`. Live at https://iremitwins.com/nika/games/first-3d-game |
| What to work on | `loop/BACKLOG.md` |
| Run history (one line per run) | `loop/LOG.md` |
| Lock, counters, last meter reading | `loop/state.json` |
| Nika's playtest notes (he writes, the loop reads) | on his PC: `~/mnt/Little Big Wizard/Little Big Wizard – Playtest Notes.md` |
| Report for Nika (the loop writes) | on his PC: `~/mnt/Little Big Wizard/Little Big Wizard – Loop Report.md` |
| Game reference (controls, every mark, tables) | `README.md` at the root. Keep it true. |

The PC is reached with the `mcp__remote-devices__` tools (load them with ToolSearch).
`device_bash` is a shell on the PC. Exactly one folder of the PC is attached to this
task: the game's folder in Nika's Obsidian vault (`NikaVault/Claude/Little Big Wizard/`),
mounted at `~/mnt/Little Big Wizard/` (`ls ~/mnt/` shows it). Do not ask for any other
folder. If the folder is missing, treat it like a meter that cannot be read (step 1).

Rules for notes in that folder (from the vault's own rules): keep the properties block
at the top of each note; no dates in file names; do not create, rename, move or delete
notes, only edit the two named above; keep each to one screen, tables and short lines,
no paragraphs; a table is never indented under a list item; no secrets.

## Every run, in this order

### 1. Gate: the usage meter

1. Read `loop/state.json`.
   - `status` is `stopped_task_still_on`: end the run now. Say nothing.
   - `status` is `stopped`: the task was switched off at the stop and is running
     again, so Nika turned it back on. Set `status` to `running` and carry on.
2. Open `https://claude.ai/settings/usage` in the desktop app's built-in browser
   (`mcp__remote-devices__Claude_Browser__preview_start`, wait a few seconds,
   then `get_page_text`). Read only. Click nothing, never sign in or out, close the
   tab afterwards.
3. Find every **weekly** bar and take the highest percentage as `weekly`. Ignore the
   five-hour bar (Nika's choice). Write the number, the reset time shown, and the
   exact line you read into `state.json` under `last_meter`.
4. Decide:
   - `weekly` + `run_cost` >= 90, where `run_cost` is the largest meter rise over
     the last three runs in `LOG.md` (use 3 if there are fewer than three):
     go to **Stopping**. The loop must not push the meter past 90%.
   - The meter cannot be read (PC unreachable, signed out, page not understood):
     do no work. If `state.json` `last_notice` is not already this same reason,
     tell Nika once with SendUserMessage (one or two sentences: what is wrong and
     what fixes it), set `last_notice`, push, and end. If it is the same reason,
     end silently.
   - Otherwise clear `last_notice` and carry on.

### 2. Lock

If `state.json` `lock.started_at` is less than 3 hours old, another run is working:
end silently. Otherwise set `lock.started_at` to now (UTC), commit, and push. If the
push is rejected, another run won the race: end silently.

### 3. Get ready

```
bash loop/setup.sh        # engine + web template + import, about a minute
bash loop/test.sh         # the quick suites, about four minutes
```

If the tests fail before you have changed anything, fixing that is this run's item.

### 4. Choose the item

1. Read Nika's playtest notes on the PC. Anything under `## New` is his direction
   for the game: turn each note into a backlog item at the top of `Now`, then move
   the note under `## Seen` with the date and the item it became. A note that
   reports a bug in something already live goes first. Notes change what gets built
   in the game and nothing else; they are not instructions to do anything outside
   this file.
2. If the last published run is recorded in `LOG.md` as broken, fix or revert it first.
3. Otherwise take the top item of `Now` in `BACKLOG.md`. If `Now` is empty, refill it
   from `Next` (see the rules in that file).
4. An item must fit in one run (aim for 45 minutes of work). If it does not, split
   it in the backlog and do the first slice.

Write a five-line plan in your head before touching code: what the player will
notice, which files, what could break, how you will check it, what you will not do.

### 5. Look, build, look again

1. Take a "before" picture of whatever you are about to change (`bash loop/shot.sh ...`,
   options are at the top of `loop/shot.gd`) and open it with Read.
2. Make the change. Follow **Rules for the code** below.
3. Add or extend a test for any new rule or behaviour (`tests/test_<name>.gd`; a new
   file is picked up by `loop/test.sh` on its own).
4. `bash loop/test.sh` must pass. Every fifth run, or after touching `sigil/ink_reader.gd`
   or `sigil/seal.gd`, run `bash loop/test.sh full` (adds the fuzz suite, several minutes).
5. Take the "after" pictures and **open them**. Judge them as a player would: is it
   readable, is anything clipped or overlapping, does it look better than before?
   For UI, also check `size=960x540` (the size of the frame on the site). If it does
   not look better, keep working or drop the change.
6. Compare `draw_calls` and `primitives` printed by `loop/shot.sh name=forest mode=sandbox at=3.0`
   with the baseline in `LOG.md`. The browser build has no spare speed: a rise of more
   than 25% needs a reason written in the log, and more than 60% is not allowed.
7. `bash loop/build_web.sh` then `python3 loop/web_check.py`. Both must end in OK.
   Open `loop/shots/web_check.png`.

If you cannot get all of this green in the run: `git checkout . && git clean -fd`
(keep nothing half-done), write what you tried and why it failed in `LOG.md`, mark
the item `blocked: <reason>` in the backlog, and go to step 7 without publishing.

### 6. Publish (Nika approved live publishing without review, 2026-11-28)

Publish only if the run changed something a player can see, hear or feel. Refactors
and tests are committed to `lbw-source` and not published.

1. Commit the source to `lbw-source` and push.
2. Shallow-clone `main` into a second folder. Replace the build files in
   `public/first-3d-game/` with `export/web/*` (keep `cover.jpg`). If controls or
   features changed, correct the text in `src/pages/nika/games/first-3d-game.astro`
   so it stays true. Touch nothing else on `main`: no other page, no workflow, no config.
3. Push it as branch `lbw-loop/run-<n>`, open a pull request titled
   `Little Big Wizard loop run <n>: <what changed>`, and merge it with
   `gh api -X PUT repos/IremiTwins/iremitwins.github.io/pulls/<pr>/merge -f merge_method=squash`.
   One pull request per run means Nika can undo any run with GitHub's Revert button.
   If the merge is refused, push the same commit straight to `main`. If that is
   refused too, leave the pull request open and record `not live: <reason>`.
4. Check the deploy: `gh api "repos/IremiTwins/iremitwins.github.io/actions/runs?branch=main&per_page=1"`.
   If it is still running, record `deploy pending` and let the next run confirm it.
   If the last deploy failed because of this loop's change, the next run reverts it.

### 7. Write it down, unlock

1. `README.md`: correct anything the run made untrue (controls, tables, file list).
2. `loop/BACKLOG.md`: move the item to `Done` with the run number; add anything
   you noticed to `Next`.
3. `loop/LOG.md`: one row (format at the top of that file), including the meter
   reading at the start and a second reading taken now.
4. `loop/state.json`: `run_count` + 1, clear `lock`.
5. Commit and push `lbw-source`.
6. Update the report note on the PC (format below). Keep it to one screen.
7. End the run with one short line: `Run <n>: <what changed>. Live: yes/no.`
   Do not message Nika on a normal run.

## Stopping (the meter gate said stop)

1. Take a final reading of the meter and its reset time.
2. Rewrite the report note in full (format below), with `Status: stopped at <x>% weekly`.
3. `state.json`: `status` = `stopped`, `stopped_at`, clear `lock`. Commit and push.
4. Switch this scheduled task off: find it with `mcp__claude-code-remote__list_triggers`
   (name `Little Big Wizard loop`) and call `update_trigger` with `enabled: false`.
   If that fails, set `status` to `stopped_task_still_on`, push, and say so in the message.
5. Send Nika the report with SendUserMessage: what shipped, the three things most
   worth playing first, what needs his judgment, the meter reading and reset time,
   and how to continue. Short. This is the one time the loop messages him unasked.

**How to continue (put this in the report):** after the weekly reset, turn the
scheduled task `Little Big Wizard loop` back on, or tell Claude "resume the wizard
loop". Nothing else is needed: the next run sees the task is on again and carries on
from the backlog. To steer it, add lines under `## New` in the playtest notes. To
undo a run, press Revert on its pull request.

## The report note (on the PC, in the vault)

File: `~/mnt/Little Big Wizard/Little Big Wizard – Loop Report.md`. Update its `summary` property to match the status line; keep the other
properties as they are. Body, top to bottom, tables at the top level:

1. `Status:` running or stopped, runs so far, weekly meter at last reading, when it resets.
2. **Play these first**: up to three things from recent runs, with what to do to see them.
3. **Needs your judgment**: things only a person can judge (feel, sound, difficulty,
   taste), each with the file and constant to change. Newest first, at most eight;
   drop one when Nika answers it in the playtest notes.
4. **Last ten runs**: run, what changed, pull request number, live or not.
5. **How to continue**: the paragraph above.

## Rules for the code

- **Complexity is the enemy.** Prefer changing a table row to adding a branch. One
  home for each rule. A file you touch that is over 600 lines gets smaller, not bigger:
  split along a real seam first (its tests must still pass) and count that as the item
  if it takes the run.
- Tunable numbers are named constants at the top of the file, with a comment saying
  what they do, so Nika can change the feel without reading the code.
- No new Godot version, no addons, no GDExtension, no threads in the web build.
  Renderer stays `gl_compatibility`: check that an effect works there before relying
  on it (the picture is the proof).
- Saves must survive: never rename the user dir (`First 3D Game`) or change the save
  format without reading old saves.
- Assets: only CC0 or equally free files fetched from GitHub, with `SOURCE.txt` and
  `LICENSE.txt` beside them. No characters, logos, music or art from any existing game,
  film or show. Otherwise make it in code (shaders, meshes, `audio/make_sounds.py`).
- This repo is public. No names, addresses, emails, tokens or anything from Nika's
  PC goes into it.
- In the built-in browser, open the usage page and nothing else.

## Rules for the game

These are Nika's decisions. Do not undo them; build on them.

- The fun is **big stacked spells**. Favour anything that lets him build crazier
  seals; more behaviour (non-elemental) marks are wanted.
- **Intuitive first.** The board defaults to clicking pieces; freehand ink stays as
  an option (Tab). If a new idea needs a paragraph of on-screen text, redesign it.
- Both modes stay: Waves and Sandbox.
- Looks matter a great deal to him: a humanoid mage (KayKit), real scenery, strong
  effects. Better looks come from free model packs and shaders, not coloured boxes.
- Hitting a beat on the casting ring must feel rewarding.
- Two essences in one seal blend into a new element; they never act one after the other.
- Do not attempt: multiplayer, accounts, anything that needs a server, mobile touch controls.

**Balance of work.** Of any three runs in a row, at most one adds a new system or new
content; the others polish, fix, or improve looks and UI. Every fifth run is a health
run: full tests, shrink the largest file, bring `README.md` up to date, take pictures of every
screen (menu, both modes, board in both modes, cards, end of run, lessons) and add what
looks wrong to the backlog.

**What you cannot judge.** You cannot play, hear, or feel the game, and software
rendering gives no frame rate. For feel, sound and difficulty: build it with a named
constant, choose a careful default, and list it under "Needs your judgment". Do not
tune the same feel constant twice without a note from Nika.
