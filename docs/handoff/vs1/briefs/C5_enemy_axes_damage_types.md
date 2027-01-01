# C5: enemy axes live, damage types and tags that matter (gap drop, overnight; RAID side)

Browser prototype task (NOT Godot). Read `docs/design/v2/TAG_SCHEMA_PLAN.md` ("Gap drops"), `docs/design/v2/
TAG_CENSUS.md` section 4 (the UNANSWERED table), the template `git show d1e51e68c:docs/design/power_template/
TAG_TEMPLATE.md` section 2 (damage types, damage tags, enemy body / behavior / defense numbers: read all of it, it is
the rule text for this drop) and `.../ADDENDUM_v1_1.md`, `tools/proto_web/export/data/enemies.json` and `tags.json`,
`docs/design/v2/VS1_NEW_TONIGHT.md` ("2026-12-01 C4" is the model), `docs/handoff/vs1/briefs/C4_implants_raid.md`
(previous drop: same checks), `docs/handoff/vs1/briefs/COMMON.md`. Budget: 180 minutes wall. Page version: next after
the base.
Designer rulings that bind: the template is the vocabulary ("tag template before depth"); the designer asked "how
damage is affected by shields"; the corp never scales off the player's build (waves are fixed data, never picked
against the roster); raids are exact and deterministic (preview = result, wave preview shows what comes); every
build viable and every build countered; support must not guarantee a hold; raid slots never added; no people in art
(units are machines, drones, vehicles); one short line per effect; US English; Solace only.

## Three levers (CL; each 1; all three at 0 = the base page exactly)
- `dmgTypeRule`: a weapon's `damage_type` and `damage_tags` change damage by the target's defense and body, exactly as
  the template's tables say (ARMOR n cuts KINETIC hits, ENERGY ignores ARMOR, AP halves ARMOR, EXPLOSIVE area, and the
  strong / weak columns). Multipliers are levers (`dtStrongPct` 150, `dtWeakPct` 50 as defaults, unless the template
  gives a number). Every existing weapon already has a type and tags in the data: use them, change none.
- `shieldRule`: SHIELD n is a pool that absorbs hits before integrity; PIERCE passes it; ENERGY is absorbed more
  (lever), DISRUPT breaks it; it does not regrow unless the unit says so.
- `behaviorRule`: the behaviors STEALTH (hidden until within N cells of an operative or revealed), SLOW, SWARM (comes
  in a pack, light bodies) exist as unit rules, and at most FOUR new Solace units carry them, one each for SHIELD,
  STEALTH, SLOW, SWARM (ids, names, one-line look, body / behavior / defense on the template axes; machines only).
  They enter the fixed wave tables at stated Heat bands replacing existing units one for one (same wave budget);
  the wave preview names them. With `behaviorRule` 0 the wave tables are the old ones.
Every new or changed id carries `new_1201: true` and a row in `VS1_NEW_TONIGHT.md` under "2026-12-01 C5".

## Must hold
- Preview = result for every weapon against every unit (the exact forecast); the raid card and the unit tooltip show
  the type interaction in one short line or icon ("ENERGY: ignores armor"), no table.
- Every enemy value in census section 4 ends ANSWERED by at least two existing player objects of different families,
  or is listed as still open with the reason (the weapon drop C6 comes next and may be named as the answer; say which
  weapon idea of template section 7).
- No build ends with zero answer to a new unit: run the six role lines of `bench.js shield` against each new unit
  alone and list any line that cannot kill it at all.
- Bots: the raid placement bot reads strong / weak through the same power estimate it uses today; say what changed.

## Measure (no retuning beyond the new numbers themselves)
`bench.js shield` (6 rows x Heat 25 / 50 / 75 / 100) with (0,0,0), each lever alone, and (1,1,1); `bench.js campaign`
20 seeds at (0,0,0) and (1,1,1) (noise band: about +-1 won, +-40 HQ damage); `bench.js fights` once at (1,1,1) to
confirm fights do not move. A unit or a type pairing that moves a shield cell by more than 10 points is listed with
its number halved as the suggested fix. ONE bench process at a time.

## Checks and output
Own worktree under `D:/rc_tmp/c5` (branch `c5` off the base sha in the prompt); do not commit; `git add -N` new files;
`git diff HEAD --binary > D:/rc_tmp/c5/full.patch`. Goldens: RAID goldens will change at lever 1: re-record them by
the export and ALSO keep the old ones replaying: the previous commit's goldens (extract with `git archive`) must
replay clean with `RC_LEVERS_CL='{dmgTypeRule:0,shieldRule:0,behaviorRule:0}'`; say how many files were re-recorded
and why each class changed. Campaign sets pinned to the three levers at 0 in sources AND generated files (main 7,
`campaigns_layout`, `campaigns_gap0`); `golden_port` and export README env lines gain the three at 0.
`replay_golden.js` 0 mismatches on all four sets (port set with the full README env line); both fuzzers 10 x 300
clean; `tag_check.js`, `tag_reads_check.js`, `c1_fixture.js`, `c2_fixture.js`, `c4_fixture.js`, `boss1_fixture.js`,
`charge_fixture.js` exit 0; `sequence_check.json` violations 0; a new `c5_fixture.js` (lever-0 identity; one check
per type x defense pairing; shield pool order; PIERCE; stealth reveal distance; preview = result on 10 x 300 random
raids with the new units). Census regenerated: UNANSWERED 6 -> 0 or each one explained; the empty behavior cells
filled. `enemies.json` gains the new rows on the frozen field names (`object_type`, `strong_vs`, `answered_by_*`,
...; do not rename old fields). Export README "C5" section; ENGINE_ORDER.md section for the damage pipeline order
(type multiplier, armor, shield, integrity). Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 45 lines)
The damage pipeline in order, in five lines; the type x defense table as built; the four units (id, name, one-line
look, axes, where they enter the waves); census section 4 before -> after; lines with no answer; bench tables;
goldens re-recorded; replay counts; patch path; not done.
