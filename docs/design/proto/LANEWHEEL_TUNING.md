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
SHIFT targets: several thousand end states a turn, line search run four times a turn). This agent stopped it at 414 s
(22:01:55): it ended its shell task, which left the launcher and the godot run alive, then ended the godot run (PID
4320, its own). The launcher read that kill as a failed run (exit 4294967295) and tripped
(`D:/rc_tmp/solver_guard/TRIPPED.txt`; peak 0.36 GB, no memory issue). Cause: the stop, not the solver. Per the solver
rules no run was started after the trip and the marker was left in place.
Hand check instead (harness, seed 2, a sensible line): the first guess (waves 3-5, 2 specials a wave) had 12 enemies on
the board at turn 2 against at most 6 gun damage a turn; cut by hand to waves 2-4 with at most 1 special a wave
(3,2,3,2,3,3,2,3,3,3,3,4). Played 2 turns of it: 0 HP lost, a wall of 4 GUN + 2 SHIELD by turn 3, then a hand of
PUSH, PUSH, SHIFT, SHIFT (no slice). Fight 2 ships with this hand guess, unmeasured.
Afterwards the solver stopped computing the coast term twice per BEST line (a 2x saving); still to do before a fight-2
study: beam 2 and 6 seeds, or skip BLIND / the non-trivial pass on the hard fight.

## Try 3: fight 2 study (PROTO3b, 2026-11-04 22:16-22:45, after the trip was archived)
Timing first: 1 seed, beam 2, BLIND and the non-trivial pass off (`--blind=0 --nontrivial=0`): 19 s, 0.39 GB. Then 8
seeds, beam 3, same flags, one run at a time (`--max-par 1`). New measures: GREEDY's play rate per card when in hand
and its **dead-hand** share (a turn-start hand with no GUN or SHIELD). All rows deck 4 GUN 3 SHIELD 2 PUSH 2 SHIFT and
hand 4 unless named; "w34" = waves 3,3,3,4,3,4,3,4,4,3,4,4; "s2" = up to 2 tough / drifter a wave.

| config | energy | BEST lost | GREEDY lost | RANDOM lost (win at 20) | GREEDY play rate gun / shield / push / shift | dead hands | rot_share |
|---|---|---|---|---|---|---|---|
| waves 2-4, s1 (Try 2 hand guess) | 3 | 0.0 | 0.0 | 25.5 (0.13) | 0.25 / 0.22 / 0.10 / 0.30 | 0.01 | 0.74 |
| same | 2 | 0.0 | 0.0 | 41.3 (0.00) | 0.26 / 0.25 / 0.16 / 0.28 | 0.00 | 0.55 |
| waves of 3, s1 | 3 | 0.0 | 0.0 | 34.5 (0.00) | 0.27 / 0.23 / 0.25 / 0.44 | 0.01 | 0.62 |
| waves of 3, s1 | 2 | 0.0 | 0.0 | 47.3 (0.00) | 0.29 / 0.26 / 0.18 / 0.37 | 0.00 | 0.56 |
| w34, s2 | 3 | 0.4 | 0.4 | 50.6 (0.00) | 0.32 / 0.44 / 0.46 / 0.51 | 0.00 | 0.60 |
| **w34, s2 (shipped)** | **2** | **0.0** | **0.4** | 63.0 (0.00) | 0.37 / 0.42 / 0.31 / 0.26 | 0.01 | 0.44 |
| w34, s2, hand 3 | 2 | 1.5 | 1.1 | 66.0 (0.00) | 0.47 / 0.66 / 0.35 / 0.36 | 0.03 | 0.52 |
| waves of 4, s2 | 2 | 0.4 | 1.5 | 78.8 (0.00) | 0.45 / 0.56 / 0.22 / 0.30 | 0.00 | 0.38 |
| w34, s2, no PUSH / SHIFT | 2 | 0.0 | 0.0 | 49.5 (0.00) | 0.25 / 0.40 / - / - | 0.00 | 0.53 |

Reading:
- **The target (GREEDY wins 0.75-0.85 with a gap to BEST) is not met.** No lever tried at energy 2 or 3 makes GREEDY
  lose more than 1.5 HP a fight: once slices stand, the wheel's steady state holds whatever comes. GREEDY here is strong
  (it scores the whole visible board by letting it walk in), so it is closer to an expert than to a "careful human".
- BEST at beam 3 is not a clean ceiling (hand 3: BEST 1.5 vs GREEDY 1.1); the gap cannot be read at these losses.
- **PUSH and SHIFT are played** (GREEDY 0.22-0.51 of the times held; BEST 0.4-0.8) but **do not earn their place**:
  without them (two fewer cards) GREEDY and BEST lose 0, the same as with them.
- **Dead hands are rare** (0-3 % of turns), so no fix shipped. A hand floor is built and tested but off
  (`min_slice_cards`, 0): an ability past the floor swaps with the next slice card of the deck.
- RANDOM loses 50-80: a beginner clicking around is crushed, so skill shows, but only between random and careful.
- Not run: energy 1 on fight 2 (the next lever: on fight 1 it made GREEDY lose 2.3 and BEST 0.8). The batch was
  refused at launch: it started while the previous batch's launcher still held its RUNNING marker (a sequencing slip,
  the marker cleared itself, nothing tripped). Per the solver rules no run followed.

## Try 4: fight 2 at energy 1 (PROTO3c, 2026-11-04 22:49, 8 seeds, beam 3, w34 s2)

| config | BEST lost (sd) | GREEDY lost (sd) | RANDOM lost | GREEDY play rate gun / shield / push / shift | dead hands | rot_share |
|---|---|---|---|---|---|---|
| **energy 1, hand 4 (shipped, HP 27)** | **13.9 (6.4)** | **21.8 (5.8)** | 85.1 | 0.32 / 0.47 / 0.02 / 0.02 | 0.01 | 0.44 |
| energy 1, hand 3 | 16.1 (6.9) | 23.6 (5.1) | 89.6 | 0.43 / 0.58 / 0.04 / 0.03 | 0.03 | 0.48 |

Losses per seed (energy 1, hand 4): BEST 18, 15, 3, 18, 12, 24, 15, 6; GREEDY 18, 21, 24, 21, 27, 15, 33, 15.
Energy 2 lost 0.0 / 0.4 (Try 3); energy 1 swings to a real fight with an 8 HP gap between BEST and GREEDY. HP is out
of the policies' reach, so it is set from the losses: at **HP 27** GREEDY wins 0.75 (6/8), BEST 1.00, RANDOM 0.00 (at 20
GREEDY would win 0.38, BEST 0.88). GREEDY loses about 22 of its 27 HP (the "3-8 of 20" comfort band is not reachable
between energy 1 and 2 without a finer lever). At energy 1, **PUSH and SHIFT are almost never played** (0.01-0.08):
one card a turn always goes to a slice. Skipped: an enemy dealing 2 to a slice (not one config value; the slice hit is a
fixed 1 in the rules). 8 seeds only.

## Fight 1 shipped (PROTO3b): waves of 3, energy 1
The "waves all 3, energy 1" row of Try 1 (8 seeds, beam 3): BEST 0.8 (sd 1.3), GREEDY 2.3, BLIND 14.6, RANDOM 0.00
(lost 36.8); the wheel turns on 0.42 of BEST's turns; non-trivial 0.75 (last 3 turns 0.42); GREEDY's pick equals BEST's
on 0.51 of turns. RANDOM never wins (the brief wanted "well above half"): adopted anyway by the coordinator's call,
since the old fight 1 cost a careful player nothing.

## No-words quiz (fight 2 first-guess boards, 24 boards, Batch $0.78)

| model | a_gun_damage | b_reach | c_hp_lost | d_next_cell | e_rotate | all |
|---|---|---|---|---|---|---|
| haiku | 76 % (309/409) | 59 % (20/34) | 83 % (20/24) | 75 % (307/409) | 69 % (33/48) | 75 % |
| sonnet | 100 % (409/409) | 100 % (34/34) | 100 % (24/24) | 99 % (405/409) | 90 % (43/48) | 99 % |

Questions: (a) gun damage per enemy, (b) what each column-1 enemy does at the wheel, (c) HP lost, (d) each enemy's cell after END TURN, (e) HP lost after one wheel step up / down (not drawn: the reader works it out). Boards are dense (10-20 enemies).
