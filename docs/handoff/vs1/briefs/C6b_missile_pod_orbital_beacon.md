# C6b: the two raid weapons C6 left out (micro-missile pod, orbital beacon)

Browser prototype task (NOT Godot). Read first: `docs/handoff/vs1/briefs/COMMON.md`,
`docs/handoff/vs1/briefs/C6_weapons_on_axes.md` (the method this drop repeats),
`docs/design/v2/VS1_NEW_TONIGHT.md` section "2026-12-01 C6" (the 21-row mapping: rows 7 and 20 say "not built"),
`tools/proto_web/export/ENGINE_ORDER.md` (the C6 section and the last section AI), `docs/design/v2/TAG_READS.md`.
Budget: 150 minutes wall. Page version: next after the base. NO win-rate benches (ruling B6) and no raid tuning
(ruling B3): correctness checks only. A replay set takes about 4 minutes, the export about 12: full export ONCE at
the end, strictly one node process at a time. This checkout is CRLF: run the export on an LF copy of the page
(`HTML=D:/rc_tmp/c6b/page_lf.html node tools/proto_web/export/export_proto.js`).

## What to build, lever `weaponC6b` (CL, 1; 0 = the base page exactly: neither weapon offered, no new state)
Both are raid weapons docked on an operative like the C6 weapons: machines and devices only, no people, one unique
effect each, stats set beside the sibling of the same role at the same star (say which sibling), numbers as levers in
`levers.json` raid rows, rows tagged `new_1201: true`, merge / star rules exactly as the C6 weapons.

1. **Micro-missile pod** (idea 7; C6 said "needs SPLIT and a FLYING rule").
   - Unique effect: SPLIT. One salvo of `podMissiles` small missiles, each seeking a DIFFERENT target in reach
     (nearest first, ties by unit id); with fewer targets than missiles the spare ones are lost, never stacked on one
     unit (state it). EXPLOSIVE, the existing damage-type step applies per missile.
   - FLYING: read what the page already has for flying / airborne corp units (C5 axes). If a FLYING rule exists, the
     pod is strong vs FLYING through the existing strong_vs mechanism. If none exists, do NOT invent a unit or a
     movement rule: add the tag to the vocabulary and the weapon row only, and say so in the report.
2. **Orbital beacon** (idea 20; C6 said "DELAYED needs a charge state on a cell").
   - Unique effect: DELAYED. The carrier marks one cell (target choice deterministic: the cell on the raid path that
     the forecast says holds the most corp hp when the strike lands; ties by cell id; state the rule). The cell holds
     a visible charge state for `beaconDelay` ticks, then the strike hits that cell and its neighbours
     (`beaconRadius`) whoever stands there then. It never retargets. One charge at a time per beacon.
   - The existing BEACON device (reveals STEALTH) keeps its name: give this weapon a different id and display name
     (for example ORBIT / "Strike Marker") so the two cannot be confused; say what you chose.
   - The raid forecast stays exact: preview = result with a charge pending across ticks, across a save / load, and
     when the carrier dies before the strike lands (rule: the strike still lands; state it).

## Not in this drop
No new corp units, no netrun cards, no other weapon, no tuning of existing numbers, no art. No raid slot is added.

## Checks and output
Own worktree under `D:/rc_tmp/c6b` (branch `c6b` off the base sha in the prompt); do not commit; `git add -N` new
files; `git diff HEAD --binary > D:/rc_tmp/c6b/full.patch`. Goldens: raid and campaign sets pinned `weaponC6b: 0`
in sources AND generated files; fight goldens must not change; `golden_port` and export README env lines gain
`weaponC6b:0`. `replay_golden.js` 0 mismatches on all four sets; the previous commit's goldens replay clean with
`RC_LEVERS_CL='{weaponC6b:0}'`; both fuzzers (`G3=1`, 10 x 300) clean with the lever on; every existing fixture
exits 0 (known reds on the base, not yours: raid, raid_plan, route). New `c6b_fixture.js`: lever-0 identity against
the base page; SPLIT never puts two missiles of one salvo on one unit; DELAYED lands on the marked cell after exactly
`beaconDelay` ticks, hits a unit that walked in and misses one that walked out; carrier death; save / load mid
charge; forecast = result on 200 seeded raids with each weapon equipped; determinism (same seed twice = same
stream). Mapping rows 7 and 20 in VS1_NEW_TONIGHT.md updated, new section "C6b" there with both rows (id | name |
one-line look | axes | unique effect | readings to confirm); `weapons` export rows; `TAG_CENSUS.md` regenerated;
export README "C6b"; ENGINE_ORDER.md section AJ; TAG_READS.md rows for SPLIT, DELAYED (and FLYING if read).
Do not delete untracked `tests/fixtures/` content you did not create.

## Report (under 30 lines)
Both rows (id, name, look, axes, stats, sibling); what FLYING turned out to be; the target and timing rules as
built; readings to confirm; replay counts; patch path; not done.
