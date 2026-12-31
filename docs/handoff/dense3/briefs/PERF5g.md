# PERF5g — the two timings still past PERF4 + 10 % (A/B under the same load)

The machine is shared tonight (other sessions' CPU jobs), so absolute PERF4 numbers do not hold. The gate is now A/B:
the PERF4 commit fa8357567 checked out and imported at D:/rc_tmp/wt_perf4_base vs your branch, alternating runs
(base, head, base, head) of `python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080
res://tools/b_capture/perf_flow_probe.tscn -- --seed=7` (run it from each folder). Head must be within base + 10 % on
every line. Logs of the last A/B: D:/rc_tmp/port_b/overnight_1124/ab_base1/2.log, ab_head1/2.log.

Already inside (head vs base): boot 18-20 s vs 23; back_to_map worst 261-266 vs 373-607 ms; map_steady mean 10-15.6 vs
17-20 ms; reward_to_street worst 150-179 vs 193-196 ms.
Still out:
1. Fight frames: fight_idle mean 20.1-21.6 vs 17.2-18.3 ms; fight_moves mean 78.8-81.0 vs 66.9-72.4 ms (+15 %). The city
   behind the fight is ~5k nodes heavier; the fight covers most of it. Levers: hide / stop processing city layers the
   fight board covers, lower the covered city's update rate, merge.
2. Street return worst frame (rest_settle max): 699-947 vs 539-629 ms. Per PERF5f (STATE_city.md): BStreetView._kit_compose
   ~200 ms per room move; BStreetStage._foreground_keys / _near_keys walk every prism on a memo miss (use CityPrismGrid);
   _sync_rooms3d ~60 ms; _seat_city 30-90 ms.
3. Side check: test_perf1_exact::wall_clash_by_grid fails alone on 09e42b554+. Find whether it already failed at
   93175e6ad (COV merge); fix if it is a real wall clash, re-pin only if the test reads a retired rule (say which).

Rules: no change a capture would show at the map / street / fight cameras; no magic numbers; tests for rule-bearing
changes; test_perf5_city / test_perf4 green. Before any probe run, make sure none of your own test processes are still
running (tools/dev/godot_procs.py): leftover test shards spoiled PERF5f's numbers.
Done when: two A/B pairs with head inside base + 10 % on fight_idle, fight_moves and rest_settle max (table in
STATE_city.md), committed on your branch with the hook green.
