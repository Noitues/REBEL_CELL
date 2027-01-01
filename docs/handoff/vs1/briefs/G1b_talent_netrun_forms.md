# G1b: talent effects in the fight (netrun forms), remaining raid lines, the "active from talents" list

Browser prototype task (NOT Godot). Continues G1 (`docs/handoff/vs1/briefs/G1_talent_wheel2.md`: read it, its rules
and checks apply). SOURCE OF RECORD for every effect line: `docs/handoff/vs1/sheets/effects_by_class_2026-12-01.html`
(round 3 tables). What G1 built and did not: `tools/proto_web/export/ENGINE_ORDER.md` section AC and the export
README "G1" section; data `export/data/talent_wheel2.json`. Budget: 240 minutes wall. Page version: next after the
base. NO win-rate benches. Everything stays inside lever `wheel2` (0 = the page before G1, exactly).
Time note from G1: a replay set takes about 4 minutes, the export about 12: run the full export ONCE at the end,
use `--no-golden` and a filter while iterating, one process at a time.

## Readings ruled for you (prototype session defaults; list any you had to change)
- "Behind the target" (OVERPENETRATION netrun) = the next corp wedge on the far side of the target from the nearest
  wedge you own (walking away from your territory); if both sides tie, clockwise.
- "Beachhead" = the wedge you own at fight start.
- "One wedge further" (LONG SHOT, LONG ARM netrun) = one more step around the ring than the payload could reach.
- SECOND HOLSTER netrun: the player picks the payload on the operative page (a move); bots pick the first payload of
  the deck by id.
- A signature "hit" (for the +tag minors) = any damage instance the signature's rule added or changed.
- LONG ARM does nothing for a signature without a reach (G1 reading 1): keep, and show "no effect" on the sticker.
- EXTRA MAG / LONG ARM feed the core signature only (G1 reading 3): keep.
- QUICK DRAW raid: "acts on tick 0, before the corp moves" as the sheet says (G1 kept the old tick-1 action: change).

## Build, in this order (hand back what is complete and green if the budget ends)
1. **Fight hook layer.** One config `cfg.g1` built when the fight starts from the runner's wheel (never at page load)
   and read by the fight engine's existing hook points (hit modifiers, play / after play, cost, targeting, own
   wedge actions, takeover, charges, END TURN). Forecast must stay exact: every hook changes the forecast path and
   the result path through the same function.
2. **Signatures, netrun forms (12)**, each line of the sheet (OVERSEER: first POWER payload each fight costs 0;
   HAGGLER: street purchases cost 2 less for this runner).
3. **Majors, netrun forms and the raid lines G1 left** (QUICK DRAW, CHAIN RUNNER, OVERRIDE, FORTIFIER, PACK RAT
   netrun = a second, newly rolled payload reward after a normal fight; TRAINER raid = one more option whenever you
   choose an upgrade; the three bench majors' "while benched" rules). Lines that need bench assists stay data only
   (`needs: "assists"`): TRAINER netrun, the "its bench assist also" column.
4. **Minors, netrun forms and the raid lines G1 left** (EDGE, RELAY, STAR POWER, TRACER, ACID, SPIKE, and the rest of
   the table).
5. **"Active from talents" list** in the fight (runner's wheel) and in the raid (each stationed operative): name +
   the short line, only lines that apply in that mode; `g1_fixture` checks list = effects applied.
6. Player-facing sticker text = the sheet's line for the mode you are in, plus the other mode's line dimmed.

## Checks and output
Own worktree under `D:/rc_tmp/g1b` (branch `g1b` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/g1b/full.patch`. All checks of the G1 brief, plus the ones G1 skipped:
`g1_fixture.js` gains lever-0 identity against the base page (the page of commit 8bf53e419, via `git show`), one
check per signature / major / minor PER MODE through the real engine, forecast = result on every END TURN of 200
random fights with random full wheels, preview = result on 200 random raids with random full wheels; `wheel_fuzz`
must exercise legal-list talent moves (G1 saw 0: fix the fuzzer's move pick or the legal list); the previous commit's
goldens (git archive) replay clean with `RC_LEVERS_CL='{wheel2:0}'`. `TAG_CENSUS.md` regenerated. No fight / raid /
campaign golden may change (campaign sets stay pinned `wheel2: 0`).

## Report (under 45 lines)
Steps completed; per line that differs from the sheet, the sheet text and what was built instead and why; readings
changed; replay counts; patch path; not done.
