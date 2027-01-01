# FX1: AUTOCLAVE as ruled, three name reads move to tags (designer rulings 2026-12-01)

Browser prototype task (NOT Godot). Read `docs/DECISIONS.md` entry "2026-12-01: Designer rulings on the morning
sheet" (grep the heading; B1, B2, B5 are this task), `docs/design/campaign_b/HQ_BOSSES.md` section 1,
`tools/proto_web/export/ENGINE_ORDER.md` section W (AUTOCLAVE) and V (tag reads), `docs/design/v2/TAG_READS.md`,
`tools/proto_web/export/tag_reads_check.js`, `docs/handoff/vs1/briefs/COMMON.md`. Budget: 120 minutes wall. Page
version: next after the base. No win-rate benches (designer B6): correctness checks only.

## Part 1: AUTOCLAVE (master lever `bossProto` stays; new lever `boss1Ruled` CL 1, 0 = the base page exactly)
Designer's words: "#2 can quarantine yours, and does not need to leave two open. Players should plan on quarantining
their own so the corp ones are open. #5 ... for autoclave its just a take over the wheel wins. So core can only be
hit in the open part means I can only damage/take the non-quaratined wedges, and when I take them all we win."
1. Quarantine picks from ALL wedges in its fixed order (step 5 around the ring), the player's included; a sealed
   player wedge does nothing (does not fire, cannot be targeted by either side, its statuses hold) exactly like a
   sealed corp wedge. The "leaves at least two corp wedges open" and "never seals the last one" rules are removed.
   The outline preview (next three outlines) shows player wedges too.
2. No special core rule: the win is owning every wedge; only non-sealed wedges can be damaged or taken. Remove the
   "every second outline starts with the CORE" phase 3 rule and anything that treats the core as a health pool.
   State what ends the fight if the last corp wedges are all sealed (the player waits a turn: say so; there must be
   no dead end: prove with the fixture that some legal move or END TURN always exists and the fight can still end).
3. BLOCK stays hard-countered (the barrier still strips the player's guard): change nothing there.
4. Readings 1, 3, 4 stand (barrier between the 2 and 3 o'clock wedges; phases at 4 and 8 owned; phase 3 seal 1 turn).
5. Update `HQ_BOSSES.md` section 1 (rewrite the Prototype readings paragraph: ruled items lose "mine"),
   `boss_autoclave.json`, the scenario view, ENGINE_ORDER section W, `boss1_fixture.js` (new checks: a player wedge
   gets sealed; no two-open rule; forecast = result on every END TURN; no dead end over 30 seeds x 6 builds with a
   random-legal-move player).

## Part 2: three name reads follow the tag (lever `tagReads2` CL 1, 0 = the base page exactly)
Designer: "B5: B. If we are getting interactions we don't want, we should consider new tags".
1. Raid chain combos: BLOCK and MEND are one GUARD group (they chain together).
2. SKEET hits everything with body / behavior FLYING (so the EMP Drone too).
3. SOFTSPOT, DEADLOCK, CORDON count as disable cards for every "disable" payoff (they are JAM cards).
For each: the read moves from the name list to the tag in the engine; `TAG_READS.md` and `tag_reads_check.js` rows
move from DIFF to SAME; list every OTHER object whose behavior changes as a side effect (the designer wants to see
unwanted interactions so a new tag can be considered): name, before, after, one line each.

## Checks and output
Own worktree under `D:/rc_tmp/fx1` (branch `fx1` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/fx1/full.patch`. Goldens: the 3 boss1 fight goldens are re-recorded (say
so); raid / fight goldens that change under `tagReads2` 1 are re-recorded and named with the reason; campaign sets
pinned `boss1Ruled: 0, tagReads2: 0` in sources AND generated files (main 7, `campaigns_layout`, `campaigns_gap0`);
`golden_port` and export README env lines gain both at 0. `replay_golden.js` 0 mismatches on all four sets (port set
with the full README env line); the previous commit's goldens (git archive) replay clean with
`RC_LEVERS_CL='{boss1Ruled:0,tagReads2:0}'`; both fuzzers 10 x 300 clean; `tag_check.js`, `tag_reads_check.js`,
`c1`, `c2`, `c4`, `c5`, `c6`, `boss1`, `charge` fixtures exit 0; `sequence_check.json` violations 0. Export README
"FX1" section. Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 30 lines)
What the quarantine does now in five lines; the dead-end proof; goldens re-recorded and why; the side-effect list of
part 2; replay counts; patch path; not done.
