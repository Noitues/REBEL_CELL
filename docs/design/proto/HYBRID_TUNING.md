# Hybrid prototype P4: solver tuning log (PROTO4, 2026-11-05)

Solver: `tools/proto_hybrid/proto_hybrid_solver.gd`, only through the guarded launcher, one run at a time
(`python tools/run_solver.py --max-par 1 --jobs <f.json>`; jobs `--fight=hard --seeds=6 --beam=2 [--deck=..]
[--consistency=..] [--set=slice_life=3 ...]`). Policies: **BEST** (beam over whole turns, draws known, may swap /
keep: a ceiling), **GREEDY** (this turn's best line by HP lost now + 0.5 x the HP the board would let through if nothing
more were played; it swaps only a card its best line leaves unplayed, judged over 3 unseen draws, and keeps the card
whose next turn scores best over 3 sampled hands: a careful human with no plan), **RANDOM** (half the turns a random
swap and a random wheel step, then random cards). Policies play with unbounded HP; a win is judged against the start
HP. Seeds 1000+. Memory: per-turn line search capped at 4000 end states / 20000 visited nodes, each beam node passes
24 candidates on, the beam keeps beam_w boards (2 keep variants each); nothing cached across turns.
Measures (per policy's turns): **rot** = share of turns with a wheel step (hist: net steps), **cons** = share of turns
with a swap / keep, **play** = share of the turns a card kind was in hand on which it was played, **dead** = a hand
with no slice card, cards and energy spent per turn. Solver pruning (not rules): buffs only on lanes a slice stands in,
CHARGE only when a card needs the energy; slices are played before buffs (canonical order).

## Timing (one seed, alone, 2026-11-05)
| run | seconds | launcher peak |
|---|---|---|
| fight 1, GREEDY + RANDOM | 19 | 0.39 GB |
| fight 1, beam 2 | 44 | 0.39 GB |
| fight 2 main, energy 3, GREEDY + RANDOM (before the GREEDY swap cut and the player-side line key) | 253 (35 turns hit the line cap) | 0.39 GB |
| fight 2 main, energy 2, GREEDY + RANDOM | 35 | 0.39 GB |
| fight 2 main, energy 2, beam 2 | 104 | 0.39 GB |

First guesses on one seed: fight 2 at energy 3 cost GREEDY 0 HP (RANDOM 63); at energy 2 GREEDY and BEST lose 3 of 30
(RANDOM 84). Energy 2 is the starting point for the studies below.

## Study A: slice lifetime 1 / 2 / 3 (fight 2, main deck, swap, energy 2, hand 5, HP 30; 6 seeds, beam 2)
| lifetime | BEST lost (sd) | GREEDY lost (sd) | RANDOM lost | win BEST / GREEDY / RANDOM at 30 | rot BEST / GREEDY | swap BEST / GREEDY | GREEDY play rate (when in hand) | seconds |
|---|---|---|---|---|---|---|---|---|
| 1 (P2's) | 38.0 (6.9) | 40.5 (4.8) | 93.0 | 0.17 / 0.00 / 0.00 | (artifact, see note) | 0.76 / 0.14 | gun 0.89, shield 0.62, decoy 0.88, mirror 0.55, repel 0.15, extend 0.14, amp 0.11, harden 0.03, sweep 0, charge 0 | 152 |
| **2** | **4.0 (1.4)** | **8.5 (3.6)** | 77.5 | 1.00 / 1.00 / 0.00 | 0.41 / 0.22 (artifact-tainted) | 0.63 / 0.26 | gun 0.78, shield 0.79, decoy 0.50, harden 0.49, mirror 0.40, extend 0.29, sweep 0.23, amp 0.07, repel 0.05, charge 0.02 | 596 |
| 3 | 0.0 (0.0) | 0.0 (0.0) | 64.0 | 1.00 / 1.00 / 0.00 | 0.17 / 0.11 | 0.68 / 0.29 | gun 0.79, shield 0.79, harden 0.60, sweep 0.36, extend 0.33, mirror 0.29, amp 0.22, decoy 0.08, repel 0.03, charge 0 | 873 |

Per seed, lifetime 2: BEST 3, 6, 3, 3, 3, 6; GREEDY 3, 6, 15, 9, 9, 9. Peak 0.39 GB per run (launcher).
Note (measurement fix): the life 1 and 2 runs searched wheel turns in the order -2..3, so on an empty or symmetric
wheel a turn that changed nothing was credited as a wheel turn (life 1 showed rot 0.94, all -1). From the life 3 run on,
the smallest turn is tried first. HP numbers are unaffected (it only picks between equal end boards); life 2 is rerun
clean in study B.
Reading:
- **Lifetime is the cliff the brief expected, with a narrow middle.** Lifetime 1 (P2's) collapses on this board: no slice
  is standing at turn start, so the wheel turn is pointless and two installs a turn can't meet 3-4 arrivals (BEST 38 of
  30). Lifetime 3 is P3 again: slices pile up and hold everything (0 lost by both policies). **Lifetime 2** is the only
  one with a fight: BEST 4, GREEDY 8.5, a gap.
- At lifetime 3 the wheel turns on 0.11-0.17 of turns only: with a full wheel, re-aiming moves as much away as it brings.

## Study B: pressure at lifetime 2, keep-1, fight 1 (6 seeds, beam 2; energy 2, hand 5 unless named)
"w34" = waves 3,3,3,4,3,4,3,4,4,3,4,4 (P3's); "w45" = 4,4,4,5,4,5,4,5,5,4,5,5.
| try | BEST lost (sd) | GREEDY lost (sd) | RANDOM | gap | rot BEST / GREEDY (BEST hist) | hand move BEST / GREEDY | dead | GREEDY play rate | s |
|---|---|---|---|---|---|---|---|---|---|
| b0 fight 2 main, w34, swap (clean rerun of A's life 2) | 4.0 (1.4) | 8.5 (3.6) | 77.5 | 4.5 | 0.30 / 0.08 (0:65 -1:13 +1:11 +-2:4) | 0.63 / 0.26 | 0.00 | gun .78 shield .79 decoy .50 harden .49 mirror .40 extend .29 sweep .23 amp .07 repel .05 charge .02 | 610 |
| **b1 w45, swap** | **20.0 (6.6)** | **27.0 (3.9)** | 98.5 | **7.0** | **0.43** / 0.12 (0:53 -1:20 +1:14 +-2:5 3:1) | 0.67 / 0.39 | 0.01 | gun .76 shield .79 decoy .57 harden .56 mirror .38 extend .27 sweep .22 amp .10 repel .10 charge 0 | 627 |
| b2 w34, hand 4 | 6.5 (3.2) | 15.5 (2.7) | 77.0 | 9.0 | 0.34 / 0.16 | 0.74 / 0.41 | 0.05 | gun 1.0 shield .80 decoy .69 mirror .47 harden .48 sweep .26 extend .23 repel .19 amp .10 charge .03 | 330 |
| b3 w34, keep-1 | 5.0 (4.8) | 8.0 (3.3) | 76.5 | 3.0 | 0.38 / 0.12 | 0.64 / 0.39 | 0.00 | gun .83 shield .73 decoy .45 harden .36 sweep .35 mirror .30 extend .26 amp .18 repel .08 charge 0 | 590 |
| e0 fight 1, waves 2,3x9 | 0.0 | 0.0 | 45.5 | 0 | - / 0.08 | - / 0.12 | 0.00 | gun .94 shield .51 extend .34 harden .06 | 290 |
| **e1 fight 1, waves 3,4x9 (shipped)** | **1.0 (1.4)** | **6.5 (2.1)** | 63.0 | 5.5 | 0.38 / 0.12 (0:48 -1:17 +1:13) | 0.68 / 0.15 | 0.00 | gun .86 shield .68 extend .33 harden .30 | 300 |

Per seed: b1 BEST 12, 18, 12, 24, 24, 30; GREEDY 21, 33, 30, 24, 27, 27. e1 GREEDY 3, 6, 9, 6, 6, 9.
Reading:
- **Fight 2 shipped: w45 at energy 2, main HP 32** (provisional, 6 seeds): GREEDY wins 5/6 at HP 31-33 (0.83), BEST 6/6
  at 31+, RANDOM never. The gap (7 HP) is the widest with a hard fight; hand 4 (b2) is the other way to the same band
  (gap 9, but 5 % dead hands and no harder than GREEDY's 15 of 30), kept as a lever.
- **The wheel turn is a planner's tool.** BEST turns on 0.30-0.43 of turns, both ways about evenly, and more under
  pressure (w45: 0.43); GREEDY (one turn ahead) turns on 0.08-0.16. A turn re-aims slices placed last turn (lifetime 2:
  each slice gets one free re-aim), so it pays only when last turn's installs were placed for it. That is the choice
  the brief wanted, but a human must plan one turn ahead to see it.
- **Swap vs keep-1 (w34, b0 vs b3):** the same loss within noise (GREEDY 8.5 vs 8.0, BEST 4.0 vs 5.0); keep is used
  more by GREEDY (0.39 vs 0.26) and gives GREEDY a slightly lower spread (3.3 vs 3.6) but BEST a higher one (4.8 vs 1.4).
  Measured again at the shipped w45 in study C.
- **Play rates (GREEDY):** GUN and SHIELD 0.7-1.0, DECOY / HARDEN / MIRROR 0.4-0.6, EXTEND / SWEEP 0.2-0.35; **AMP
  (0.07-0.18), REPEL (0.05-0.19) and CHARGE (0-0.03) are near-dead** at energy 2 (P3's trap in a milder form: with 2
  energy a slice nearly always beats a buff). No card is played every time.
- **Fight 1 shipped: waves 3, then nine of 4 (HP 20):** BEST 1.0, GREEDY 6.5 (all wins), RANDOM 63 (never wins: a
  random clicker is crushed, as in P3; the brief's "easy but not 0 HP for everyone" is met for careful play).

## Study C: swap vs keep-1 at the shipped fight 2, deck HP (w45, energy 2, lifetime 2; 6 seeds)
| try | BEST lost (sd) | GREEDY lost (sd) | RANDOM | hand move used BEST / GREEDY | rot BEST / GREEDY | GREEDY play rate | HP set (GREEDY win) |
|---|---|---|---|---|---|---|---|
| main, swap (= b1) | 20.0 (6.6) | 27.0 (3.9) | 98.5 | 0.67 / 0.39 | 0.43 / 0.12 | see b1 | **32** (0.83) |
| main, keep-1 | 28.5 (5.7) | 28.0 (4.5) | 101.0 | 0.65 / 0.45 | 0.36 / 0.10 | gun .74 shield .77 mirror .52 decoy .52 harden .56 extend .25 sweep .21 repel .17 amp .08 charge 0 | 32 (0.67) |
| guns, swap (beam 0) | - | 38.0 (4.5) | 98.0 | - / - | - / - | shield .77 gun .64 mirror .51 amp .13 charge 0 | **43** (0.83) |
| shields, swap (beam 0) | - | 15.5 (5.0) | 87.5 | - | - | shield .84 gun .81 harden .56 decoy .35 extend .28 repel .07 charge .04 | **22** (1.00; 21 would be 0.67) |
| tempo, swap (beam 0) | - | 38.5 (2.1) | 103.0 | - | - | shield .78 gun .69 repel .31 sweep .26 extend .09 charge .07 | **40** (0.83) |

Per seed GREEDY: keep 21, 24, 33, 33, 30, 27; guns 33, 42, 33, 45, 36, 39; shields 18, 9, 9, 15, 21, 21; tempo 36, 36, 39,
39, 39, 42. Batch peak 1.09 GB (the P2 runs of item D shared the batch).
Reading:
- **Swap vs keep-1, a careful player (GREEDY):** the same loss (27.0 vs 28.0), swap a little steadier (sd 3.9 vs 4.5),
  keep used a little more (0.45 vs 0.39 of turns). Both are live choices; neither dominates. **BEST under keep is not a
  ceiling** (28.5, no better than GREEDY): the beam keeps 2 keep variants per board and 24 candidates per node, so
  planning a keep two turns out is under-searched; the swap's BEST (20.0) sees the draw, which overstates it. Read
  GREEDY's columns for the comparison. Shipped default: swap (`--consistency=keep` or the Hand move button for keep).
- **Decks differ a lot on this board:** shields + HARDEN + EXTEND hold lanes cheaply when slices live 2 turns (GREEDY
  15.5), guns and tempo lose 38. HP evens them (22 / 32 / 40 / 43), provisional on 6 seeds at beam 0.
- **Near-dead cards (all studies):** AMP (0.07-0.18 when held), CHARGE (0-0.07), REPEL in main (0.05-0.17; 0.31 in tempo
  where it is a third of the deck). EXTEND in tempo 0.09. No card is played every time it is held.
