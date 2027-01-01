# G2: doctrines are campaign rules; implants are netrun-only and priced on top

Browser prototype task (NOT Godot). SOURCE OF RECORD: `docs/handoff/vs1/sheets/effects_by_class_2026-12-01.html`
(round 3; sections "Who affects what", "Doctrines", "Implants"). Rulings: `docs/DECISIONS.md` entries "Designer
review of the effects-by-class sheet, round 1" (scope per power source) and "... round 2" (5A, 6A, SCORCHED EARTH),
and "Designer rulings on the morning sheet" (A3 implants belong to one operative, A4 prices). Also read
`docs/handoff/vs1/briefs/V53_doctrine_root.md` (the cell layer), `C1_C3_builds_doctrines_both.md` and
`C4_implants_raid.md` (the scaffolding being retired), `docs/handoff/vs1/briefs/COMMON.md`. Budget: 180 minutes
wall. Page version: next after the base. NO win-rate benches: correctness checks only.

## Master lever `scope2` (CL, 1; 0 = the base page exactly)
### Part 1: doctrines (12, campaign rules only)
With `scope2` 1 a doctrine changes nothing inside a fight or a raid. The offer pool is the sheet's twelve:
OPEN SOURCE (one extra payload choice on every reward page) | LEAK (you see where the next raid comes from one step
earlier) | EARLY WARNING (the raid's wave preview shows one round further ahead) | CELL DISCIPLINE (after a raid each
benched operative gains half the XP of the best active one) | SCORCHED EARTH (a netrun can still start from a
disabled site, as if you owned it) | SUPPLY LINES (every runner picks a payload reward at the start of a netrun) |
DEEP BENCH (the bench holds one more operative) | SAFEHOUSE (one more operative can be active) | BLACK BUDGET (every
HQ action costs 2 credits less, at least 1) | HARDLINE (/root repairs cost half, rounded up) | ENTRENCH (stationing
or moving an operative between sites is free) | GHOST PROTOCOL (the first netrun after a raid adds no Heat).
- The C1 + C3 second halves and the old fight / raid effects of HARDLINE, ENTRENCH, GHOST PROTOCOL are off
  (`c1Net`, `c1Raid` treated as 0; old effects not applied). LEAK is a plain doctrine now (no combo rule); say what
  happens to the combo code path.
- Slots, milestones, pick 1 of 3, the cracked-wedge-switches-it-off rule: unchanged (the /root redesign is parked).
- Each rule: say in the report exactly which page rule it reads ("disabled site", "HQ action", "active operative",
  "one step earlier") and LIST as a reading to confirm wherever the page has no such concept or it is ambiguous.
  SAFEHOUSE must not add a RAID SLOT (designer ruling: raid slots are never added): it raises the active crew size
  only; if the page cannot separate the two, build it as data only (`needs: "ruling"`) and say so.
- Data: `cell_doctrine.json` rows for the twelve (new ids `new_1201: true`; `scope` CAMPAIGN; one `text` line; old
  text in `text_old`). Bots: same fixed pick order extended with the new ids at the end; say the order.
### Part 2: implants (netrun-only, carrier kept, priced on top)
- With `scope2` 1 no implant acts in a raid: the C4 raid halves are off, `raid_half` leaves the export rows
  (`scope` NETRUN for all 54), the raid card chips and the " Raid: ..." tooltip part are gone.
- The CARRIER rule stays (designer A3): an implant belongs to one operative and is active when that operative is the
  runner; a lost carrier's implants pass on as C4 built it. Show the carrier on the implant row.
- Prices (designer A4: "raise all implants above every other shop item (about 32-45 by value), then re-measure"):
  new `price_credits` 32-45 by the existing value order (state the mapping), old in `price_credits_old`; lever
  `implPrice2` (1; 0 = old prices). Re-measure only the COUNTS (bot campaigns, 8 seeds): implants per campaign, per
  netrun, per operative lifetime, before -> after, against the ruled 6-10 per lifetime and 1-3 per netrun. Report;
  do not tune.

## Checks and output
Own worktree under `D:/rc_tmp/g2` (branch `g2` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/g2/full.patch`. Goldens: campaign sets pinned `scope2: 0, implPrice2: 0`
in sources AND generated files (main 7, `campaigns_layout`, `campaigns_gap0`); fight / raid goldens must not change;
`golden_port` and export README env lines gain both at 0. `replay_golden.js` 0 mismatches on all four sets (port set
with the full README env line); the previous commit's goldens (git archive) replay clean with
`RC_LEVERS_CL='{scope2:0,implPrice2:0}'`; both fuzzers 10 x 300 clean with the levers on; every existing fixture
exits 0 (pin `scope2` 0 where a fixture tests the old doctrine faces or raid halves: c1, c4, cell); a new
`g2_fixture.js`: lever-0 identity against the base page; one check per doctrine (the campaign rule fires; nothing
in a fight or raid digest differs with the doctrine held); no implant changes a raid digest; prices; 10 x 300 random
campaigns with random doctrine picks. `TAG_CENSUS.md` regenerated; export README "G2"; ENGINE_ORDER.md section.
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 40 lines)
Per doctrine: the page rule it reads, built / data only; readings to confirm; implant counts before -> after;
replay counts; patch path; not done.
