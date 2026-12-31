# C2: talents act in both modes (gap drop, overnight)

Browser prototype task (NOT Godot). Read `docs/design/v2/TAG_SCHEMA_PLAN.md` ("Gap drops", "my calls"),
`docs/design/v2/TAG_CENSUS.md` sections 5 and 6, the template `git show d1e51e68c:docs/design/power_template/
TAG_TEMPLATE.md` (sections 4, 5, 6) and `.../ADDENDUM_v1_1.md` section 4, `docs/design/v2/VS1_NEW_TONIGHT.md` (format;
the "2026-12-01 C1 + C3" heading is the model), `docs/handoff/vs1/briefs/C1_C3_builds_doctrines_both.md` (the previous
drop: same shape, same checks), `docs/handoff/vs1/briefs/COMMON.md`. Budget: 180 minutes wall. Page version: next
after the base.
Designer rulings that bind: "Talents and Doctrines should affect raids and netruns"; K5: an ACTIVE operative's talent
is worth 50-100 % (of the thing it grows), a BENCHED operative's 5-10 %; T3: 2-3 SIGNATURE talents per class are the
class core; every build viable and every build countered; the corp never scales off the player's build; no
unavoidable health loss; support must not guarantee a hold; one short line per effect; US English.
OVERNIGHT default (designer to confirm): MAJOR talents multiply one number, MINOR talents add a flat amount,
SIGNATURE talents change one rule.

## Master lever `talentBoth` (CL, 1; 0 = the base page exactly)
Plus measuring switches `c2Net` / `c2Raid` (1; read only with `talentBoth` 1; 0 drops the NEW netrun / raid faces).
Every changed id carries `new_1201: true` in the export and a row in `VS1_NEW_TONIGHT.md` under "2026-12-01 C2":
id | name | family | tier | netrun face | raid face | new mechanic?

## What to build
1. All 48 talents get `scope` BOTH: one family, a netrun face and a raid face (`IF_SCOPE` only where they differ).
   Keep today's effect as one face. The missing face uses an EXISTING stat, state or lever of the other mode on the
   same family (C1 + C3 did this for doctrines: opening bonus in a fight, a raid lever). No new mechanic unless a
   family has no number at all in the other mode; then list it as "new mechanic" and keep it to one rule.
2. `grower_tier`: every talent is SIGNATURE, MAJOR, MINOR or SEAM. 2-3 SIGNATURE per class (the class core, T3);
   pick them from what exists and say why in one line each.
3. K5 bench face: a talent on a BENCHED operative gives 5-10 % of its active value in both modes (`IF_BENCHED`
   filter). One lever `benchTalentPct` (default 10). The active value must sit inside 50-100 % of the number it grows
   (starter attack / the weapon's base stat); list every talent outside the band with old -> proposed, apply the
   proposal only behind the lever.
4. Bots value the new faces through the path they already use for talents; say what changed there (or that nothing
   did).

## Measure (no retuning beyond the new numbers themselves)
`bench.js fights` OK deck t2 / t3a / t3b / boss, `bench.js shield` (6 rows), `bench.js campaign` 20 seeds, each with
`talentBoth` 0 and 1 (and the two ablations for the campaign). First measure the campaign noise band: lever 0 run
twice with different seed sets of 20; state it beside the table. A talent that moves a table by more than 5 points is
listed with its number halved as the suggested fix. ONE bench process at a time.

## Checks and output
Own worktree under `D:/rc_tmp/c2` (branch `c2` off the base sha in the prompt); do not commit; `git add -N` new files;
`git diff HEAD --binary > D:/rc_tmp/c2/full.patch`. Goldens: fight and raid goldens re-recorded by the export only if
they change (say which and why); campaign sets pinned `talentBoth: 0` in sources AND generated files (main 7,
`campaigns_layout`, `campaigns_gap0`); `golden_port` README env line gains `talentBoth:0`. `replay_golden.js` 0
mismatches on all four sets (the port set with the full env line from the export README); the previous commit's
goldens replay clean with `RC_LEVERS_CL='{talentBoth:0}'`; both fuzzers 10 x 300 clean; `tag_check.js`,
`tag_reads_check.js`, `c1_fixture.js`, `boss1_fixture.js`, `charge_fixture.js` exit 0; `sequence_check.json`
violations 0; a new `c2_fixture.js` (lever-0 identity, one check per face family, bench face = pct of active).
Census regenerated: talents in both modes 1 -> 48 (or each remaining one explained). Export README "C2" section;
ENGINE_ORDER.md section for any new hook point. Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 40 lines)
Per class: its SIGNATURE talents; a table family -> netrun face / raid face pattern with the talent count; talents
outside the K5 band; new mechanics; the three bench tables at lever 0 / 1 with the noise band; census before ->
after; replay counts; patch path; not done.
