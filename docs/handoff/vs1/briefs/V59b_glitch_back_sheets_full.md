# V59b: GLITCH back in corp plans + sticker sheets offered on a full wheel (designer 2026-11-30)

Browser prototype task (NOT Godot). Page v59-1 -> `v59-2`. Two small rule corrections, no tuning, no new content.
Read `docs/DECISIONS.md` "2026-11-30 Designer: GLITCH kept, sheets offered on a full wheel",
`docs/handoff/vs1/briefs/V58c_mirror_pk1_glitch.md` (what V58c did; item 2 here undoes its GLITCH part),
`docs/design/v2/VS1_BALANCE.md` section "V58c" and `docs/handoff/vs1/briefs/COMMON.md`. Budget: 60 minutes wall.

## 1. GLITCH stays (reverses V58c item 3)
- Default `junkGlitch` back to 1: the corp plans' `gl` steps add GLITCH to the player's deck again. `junkGlitch` 0
  stays the switch (0 = v59-1 behavior). `junk.json` GLITCH row loses `removed_1130`. PLAGUE HEART and KINETIC WALL
  are unchanged.
- View only: the GLITCH card is gray and its energy cost shows "-"; remove the odd pen-note tooltip on it. No rule
  change from the view items.

## 2. Sheets are offered on a full wheel
- Today a talent sticker sheet is only offered for an empty ring slot, so the replace rule (T2: placing a sheet on an
  occupied segment of its ring removes the old sticker for good) never happens. New: a sheet is offered even when its
  ring, or the whole wheel, is full. The player either places it (on an empty or an occupied segment of its ring) or
  discards it. Lever `sheetFull` 1 (0 = v59-1: no offer when the ring is full).
- Use the existing place move (`talent:O@I@P`); use the existing skip / decline move for the discard if there is one,
  otherwise add one move id and list it. The offer roll must not touch any rng stream it did not touch before when
  `sheetFull` is 0. State which stream the extra offers use at 1.
- Bot: place-or-discard by its existing sticker valuation: replace the lowest valued sticker of that ring when the
  new one is worth more, else discard. Deterministic ties (ring index, then segment index).

## Checks and output
Do not commit and do not switch the game-v2 worktree's branch: work in your own worktree under `D:/rc_tmp/v59b`
(base 51582572d, branch `v59b`), `git add -N` new files, write `git diff HEAD --binary > D:/rc_tmp/v59b/full.patch`.
Export regenerated (`levers.json` rows with `old_value`; ENGINE_ORDER.md section U; README V59b line). Goldens: fight
goldens touched by GLITCH re-recorded; campaign sets either re-recorded or pinned in their GENERATED files as well as
the sources (`junkGlitch`, `sheetFull` old values; V59a left the generated layout / gap0 files unpinned and they
failed). `replay_golden.js` 0 mismatches on all four sets (main, `data/golden/campaigns_layout`,
`data/golden/campaigns_gap0` with `RC_LEVERS_CL='{gap1129:0}'`, `golden_port` with the README env line, which gains
`sheetFull:0`); `cell_fuzz.js 10 300` and `wheel_fuzz.js 10 300` clean, and report how many replace placements and
discards the fuzz saw. The previous commit's goldens must replay clean on the new page with
`RC_LEVERS_CL='{junkGlitch:0,sheetFull:0}'` (extract them with `git archive` to scratch): this proves the switches.
Note: reference scenarios are built when the page loads; a lever that changes them must be read at fight start.
`VS1_BALANCE.md` gets a short "V59b" section: the OK deck win % at t2 / t3a / t3b / boss before and after (GLITCH
back makes fights harder; report, do not retune).

## Report (under 30 lines)
What changed, move ids, levers old -> new, rng stream note, goldens re-recorded vs pinned, each check with counts,
the before / after win table, patch path, not done.
