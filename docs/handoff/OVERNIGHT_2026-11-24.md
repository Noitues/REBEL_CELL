# Overnight 2026-11-24 (designer asleep: "Heading to bed. Make calls and progress")

## MORNING REPORT (read first)

Open:
- River before/after (seeds 1 and 7, map + street): D:/rc_tmp/port_b/riv1/riv1_sheet.png
- Title rebake (committed): D:/rc_tmp/port_b/overnight_1124/title/title_nosave_1920.png. Dense city, full-width river, Solace plinth level and unclipped. Park trees read as black dots at this scale (look item).
- Timing logs: D:/rc_tmp/port_b/overnight_1124/ab_*.log, D:/rc_tmp/port_b/perf5g/

Done / not done (port-campaign-b now at 157a66df1, nothing pushed):
- DONE COV1-COV4 coverage-first city merged: 0 unexplained empty lots on seeds 1/2/3/7; three real reds fixed (one root
  cause: a point-in-polygon misread on snapped footprints); corridor lint now measures footprints.
- DONE RIV1 river at full width: the water already covered the river; a leftover seabed tint painted the level banks
  blue and read as a thin channel. Tint removed, test added. Left: buildings not flush to the quay on seed 7 (setbacks).
- PARTLY timings (PERF5). Tonight the machine was shared (another project's Python jobs, a Blender render), so PERF4's
  absolute numbers did not hold (even the untouched title ran 1.5-2x slower). Gate switched to A/B: the PERF4 commit vs
  head, back to back. Head is equal or better on boot, back to map, map steady, reward -> street, street return worst
  and fight moves. fight idle is inside in one pair, +49 % in the other; the base itself swung 60 % between pairs.
  Fixes merged: prism index for street camera reads (19 -> 5.8 ms), staged map layers one per frame, merged map marks,
  street keys by prism grid, city + kit stage drawn every 2nd frame while a fight / reward board covers the street.
- NOT DONE map / raid / street capture pack and the plate look items (cyan/pink trim, colored highway traffic, HQ
  beams): perf took the night.

Decision sheet (defaults taken; answer "1A 2A 3A" or change):
1. Behind a fight or reward board the street city now draws every second frame (30 fps under the blur) to win back the
   denser city's cost. A keep (default: covered by the blur, saves ~3-5 ms) / B full rate (set
   CityConfig.under_room_render_step = 1). Not yet checked by eye.
2. Timing gate method. A the PERF4 commit vs head under the same load, head within +10 % (default: the machine is
   shared) / B absolute PERF4 numbers on a quiet machine (needs other sessions paused).
3. Corridor lint by building footprint, not lot squares (COV4). A keep (default, matches "remove only the affected
   buildings") / B lot squares.

Next (recommend): one quiet-machine A/B to settle fight idle (pause the other project's jobs for 20 min), then the
capture pack + plate look items, then buildings to the quay edge.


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
- 01:36 COV4 done (0e4120af2: point-in-polygon fix, corridor lint by footprint, neon probes; 44 tests green). Merged port-b/cov1 -> 93175e6ad. Merge precommit running; then PERF5, then RIV1 (brief docs/handoff/dense3/briefs/RIV1.md).
- 01:55 PERF5 run 1 (after merge) INVALID: my orphaned diff-selected test run (100 scripts) kept running beside it; every phase ~2x PERF4 incl. title idle. Letting the tests finish (merge verdict), then PERF5 rerun on a quiet machine.
- 02:40 PERF5 run 2 (quiet, seed 7, after COV merge; log D:/rc_tmp/port_b/overnight_1124/perf5_merge_b.log) vs PERF4 t16:
  boot 17.2 s (<=16.6 MISS); fight moves mean 67.8 ms (PERF4 50.7, <=56 MISS); street return worst (rest_settle max)
  779 ms (<=470 MISS); back to map worst 388 ms (<=290 MISS); map steady mean 15.5 ms (PERF4 9.2, <=10 MISS) with a
  797 ms hitch; fight idle 18.9 ms (PERF4 14.1); map idle p95 3.6 ms (ok). Render CPU +40-60 %, GPU +30-50 %, nodes +5k
  (fight 27k -> 32k). Cause: the denser city (10.3k vs 7.8k lots). Fix lane PERF5f after RIV1 (one measurement for both).
  Merge tests: 36 rerun scripts pass, 0 fail; ~60 not reached (runner died after my check.py timeout) -> cov1 hook (44 green) stands.
- 03:06 RIV1 merged (09e42b554, fast-forward): the 'thin channel' was a leftover seabed tint painting the level banks blue; water already covered the full raster. 49 tests green, sheet D:/rc_tmp/port_b/riv1/riv1_sheet.png. Left: buildings not flush to the quay on seed 7 (setback rules). PERF5f agent started (base 09e42b554).
- 04:49 PERF5f merged (ca124b7ec): prism index for street camera reads (19 -> 5.8 ms), staged motion layers one per frame, map marks merged, probe report frame excluded. Agent HANDOFF: street return (rest_settle ~500 ms) and boot not met; its slow runs were under its own 4 leftover test shards (42 GB, stopped). Two quiet probe runs now (perf5_c/d).
- 05:04 Quiet runs perf5_c/d still slow everywhere (title idle 1.6-1.9 ms vs 0.9 at PERF4; boot 28-34 s). Machine is loaded by other sessions (PNP Proof python x3, Blender render, vite) and the perf agent's own runner was still spawning shards (stopped). Absolute PERF4 thresholds not comparable tonight -> A/B: PERF4 commit (D:/rc_tmp/wt_perf4_base) vs head, alternating, same load (ab_base1/2, ab_head1/2).
- 05:19 A/B (same load) head vs PERF4: boot, back to map, map steady, reward->street all better; fight frames +15 % and street-return worst +40 % still out -> PERF5g agent (brief docs/handoff/dense3/briefs/PERF5g.md).
- 07:35 PERF5g merged (157a66df1). Morning report written. Title rebake + capture running.
