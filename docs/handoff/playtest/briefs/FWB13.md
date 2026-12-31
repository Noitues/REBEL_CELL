# FWB13 (B5c): four-wedge core sync to export v21 - the 14 uniques as cards, QUICK DRAW / RESONANCE / LONG SHOT as rules

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-fw @ 7e4ab8e50 (FWB12). Work on a NEW branch port-fw-v21 in a NEW worktree D:/rc_tmp/fwb13/wt (port-fw stays
checked out at D:/rc_tmp/fwmerge/wt for the designer's B6 playtest: never touch, check out or commit in that worktree).
Pattern: FWB10 / FWB11 commits + DECISIONS entries.
Export: claude/four-wedge-proto-abf076 @ 8fa97d8e3, tools/proto_web/export_fourwedge (README; ENGINE_ORDER.md section H is
the spec; DECISIONS there 2026-12-07 "All ok, build"). Read with `git show` / `git archive`; never check that branch out.
Re-run tools/import_fw; never hand-edit generated content.
What landed (four-wedge session):
1. 85 cards: 14 uniques (rarity Q) + dead card GLITCH (rarity J, never offered). data/uniques.json: card id, line, cost,
   cost_when (deck / play), adds_card. talents.json: QUICK DRAW, RESONANCE, LONG SHOT are FIGHT rows now.
2. Digest still 25 fields; a unique in the deck shows as UQ_<card> in the perk field. New non-digest field s.sn (null
   outside SEND IT). New turn counters r<slot>, R<slot>, u<slot>, ul0, twin.
3. Goldens: 74 fights / 1459 steps; the last 14 are _unique_<card>; file numbers shifted: re-read index.json.
Items:
1. Import + schema (unique card rows, cost_when, adds_card, GLITCH; schema_smoke + DECISIONS line per change).
2. Rules per section H: the 14 uniques, GLITCH, the three majors, the new counters and s.sn.
3. Golden 74/74 end states, 1459/1459 steps; perks_proven still holds; forecast = result with uniques.
4. Campaign side (ours): taking a unique whose adds_card is set also adds GLITCH to the operative's deck (FwStreetAdapter
   / the deck seam, one place); implant order in the adapter's perks list is the operative's implant acquisition order
   (DEAD AIR switches off the first in that list): make it deterministic and tested. Uniques stay unoffered in the
   campaign reward pools (offering them is a later slice); say so in DECISIONS.
5. FwWheelModel / FwSenditPlayer pass through anything new (no view work; tell if a card face is missing: uniques and
   GLITCH will be placeholders, list them).
6. DECISIONS "2026-12-07 FWB13"; note the open name clash: unique FIRST STRIKE vs counter enemy FIRST STRIKE (designer).
Owns / Not: as FWB11 + FwStreetAdapter for item 4. Not: Takeover internals, reward pools.
Done when: `check.py pre --base 7e4ab8e50` green; `python tools/run_tests.py --select test_fwb` 0 failing; switch-OFF
street / campaign / takeover tests still pass.
Stop when: 2.5 h or 140k context -> commit, HANDOFF with what is left. A golden that disagrees after 2 attempts: report
fight, step, field, card; continue with the others.
Report: the RESULT block of common.md, <= 15 lines, with the branch head sha.
