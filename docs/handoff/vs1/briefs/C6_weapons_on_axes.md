# C6: the weapon ideas on the axes, a VIRUS weapon, roles TRAP and RATE (gap drop, overnight; RAID side)

Browser prototype task (NOT Godot). Read the template `git show d1e51e68c:docs/design/power_template/TAG_TEMPLATE.md`
section 7 (the 20 ideas table: it is the content list for this drop) and section 2 (types, tags, states),
`.../ADDENDUM_v1_1.md`, `docs/design/v2/TAG_CENSUS.md` (sections 1, 2, 4), `tools/proto_web/export/data/weapons.json`,
`tools/proto_web/export/ENGINE_ORDER.md` section AA (the C5 damage pipeline), `docs/design/v2/VS1_NEW_TONIGHT.md`
("2026-12-01 C5" is the model), `docs/handoff/vs1/briefs/C5_enemy_axes_damage_types.md` (previous drop: same checks),
`docs/handoff/vs1/briefs/COMMON.md`. Budget: 180 minutes wall. Page version: next after the base.
Designer rulings that bind: the 20 ideas are SUGGESTIONS placed through the template, not a content order; weapons
are drafted and merged, weapon inventory with manual merges; class = weapon type + card type synergy; broken builds
are wanted but every build is countered; operative role synergies first; raid slots never added; support must not
guarantee a hold; the corp never scales off the player's build; exact forecast (preview = result); no people in art;
one short line per effect; US English. AP reading: the template's (AP ignores armor, `dtApPct` 100) stays.

## Master lever `weaponC6` (CL, 1; 0 = the base page exactly: no new weapon is offered, no new state exists)
## What to build
1. A mapping table, all 20 ideas + the VIRUS weapon: idea -> the EXISTING weapon that already is it (most of the
   kinetic ones: say which and whether its tags already match), or NEW. Do not build a second copy of an existing
   weapon; where an existing weapon only lacks a tag from the idea's row, add the tag behind the lever.
2. Build the NEW ones that fill a census hole first, at most TEN new weapon rows in total, in this order of need:
   EMP (ENERGY + DISRUPT; answers ROBOT, VEHICLE, SHIELD), the VIRUS weapon (CORRODE; ROBOT, VEHICLE), a PIERCE
   weapon if none exists (railgun; SHIELD), sonic (SONIC aura; RANGED, SHIELD, SWARM), cryo (CRYO; FAST), thermite
   (BURN, TRAP, DOT), tesla (ENERGY CHAIN), prism laser (RAMP fire pattern), then any others of the list while the
   budget holds. Each: id, name, family, role, fire pattern, damage type, tags, strong_vs, applies (state), stats
   beside the existing weapon of the same role at the same star (within +-15 % of its damage per tick before the
   type step), one short tooltip line, star scaling in the existing shape, merge rule unchanged.
3. Roles TRAP and RATE exist as weapon roles (a placed thing that fires when stepped on / a fast low-damage
   weapon), with at least two weapons each (existing ones may be re-roled behind the lever if they already behave so),
   and the class / role synergy tables know them.
4. States the new weapons apply (DISRUPTED, STUNNED, FROZEN / SLOWED, BURNING, and only those the built weapons
   need): one rule each, lifetime in ticks, shown on the unit; each has a `state_id`, `state_holder` UNIT, and an
   `answered_by_*` or a reader so the census does not gain an ORPHAN.
5. New weapons enter the same offer path as existing ones (draft, shop, rewards) with the existing rarity logic; say
   how offer odds for the old weapons change (dilution) in one line with numbers.
6. Bots: the placement bot uses the exact forecast, so nothing should change; confirm. The draft bot must be able to
   pick the new weapons through its existing valuation.
7. C5 leftover, behind the same lever: a TURRET-type asset reveals STEALTH units within the stealth reveal distance
   (the assets-only defense could not kill a Shade Rover or a Crawler at all).
Every new or changed id carries `new_1201: true` and a row in `VS1_NEW_TONIGHT.md` under "2026-12-01 C6", and the
REPORT lists every new weapon as: id | name | one-line look (machines and devices only, no people) for art routing.

## Measure (no retuning beyond the new numbers themselves)
`bench.js shield` six rows x four Heats at lever 0 and 1 (20 seeds; a cell is 5 points per raid); each new weapon
alone on the reference line against each of the 14 units (kills / 10) as one table, so every weapon has a job and
none is best against everything; `bench.js campaign` 20 seeds at 0 and 1 (noise: +-1 won, +-40 HQ damage; the base
is already 14 won with C5 on, above the 10-20 % target: report, do not tune). A weapon that beats the best existing
weapon of its role by more than 25 % against 8 or more of the 14 units is listed with its number cut as the suggested
fix. ONE bench process at a time.

## Checks and output
Own worktree under `D:/rc_tmp/c6` (branch `c6` off the base sha in the prompt); do not commit; `git add -N` new files;
`git diff HEAD --binary > D:/rc_tmp/c6/full.patch`. Goldens: raid and campaign goldens are recorded with fixed
scenarios; they must NOT change unless an offer roll moves (say which and why; campaign sets are pinned `weaponC6: 0`
in sources AND generated files: main 7, `campaigns_layout`, `campaigns_gap0`); `golden_port` and export README env
lines gain `weaponC6:0`. `replay_golden.js` 0 mismatches on all four sets (port set with the full README env line);
the previous commit's goldens replay clean with `RC_LEVERS_CL='{weaponC6:0}'`; both fuzzers 10 x 300 clean;
`tag_check.js`, `tag_reads_check.js`, `c1_fixture.js`, `c2_fixture.js`, `c4_fixture.js`, `c5_fixture.js`,
`boss1_fixture.js`, `charge_fixture.js` exit 0; `sequence_check.json` violations 0; a new `c6_fixture.js` (lever-0
identity against the base page; preview = result for every new weapon x 14 units; each state's lifetime; TRAP fires
once per step-on; RAMP ramps; 10 x 300 random raids with the new weapons drafted). Census regenerated: UNANSWERED
3 -> 0, ORPHAN count before -> after, FUSE raid reader and MOMENTUM raid maker lines if a weapon fills them. Export
README "C6" section; ENGINE_ORDER.md section for the state timing. Do not delete untracked `tests/fixtures/` content
you did not create.

## Report (under 50 lines)
The 21-row mapping (idea -> existing id | NEW id | not built); the new weapon list for art (id | name | look); states
added; the weapon x unit kill table; bench tables; census before -> after; replay counts; patch path; not done.
