# D4-E12 Shifting Waves, twelfth pass: census

Question: does a rule make lookahead-3 beat lookahead-2 by >= 2 pp of RUN HP per normal fight, with lookahead-2 still beating greedy and the E11 bands kept?
Two measurements: (1) **candidate census** (`tuning/cand.py`): standalone Router-normal fights at full RUN HP 30, the same seeds for every policy (greedy seeds 1-40 or 1-30,
lookahead-2 and lookahead-3 seeds 1-20), gaps paired by seed (se = standard error of the paired difference); (2) **netrun census** (`tuning/netrun.py run`) for the two
finalists. Fight mode reads higher than a netrun (E11 rules: greedy 13.8 % / lookahead-2 8.5 % here vs 10.7 % / 6.4 % in the E11 netrun census). Policies as E11
(`tuning/fast.py`); lookahead-3 and rollouts pick the SET step at the root (two-stage); greedy, lookahead-2 and the novice keep the printed step. Rollouts were not run (CPU).

## Candidates (fight mode, % of RUN HP 30 per normal fight)
| candidate | greedy (n) | lookahead-2 (n) | lookahead-3 (n) | L2 better than greedy | **L3 better than L2** (paired, se) | turns g / l / l3 | L3 sets the step | lowest card (any policy) |
|---|---|---|---|---|---|---|---|---|
| off = E11 | 13.8 % (40) | 8.5 % (20) | 8.7 % (20) | +5.0 pp (se 1.9) | -0.2 pp (se 1.6) | 4.85 / 4.95 / 4.80 | - | Twist 8 % |
| SET alone | 13.8 % (40) | 8.5 % (20) | 8.0 % (20) | +5.0 pp (se 1.9) | +0.5 pp (se 1.8) | 4.85 / 4.95 / 4.70 | 9 of 74 turns | Twist 8 % |
| RETAIN (unplayed cards stay, refill to 5) | 16.4 % (40) | 10.7 % (20) | 11.5 % (20) | +11.0 pp (se 2.9) | -0.8 pp (se 1.4) | 4.90 / 4.90 / 4.95 | - | Twist 14 % |
| TWD (Twist ring +2 only, bends its last step next turn) | 13.2 % (40) | 10.7 % (20) | 9.0 % (20) | +2.7 pp (se 1.9) | +1.7 pp (se 1.0) | 4.88 / 5.00 / 4.95 | - | **Twist 0 % (greedy), 1 % (L2)** |
| TRIG2 alone (climax width 4) | 18.7 % (40) | 15.3 % (20) | 13.7 % (20) | +3.7 pp (se 3.4) | +1.7 pp (se 1.0) | 4.88 / 4.90 / 4.85 | - | Twist 8 % |
| TWL + SET (Twist bends a wave's last step) | 13.6 % (30) | 9.0 % (20) | 7.8 % (20) | +4.5 pp (se 1.8) | +1.2 pp (se 1.1) | 4.87 / 4.95 / 4.80 | 8 of 76 | Twist 8 % |
| **TRIG2 + SET + climax width 3 (CHOSEN)** | 14.9 % (30) | 12.5 % (20) | 9.8 % (20) | +3.7 pp (se 3.4) | **+2.7 pp (se 1.8)** | 4.77 / 4.80 / 4.90 | 15 of 78 | Twist 8 % |

Card use, chosen (share of turns whose line plays the card): greedy lowest Twist 8 %, Trigger 29 %; lookahead-2 lowest Spin3 15 %, Trigger 29 %; lookahead-3 lowest
Spin3 11 %, Trigger 31 %. Every card >= 4 % on every planner (E11: Trigger 34-38 %).

## Netrun census (Router > Router > Elite > Router > REST 30 % > Server Rack; greedy 30 runs, lookahead-2 6 runs, novice 20 runs)
| build | policy | normal fight | Elite | Rack | survival (REST) | target |
|---|---|---|---|---|---|---|
| CHOSEN (trig2 + set + width 3) | greedy | 14.3 % | 19.6 % | 41.3 % | **60 %** | 80-90 % MISS |
| | lookahead-2 | 9.8 % | 15.6 % | 13.3 % | 100 % (6 runs) | near 100 % ok |
| | novice | 24.8 % | 36.8 % | 43.9 % | 20 % | report |
| chosen + Elite / Rack climax width 5 (`E_ELITE=0,0,10,3,5,30`, `E_RACK=1,0,10,3,5,30`) | greedy | 14.4 % | 16.7 % | 42.1 % | 67 % | MISS |
| | novice | 26.2 % | 31.9 % | 32.2 % | 30 % | report |
| TWL + SET (runner-up) | greedy | 10.5 % | 14.3 % | 25.8 % | 90 % | ok |
| | lookahead-2 | 7.4 % | 10.0 % | 12.2 % | 100 % (6 runs) | ok |
| | novice | 26.0 % | 25.2 % | 38.5 % | 25 % | report |

## Chosen build vs targets
| target | value | verdict |
|---|---|---|
| lookahead-3 beats lookahead-2 by >= 2 pp per normal fight | +2.7 pp (se 1.8, 20 paired fights) | ok on the point estimate; not significant at n 20 |
| lookahead-2 beats greedy | +3.7 pp fight mode (se 3.4); netrun 9.8 vs 14.3 % | ok |
| good (lookahead-2) 4-10 % per normal fight | 9.8 % netrun (12.5 % fight mode) | ok (edge) |
| okay (greedy) 8-15 % per normal fight | 14.3 % netrun (14.9 % fight mode) | ok (edge) |
| netrun survival greedy 80-90 % | 60 % (67 % with a width-5 Elite / Rack) | **MISS** (greedy loses 41 % of RUN HP in the Rack) |
| netrun survival lookahead-2 near 100 % | 100 % (6 runs) | ok (small n) |
| fights about 4-5 turns | 4.77-4.90 (Rack 5.9) | ok |
| every card on >= 4 % of planner turns | lowest Twist 8 % (greedy) | ok |
| preview == resolve | selftest PASS (every END TURN option incl. set options; trig2 + set) | ok |

## Notes
- **Why the third turn was worth nothing.** A ring +2 unit lands at sector + this step + next step; the third printed step only moves the wave that has not entered yet
  (its sectors are hidden). And every resource resets each turn (hand discarded, RAM not banked, the tower can be turned back), so turn T+1 can redo whatever turn T set up.
- **SET alone is too weak** (lookahead-3 uses it on 9 of 74 turns, +0.5 pp): the tower turns to meet any landing. It never changes greedy or lookahead-2 (per-seed results
  identical, 40 + 20 fights), so it is a pure ceiling add-on.
- **What opens the gap is removing the later answer.** TRIG2 (the climax can no longer be fired from ring +1) and TWD / TWL (a Twist on ring +2 bends the wave's last
  step, next turn) give +1.2 to +1.7 pp each; TRIG2 + SET with the smaller climax gives +2.7 pp. TWD also strips Twist from greedy and lookahead-2 (0 % / 1 %): fails card use.
- **RETAIN backfires**: greedy keeps low-value cards and draws fewer new ones (16.4 %), and lookahead-3 gains nothing (-0.8 pp).
- **The chosen build pays in the Rack.** Without ring +1 Triggers the E10-strength Rack climax costs greedy 41 % of RUN HP; a width-5 Elite / Rack climax barely helps
  (67 %). The Rack needs its own lever (fewer climax units, or REST 40 %), not measured here.
- **Noise.** 20 paired fights give se 1-2 pp on every gap; the chosen +2.7 pp and the runner-up +1.2 pp overlap. A 40-seed confirmation of both is the next run
  (about 1 h of CPU each under load).
- **Planner honesty.** The planners simulate the real lineup, so they see a wave's sectors one END TURN before the player does (when it enters ring +2). This favors deeper
  planners slightly in every candidate alike; not fixed.
