# Lane wheel prototype P3: solver tuning log (PROTO3, 2026-11-04)

Solver: `tools/proto_lanewheel/proto_lanewheel_solver.gd`, only through the guarded launcher
(`python tools/run_solver.py --max-par 1 --expect-gb 1 --log <f> -- --path . -s res://tools/proto_lanewheel/proto_lanewheel_solver.gd -- --fight=easy --seeds=8 --beam=3 --out=<f.json> [--set=k=v ...]`).
Policies: **BEST** (beam over whole turns, draws known; a ceiling), **GREEDY** (this turn's best line by HP lost now +
0.5 x the HP the standing wheel would let through if nothing more were played), **BLIND** (GREEDY deciding with only
columns 1-3 visible: does lookahead matter?), **RANDOM** (half the turns a random wheel step, then random cards).
Policies play with unbounded HP; a win is judged against the start HP. Seeds 1000+. Memory: per-turn line search
capped at 6000 end states / 30000 visited nodes, beam keeps beam_w states; measured peak 0.38 GB (easy, beam 3).
Measures: rot_share (BEST turns with a wheel step), rot_hist (net steps per turn), play rate when in hand,
non-trivial (the do-nothing line scores >= 1 HP worse than the best and at most a quarter of lines are within 1 HP of
the best), the same in the last 3 turns, GREEDY's pick equal to BEST's line.

## Try 1: fight 1 (easy), 8 seeds, beam 3 (2026-11-04 21:50)

| config | BEST lost | GREEDY lost | BLIND lost | RANDOM win / lost | rot_share | play rate gun / shield | non-trivial (last 3) |
|---|---|---|---|---|---|---|---|
| **base** (shipped): hand 3, energy 2, 10 waves 2-3, HP 20 | 0.0 | 0.0 | 0.0 | 0.88 / 13.1 | 0.66 | 0.46 / 0.51 | 0.47 (0.13) |
| waves all 3 | 0.0 | 0.0 | 0.0 | 0.50 / 20.3 | 0.65 | 0.46 / 0.52 | 0.52 (0.21) |
| GUN costs 2 | 0.0 | 0.0 | 0.0 | 0.13 / 25.1 | 0.49 | 0.28 / 0.56 | 0.63 (0.13) |
| hand 2 | 0.0 | 0.0 | 0.0 | 0.63 / 14.6 | 0.61 | 0.65 / 0.71 | 0.47 (0.08) |
| waves all 3, energy 1 | 0.8 (sd 1.3) | 2.3 | 14.6 | 0.00 / 36.8 | 0.42 | 0.34 / 0.28 | 0.75 (0.42) |

Rotation hist (base): 0: 35, -1: 33, +1: 22, -2: 6, +2: 8 (both ways, 66 % of turns).
Reading: fight 1 meets the brief's guide (GREEDY 1.0, RANDOM 0.88). It is easy: a careful player loses nothing,
because slices persist and fill the wheel; the turn's question is where to point the pattern (rotation is used on two
turns in three, both ways). Only the energy-1 try makes skill show (GREEDY 2.3 vs BEST 0.8) and there **lookahead
matters a lot**: BLIND (columns 1-3 only) loses 14.6 against GREEDY's 2.3.

## Try 2: fight 2 (hard), NOT MEASURED
The first fight-2 run (8 seeds, beam 3, three configs queued) was far slower than fight 1 (hand 4, energy 3, PUSH and
SHIFT targets: several thousand end states a turn, line search run four times a turn). After 414 s (22:01:55) the
guarded launcher saw the run "exit" with code 4294967295 (-1) and tripped (`D:/rc_tmp/solver_guard/TRIPPED.txt`, peak
0.36 GB: no memory issue; the run's log holds no error). Yet the godot process (PID 4320, started 21:55:01, this
solver's command line) was still alive and computing at about 22:35, when this agent found it and ended it (its own
PID). Cause unknown (a launcher / job-object reading of a still-running process?). Per the solver rules no run was
started after the trip and the trip marker was left in place.
Hand check instead (harness, seed 2, a sensible line): the first guess (waves 3-5, 2 specials a wave) had 12 enemies on
the board at turn 2 against at most 6 gun damage a turn; cut by hand to waves 2-4 with at most 1 special a wave
(3,2,3,2,3,3,2,3,3,3,3,4). Played 2 turns of it: 0 HP lost, a wall of 4 GUN + 2 SHIELD by turn 3, then a hand of
PUSH, PUSH, SHIFT, SHIFT (no slice). Still unmeasured. Fight 2's numbers are the first guess, untuned.
Afterwards the solver stopped computing the coast term twice per BEST line (a 2x saving); still to do before a fight-2
study: beam 2 and 6 seeds, or skip BLIND / the non-trivial pass on the hard fight.
