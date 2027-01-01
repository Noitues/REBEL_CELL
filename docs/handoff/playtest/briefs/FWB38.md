# FWB38: the five street-end racks in four-wedge (engine v27, alpha audit B2 rest)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/fwb38 in NEW worktree D:/rc_tmp/fwb38/wt. Pattern: FWB28 / FWB37.
Export: claude/four-wedge-proto-abf076 @ a608605ce, tools/proto_web/export_fourwedge (ENGINE_ORDER.md section M,
data/rack.json). Designer 2026-12-10 "1: All, 2A" (that branch's DECISIONS): all five racks, a seeded pick at campaign
start. Every number is a placeholder.
Engine changes vs v26: 5 enemies tier RACK (isolation, surgical, dialysis, defib, sterile; 10 health, enrage turn 6); no
new rule, card, state or digest field. rack.json: the set is shuffled once by the campaign seed (rackOrder, multiplier
69069); street n (0-based) ends in order[n % 5]; orders for seeds 1-20 as a check. Goldens renumbered: 18 enemies, 97
fights (11 on racks), 1980 steps.
Items:
1. Sync core + generated content to v27 through the importer (never hand-edit generated content). Golden 97/97 fights,
   1980/1980 steps. Rack enemies never appear in random street / elite picks.
2. Rack order: port the rackOrder shuffle as a pure function on the campaign seed; a test that it equals rack.json's
   orders for seeds 1-20.
3. Campaign seam (coordinator default, designer to confirm): the street's number n = the count of streets this campaign
   has started before it (0-based, the guided fight not counted). The street-end room (T_BOSS) plays four-wedge
   order[n % 5] (Takeover stays behind `--takeover`). The rack's reward and integrity rules stay what the Takeover rack
   gives today. Bench assists apply (FWB37). Part of the save (seed + inputs).
4. Fight view: the rack's name in the header like other enemies; nothing new beyond words through strings.csv.
5. Tests: golden; order check; a campaign reaches its first street's rack and plays order[0] through BGame intents; the
   second street gets order[1]; save + load mid-rack replays equal; Takeover unchanged.
6. Capture: D:/rc_tmp/fwb38/rack_<id>.png for the five (tools/run_windowed.py only).
7. DECISIONS "2026-12-10 FWB38".
Owns: scripts/core/four_wedge, fw content import, fw_street_adapter / street-end seam, fwb tests, smoke counts.
Not: the raid, art, other rules.
Done when: `check.py pre --base <BASE>` green (smoke included); golden 97/97; `run_tests --select fwb` and the selected
seam / save tests 0 failing; captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, golden counts, capture paths.
