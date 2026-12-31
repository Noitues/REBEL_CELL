# C1 + C3: every object gets a build; cell doctrines act in both modes (gap drop, overnight)

Browser prototype task (NOT Godot). Read `docs/design/v2/TAG_SCHEMA_PLAN.md` ("Gap drops"), `docs/design/v2/
TAG_CENSUS.md` sections 3 and 5, the template `git show d1e51e68c:docs/design/power_template/TAG_TEMPLATE.md`
(sections 1, 2B, 4, 5, 6) and `.../ADDENDUM_v1_1.md` section 4 (reader shapes), `docs/design/v2/VS1_NEW_TONIGHT.md`
(the list format), `docs/handoff/vs1/briefs/COMMON.md`. Budget: 150 minutes wall. Page version: next after the base.
Designer rulings that bind: "Talents and Doctrines should affect raids and netruns"; every build viable and every
build countered; the corp never scales off the player's build; no unavoidable health loss; support must not guarantee
a hold; no walls of text (one short line per effect); US English.

## Master lever `gapC1` (CL, 1; 0 = the base page exactly)
Everything below reads its old data at 0. Every changed or new id carries `new_1201: true` in the export and a row in
`VS1_NEW_TONIGHT.md` under a new heading "2026-12-01 C1 + C3": id | name | family | what the player sees in a
netrun | what the player sees in a raid | art needed | new mechanic?

## C1: the 15 objects with no build (census section 3)
Each gets one family (or two) and at least one partner that already exists, using only the hook vocabulary (template
section 5 + addendum). Prefer giving the object a READER shape (it counts or reacts to its family's scaler) over a
bigger number.
- Cards DEFRAG, SWEEP; unique U_DEAD; implant PILOTLIGHT (it is a SURGE / FIRE item: tag it, add it to the FIRE
  build's implant list in the data, no rule change).
- Talents W_CHAIN, W_EDGE, W_TRIGGER, W_WRECK.
- The 7 cell doctrines (with C3 below).
If an object is fine as it is and only lacks the tag, tag it and say so: do not invent an effect to justify a tag.

## C3: the 7 cell doctrines act in both modes
CELL_DISCIPLINE, ENTRENCH, GHOST_PROTOCOL, HARDLINE, LEAK, OPEN_SOURCE, SCORCHED_EARTH. Each states ONE family (or
campaign tag) effect with a netrun face and a raid face (template section 6: `IF_SCOPE` only where the faces differ).
Bounds (template section 4): 10-25 % on one number, or one rule. Keep what each doctrine does today as one of its two
faces wherever today's effect is in bounds; add the missing face on the same family. `scope` becomes BOTH for all 7.
SCORCHED_EARTH: the designer asked for a rework (K3); propose one in the same shape and mark it clearly as a
proposal. Bots must value the new faces (same valuation path they use for doctrines today).

## Measure (no retuning tonight beyond the new numbers themselves)
`bench.js fights` OK deck at t2 / t3a / t3b / boss and `bench.js shield` (6 rows) and `bench.js campaign` 20 seeds,
each with `gapC1` 0 and 1. A doctrine that moves a table by more than 5 points is listed with its number halved as
the suggested fix (do not iterate further).

## Checks and output
Own worktree under `D:/rc_tmp/c1` (branch `c1` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/c1/full.patch`. Goldens: fight and raid goldens re-recorded by the export
only if they change; campaign sets pinned `gapC1: 0` in sources AND generated files (main 7, `campaigns_layout`,
`campaigns_gap0`); `golden_port` README env line gains `gapC1:0`. `replay_golden.js` 0 mismatches on all four sets;
the previous commit's goldens replay clean with `RC_LEVERS_CL='{gapC1:0}'` (extract with `git archive`); both fuzzers
10 x 300 clean; `tag_check.js` and `tag_reads_check.js` exit 0; `sequence_check.json` violations 0. Census
regenerated: objects with no build 15 -> 0 (or each remaining one explained), doctrines in both modes 0 -> 7.
Export README "C1 + C3" section; ENGINE_ORDER.md section for any new hook point.

## Report (under 40 lines)
Per object: family, netrun face, raid face, old -> new in one line each; new mechanics (should be none); the three
bench tables at lever 0 / 1; census before -> after; replay counts; patch path; not done.
