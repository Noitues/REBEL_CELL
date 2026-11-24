# Overnight 2026-11-24 (designer asleep: "Heading to bed. Make calls and progress")

Goal: the title-plate city everywhere (pillar 2, one real procedural city), coverage-first and readable.
Deliverable at 08:00: a morning contact sheet D:/rc_tmp/port_b/overnight_1124/morning_sheet.png (title, map, raid,
netrun street, river, Solace park) + this file's morning report on top.
In scope: COV4 (3 real city reds + commit) -> merge port-b/cov1 -> RIV1 full-width river water mesh (ruled "1") ->
rebake title + capture title / map / raid / street -> PERF5 timing gate (below) -> look items left from the plate ruling (cyan/pink roof trim
visible, colored fast traffic on highway decks, HQ beams) if parity misses.
Out of scope: other corps' HQ designs, new mechanics, pillar changes, pushing, full suite.
Order: COV4 -> merge -> RIV1 -> captures -> look items. If one blocks 2 h, report its top gaps and go to the next.
Stop rules: any memory/disk limit or launcher refusal -> stop that lane, report numbers. Never idle.
Resources: one agent at a time; <= 1 windowed Godot via run_windowed; D: only; no solvers.
Decisions: defaults logged in DECISIONS as "OVERNIGHT default, designer to confirm".

## PERF5 timing gate (designer 2026-11-24: "ensure the game timings still fall in thresholds")
Run tools/b_capture/perf_flow_probe.tscn (seed 7, windowed via run_windowed) after the merge and after RIV1. Thresholds
= the PERF4 results (fa8357567) + 10 %: boot <= 16.6 s; first fight worst frame <= 55 ms; fight frame <= 56 ms; reward
<= 138 ms; street return worst <= 0.47 s; back to map worst <= 0.29 s; map after return settles to <= 10 ms within 200
frames; map idle p95 <= 16.7 ms (60 fps). The city grew ~31 % in buildings (7841 -> 10286 lots), so a miss is fixed in
this run (merge / LOD / chunk budget), not waived. Results + before/after table in the morning report.

## Heartbeat
- 2026-11-24 start: COV4 agent running (wall clip with river bed, corridor lint by footprint, neon inside-building).
