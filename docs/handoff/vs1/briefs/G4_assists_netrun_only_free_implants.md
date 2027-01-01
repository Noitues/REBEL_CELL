# G4: bench assists netrun-only; free implants capped at two per netrun

Browser prototype task (NOT Godot). Rulings: `docs/DECISIONS.md` entry "Designer rulings on the wheel / doctrine /
implant / assist readings (after G1c, G2, G3)" (items 8 and 10). State of the build: `tools/proto_web/export/
ENGINE_ORDER.md` sections AF (G2) and AG (G3), export README "G2", "G3", briefs `G2_...md`, `G3_class_bench_assists.md`,
`COMMON.md`. Budget: 150 minutes wall. Page version: next after the base. NO win-rate benches: correctness checks
only. A replay set takes about 4 minutes, the export about 12: full export ONCE at the end, one process at a time.

## Part 1: lever `assistRaid` (CL, default 0; 1 = G3 as built)
Designer: "I dont think I want active bench actions for raids, only in netrun combats". With `assistRaid` 0: no
assist move, panel, list row or bot use in a raid; the raid side of the MENDER / BANKER / FAST LEARNER assist riders
is off; `assists.json` raid lines move to `raid_old` and rows say `scope: NETRUN`; talent texts for the three riders
keep only the netrun clause (old text in `text_old`). The netrun side is unchanged. The G3 raid code stays behind
the lever.

## Part 2: lever `implFree2` (CL, default 1; 0 = the base page exactly)
Designer: "Only free implants should be two per netrun, one potential event or stash and the final boss. But we
replace the boss reward implant for some tier levels with doctrines or talent sheets".
- FIRST list every place the page hands out an implant without payment today (street fight rewards, elites, events,
  stashes, bosses, recruit pairs, raid rewards, HQ / Mainframe, safety nets, level-ups ...) with its code path.
- With `implFree2` 1, per netrun (one street run): at most ONE free implant from an event or a stash (the first such
  offer that appears; a street with no event or stash gives none: do not add one), and ONE from the street's final
  boss. Where that boss already pays a doctrine pick or a talent sheet at its tier, that reward REPLACES the implant
  (state which tiers that is on the page today; do not invent a new tier table: list it as a reading). Every other
  free implant source inside a netrun gives its non-implant reward only (say what each falls back to; never an empty
  reward page). Shops and paid offers are untouched. The recruit pair "an operative with an implant" at campaign
  start and on recruit is NOT a netrun reward: leave it and list it as a reading.
- Raid rewards hand out no implant with the lever on (implants are netrun-only since G2); say what they pay instead.
- Re-measure COUNTS only (bot campaigns, as many of 8 seeds as fit in 25 minutes, one process): free implants per
  netrun (must be 0-2), bought per campaign, per operative lifetime mean and max, before -> after. Report; no tuning.

## Checks and output
Own worktree under `D:/rc_tmp/g4` (branch `g4` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/g4/full.patch`. Goldens: campaign sets pinned `implFree2: 0,
assistRaid: 0` in sources AND generated files (they are already `assist2: 0`); fight / raid goldens must not change;
`golden_port` and export README env lines gain `implFree2:0` (and `assistRaid:0`). `replay_golden.js` 0 mismatches on
all four sets; the previous commit's goldens replay clean with `RC_LEVERS_CL='{implFree2:0}'`; both fuzzers (G3=1)
10 x 300 clean with the levers at default; every existing fixture exits 0 (g3_fixture pins `assistRaid` 1 for its
raid checks and gains checks that at 0 no raid assist move is legal and no raid digest differs). New `g4_fixture.js`:
lever-0 identity against the base page; over 10 x 300 random campaigns no netrun grants more than 2 free implants,
never 2 from the same kind of source, none from a raid; a boss tier that pays a doctrine / talent sheet pays no
implant; no reward page is empty. Export README "G4"; ENGINE_ORDER.md section; `docs/design/v2/VS1_NEW_TONIGHT.md`.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 35 lines)
The list of free-implant sources and what each does now; boss tiers reading; counts before -> after; replay counts;
patch path; not done.
