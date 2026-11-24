# STATE — city (PERF5g) — 2026-11-24

Branch port-b/perf5g (base 0a8570a1d). Status: HANDOFF (fight_idle still over base + 10 %). DECISIONS "PERF5g".

## A/B (perf_flow_probe, seed 7, 1920x1080, quiet machine; base = PERF4 fa8357567 at D:/rc_tmp/wt_perf4_base; logs D:/rc_tmp/port_b/perf5g/{base,head}{A,B}.log)
| Line (ms) | base A | head A | head B | base B | limit (base + 10 %) |
|---|---|---|---|---|---|
| fight_idle mean | 12.3 | 18.3 | 16.7 | 19.4 | pair A NOT met (+49 %); pair B met (-14 %) |
| fight_moves mean | 53.7 | 51.8 | 56.3 | 56.3 | met both pairs |
| rest_settle max | 512 | 424 | 565 | 559 | met both pairs (A -17 %, B +1 %) |
| street_idle mean | 14.8 | 21.6 | 26.0 | 40.5 | not a listed line; base B was a slow-machine run |
| map_steady mean | 15.8 | 8.6 | 9.0 | 11.9 | met |
Base A and base B differ by 60 % on fight_idle (12.3 vs 19.4): the machine's state moves the lines more than the change does. Two clean pairs inside
base + 10 % on all three lines do not exist: pair A misses fight_idle. "Done when" NOT met.
Earlier runs the same night under a runaway test runner (not valid): head1 fight_idle 22.0 / moves 78.8 / rest_settle 610; base1 20.1 / 81.9 / 2515.

## What changed (no map / street / fight camera change)
- Under a fight / reward board the street city and the kit stage layers draw one frame in 2 (`CityConfig.under_room_render_step`;
  `CityView3D.set_render_step`, new `RenderStep`; BGame calls `BStreetView.set_under_room`). fight_moves 66.9-72 -> ~52-56 (base 53.7).
- `BStreetStage._near_keys` / `_foreground_keys` read prisms by `CityPrismGrid` (for_prisms / hq_prisms / in_lot_box); equality test in test_perf5_city.
- test_perf1_exact wall_clash_by_grid: retired rule (COV2 moved the clash to footprint polygon distance); the oracle was re-pinned, code unchanged.

## Open
1. fight_idle: head is +4-6 ms over base even at street_idle (head street 21-26 vs 14.8): the denser city (+3-5k nodes, +600 draws) is the gap, not the fight board.
   Measure the upper bound with `--freeze-fight` (probe) plus `under_room_render_step` large; if the city is the whole gap, lower the covered city's work
   (hide the layers the board covers: traffic, sky beams, neon far chunks) rather than the frame rate. UPDATE_ONCE cycling also makes the mean fall less than half.
2. rest_settle max 424-565 vs 512: noisy around base. Still unmoved: `BStreetView._kit_compose` ~200 ms per room move (pure, a worker could run it ahead), `_sync_rooms3d` ~60, `_seat_city`.
3. A capture of the fight at step 2 (traffic at 30 fps behind the blur) was not taken; check by eye that it reads as before.
4. The full QUICK precommit selection (diff-selected, includes test_city_a2_sweep 200 seeds) runs > 1 h here; the three perf test scripts were run alone: 20 tests green.
