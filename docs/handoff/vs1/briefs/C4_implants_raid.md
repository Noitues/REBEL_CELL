# C4: implants with a raid half, implant prices (gap drop, overnight)

Browser prototype task (NOT Godot). Read `docs/design/v2/TAG_SCHEMA_PLAN.md` ("Gap drops"), `docs/design/v2/
TAG_CENSUS.md` sections 5 and 6, the template `git show d1e51e68c:docs/design/power_template/TAG_TEMPLATE.md`
(sections 4, 5, 6; the implant row of section 4), `docs/design/v2/VS1_NEW_TONIGHT.md` ("2026-12-01 C2" is the model),
`docs/handoff/vs1/briefs/C2_talents_both.md` (previous drop: same shape, same checks), `docs/handoff/vs1/briefs/
COMMON.md`. Budget: 150 minutes wall. Page version: next after the base.
Designer rulings that bind: "Implants may have raid impacts" (may, not must: about a third of them); T4: an operative
gets 6-10 implants over its lifetime, 1-3 per netrun, and the implant is the most expensive shop item; implants
priced by value (2026-11-12); every build viable and countered; the corp never scales off the player's build; support
must not guarantee a hold; no unavoidable health loss; one short line per effect; US English.

## Master lever `implantRaid` (CL, 1; 0 = the base page exactly)
Measuring switch `c4Price` (1; 0 keeps today's implant prices and offer counts with the raid halves on). Every changed
id carries `new_1201: true` and a row in `VS1_NEW_TONIGHT.md` under "2026-12-01 C4": id | name | family | netrun
effect (unchanged) | raid half | price old -> new | new mechanic?

## What to build
1. About 18 of the 54 implants (spread over all 12 families, at least one per family that has a raid number; prefer
   the implants a build is named after) get `scope` BOTH and `applies_to` gaining RAID: a raid half on the SAME
   family, for the operative that carries the implant, using an EXISTING raid stat, state or lever (C2 and C1 + C3 did
   the mirror: an existing opening bonus in the fight). Size: one rule, or 10-25 % on one number. No new mechanic
   unless a family has no raid number at all; then list it and keep it to one rule. The netrun effect is untouched.
2. The raid half works for a stationed operative and is visible where the player meets it: one short line on the
   implant's tooltip and on the operative's raid card.
3. T4 prices and counts: measure first (bot campaigns, lever 0): implants gained per operative lifetime and per
   netrun, and the implant price against the dearest other shop item. If outside 6-10 / 1-3 / "most expensive",
   propose prices by value (an implant with a raid half costs more) and offer counts, applied only with `c4Price` 1.
4. Bots: say whether the implant valuation path sees the raid half; if not, add it to the same path.

## Measure (no retuning beyond the new numbers themselves)
`bench.js fights` OK deck t2 / t3a / t3b / boss, `bench.js shield` (6 rows, with one carried implant per row where
the bench allows), `bench.js campaign` 20 seeds at `implantRaid` 0 / 1 and `c4Price` 0. Campaign noise band at lever
0: about +-1 won, +-40 HQ damage (measured in C2); a move inside it is "no change". An implant that moves a table by
more than 5 points is listed with its number halved as the suggested fix. ONE bench process at a time.

## Checks and output
Own worktree under `D:/rc_tmp/c4` (branch `c4` off the base sha in the prompt); do not commit; `git add -N` new files;
`git diff HEAD --binary > D:/rc_tmp/c4/full.patch`. Goldens: fight and raid goldens re-recorded by the export only if
they change (say which and why); campaign sets pinned `implantRaid: 0` in sources AND generated files (main 7,
`campaigns_layout`, `campaigns_gap0`); `golden_port` and export README env lines gain `implantRaid:0`.
`replay_golden.js` 0 mismatches on all four sets (port set with the full README env line); the previous commit's
goldens replay clean with `RC_LEVERS_CL='{implantRaid:0}'`; both fuzzers 10 x 300 clean; `tag_check.js`,
`tag_reads_check.js`, `c1_fixture.js`, `c2_fixture.js`, `boss1_fixture.js`, `charge_fixture.js` exit 0;
`sequence_check.json` violations 0; a new `c4_fixture.js` (lever-0 identity, one check per raid half, the half is
gone when the operative is not in the raid, price switch). Census regenerated: implants with a raid half 0 -> about
18. Export README "C4" section; ENGINE_ORDER.md section for any new hook point. Do not delete untracked
`tests/fixtures/` content you did not create.

## Report (under 40 lines)
Table implant -> family -> raid half; T4 measured (per lifetime, per netrun, price rank) before -> after; new
mechanics; bench tables at lever 0 / 1; census before -> after; replay counts; patch path; not done.
