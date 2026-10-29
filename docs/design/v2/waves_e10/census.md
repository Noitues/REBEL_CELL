# D4-E10 Shifting Waves, tenth pass: census

Fast census through `tuning/fast.py` (shared harness `_common_K/census.py`; the score is E10 HP-first unless a row says E9 score): greedy seeds 1..100, lookahead-2 1..30,
sensible novice 1..30, and for the best tier lookahead-3 (two future turns) and strong = best-of-3 greedy rollouts to the fight end, each seeds 1..15.
HP taken = mean HP lost per enemy turn over max HP. Zero turns = share of turns with something landing (raw > 0) that cost 0 HP.
Turn 2 at 0 HP = share of seeds whose turn 2 cost 0 HP under that policy ("can" = some line of turn 2 takes 0 HP, on the lookahead-2 path).
Real choice, **E9 definition** = share of greedy turns with 2+ Pareto lines (damage + 25 x kills, -HP, setup) within 25 % of the best E9 score.
Real choice, **E10 definition** = share of greedy turns with 2+ outcome-distinct Pareto lines (fewer HP, fewer slice pips, more damage) within 1 HP of the least-HP line (band 0 in brackets).
Forecast value = share of lookahead-2 turns whose chosen line has a different outcome than the greedy (this-turn best) line.

## Skill tiers (E10 CHOSEN = `fin15`, the sim.py defaults)
| policy (tier) | fights | win | HP taken / enemy turn | band | zero-damage landing turns | turn 2 at 0 HP | turns | HP lost per fight | refunds / fight | stars |
|---|---|---|---|---|---|---|---|---|---|---|
| lookahead-3 (best) | 15 | 80% | 9.4% | 0-5 % MISS | 41% | 53% | 6.93 | 9.6 of 15 | 1.73 | 1.4 |
| strong, best-of-3 rollouts (best) | 15 | 73% | 8.8% | 0-5 % MISS | 53% | 33% | 6.6 | 8.1 of 15 | 1.4 | 1.33 |
| lookahead-2 (good / great) | 30 | 77% | 9.4% | 4-10 % ok | 50% | 57% | 6.8 | 8.8 of 15 | 1.63 | 1.17 |
| greedy (okay) | 100 | 47% | 13.9% | 8-15 % ok | 43% | 49% | 6.61 | 11.5 of 15 | 1.26 | 0.71 |
| sensible novice (bad) | 30 | 20% | 20.3% | 12-20 % MISS | 20% | 20% | 5.87 | 14.4 of 15 | 0.77 | 0.4 |

## Variants (each change alone on E9, then combined; greedy 100 / lookahead-2 30 / novice 30)
| variant | greedy win | look win | HP taken g / l / novice | spread g - l | turn 2 at 0 HP g / l (can) | real choice E9 def / E10 def (band 0) | forecast value | refunds / fight g / l | Trigger g / l | Twist g / l | lowest card g / l | plan-capped |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E9 rerun in E10 code (E9 score, no refund, E9 opening) | 65% | 87% | 10.9% / 6.7% / 18.0% | 4.2 | 78% / 77% (80%) | 53% / 45% (13%) | 22% | 0.0 / 0.0 | 41% / 42% | 13% / 22% | Spin3 12% / Spin3 10% | 19 of 675 |
| HP-first score alone | 60% | 87% | 12.2% / 7.7% / 17.7% | 4.5 | 85% / 90% (90%) | 54% / 44% (12%) | 24% | 0.0 / 0.0 | 40% / 41% | 13% / 18% | Spin3 12% / Spin3 11% | 20 of 675 |
| HP-first, tie weight x8 (TIEW 2) | 60% | 80% | 12.2% / 7.8% / 17.7% | 4.4 | 85% / 83% (83%) | 54% / 44% (12%) | 20% | 0.0 / 0.0 | 40% / 40% | 13% / 19% | Spin3 12% / Spin3 10% | 20 of 675 |
| HP-first, TIEW 6, PIPW 100 | 60% | 80% | 12.2% / 7.8% / 17.7% | 4.4 | 85% / 83% (83%) | 54% / 44% (12%) | 20% | 0.0 / 0.0 | 40% / 40% | 13% / 19% | Spin3 12% / Spin3 10% | 20 of 675 |
| refund +1 RAM, cap 1, alone (E9 score) | 68% | 83% | 10.9% / 7.3% / 18.4% | 3.6 | 78% / 80% (83%) | 54% / 46% (13%) | 23% | 1.24 / 1.13 | 41% / 42% | 13% / 21% | Spin3 12% / Spin3 12% | 20 of 674 |
| refund +1 RAM, cap 2, alone | 68% | 83% | 10.8% / 7.3% / 18.4% | 3.5 | 78% / 80% (83%) | 54% / 46% (13%) | 23% | 1.43 / 1.4 | 41% / 42% | 13% / 21% | Spin3 12% / Spin3 12% | 21 of 674 |
| refund draw 1, cap 1, alone | 67% | 83% | 11.0% / 7.0% / 17.8% | 4.0 | 80% / 77% (80%) | 55% / 44% (13%) | 21% | 1.31 / 1.37 | 42% / 41% | 14% / 22% | Spin3 13% / Spin3 12% | 22 of 663 |
| RAM 3 on turns 1-2, alone | 66% | 87% | 11.6% / 6.9% / 17.0% | 4.7 | 78% / 77% (83%) | 54% / 46% (12%) | 20% | 0.0 / 0.0 | 43% / 43% | 12% / 21% | Spin3 11% / Spin3 10% | 12 of 674 |
| hand 4 on turns 1-2, alone | 59% | 73% | 12.1% / 7.9% / 18.9% | 4.2 | 72% / 77% (83%) | 50% / 46% (9%) | 21% | 0.0 / 0.0 | 40% / 41% | 12% / 19% | Spin3 11% / Spin3 12% | 7 of 681 |
| waves 1-2 of 3 units / width 5, alone | 50% | 73% | 13.7% / 9.0% / 21.8% | 4.7 | 74% / 73% (87%) | 54% / 50% (15%) | 16% | 0.0 / 0.0 | 43% / 43% | 11% / 20% | Twist 11% / Spin3 9% | 28 of 668 |
| waves 1-2 of 3 units / width 6, alone | 44% | 73% | 14.6% / 9.3% / 23.0% | 5.3 | 74% / 77% (87%) | 54% / 50% (14%) | 21% | 0.0 / 0.0 | 44% / 44% | 10% / 18% | Twist 10% / Spin3 10% | 30 of 662 |
| HP-first + RAM refund + waves 1-2 3/6 | 41% | 73% | 15.6% / 9.4% / 24.7% | 6.2 | 82% / 87% (87%) | 57% / 48% (13%) | 21% | 1.45 / 1.67 | 44% / 45% | 10% / 18% | Twist 10% / Spin3 10% | 38 of 671 |
| HP-first + refund + waves 1-2 3/6 grown +1 + hand 4 | 28% | 60% | 17.9% / 12.2% / 31.1% | 5.7 | 61% / 50% (57%) | 53% / 47% (10%) | 24% | 1.56 / 1.67 | 44% / 45% | 8% / 16% | Twist 8% / Pull 5% | 31 of 639 |
| f1 + HP 14 | 35% | 67% | 16.4% / 11.0% / 28.3% | 5.4 | 61% / 50% (57%) | 54% / 47% (9%) | 24% | 1.57 / 1.7 | 43% / 45% | 8% / 17% | Twist 8% / Pull 5% | 31 of 650 |
| HP-first + refund + wave 1 only 3/6 grown +1 + hand 4 (HP 12) | 35% | 57% | 16.4% / 10.8% / 23.0% | 5.6 | 49% / 57% (63%) | 55% / 50% (9%) | 19% | 1.24 / 1.57 | 44% / 44% | 7% / 16% | Twist 7% / Pull 8% | 14 of 652 |
| g1 + HP 13 | 37% | 67% | 15.4% / 10.2% / 21.9% | 5.2 | 49% / 57% (63%) | 55% / 50% (9%) | 18% | 1.26 / 1.57 | 44% / 44% | 7% / 16% | Twist 7% / Pull 8% | 14 of 657 |
| E10 CHOSEN: g1 + HP 15 | 47% | 77% | 13.9% / 9.4% / 20.3% | 4.5 | 49% / 57% (63%) | 56% / 50% (9%) | 17% | 1.26 / 1.63 | 44% / 44% | 7% / 15% | Twist 7% / Pull 8% | 14 of 661 |
| g1 + HP 16 | 49% | 77% | 13.2% / 8.8% / 18.9% | 4.4 | 49% / 57% (63%) | 56% / 50% (9%) | 17% | 1.25 / 1.63 | 44% / 44% | 7% / 15% | Twist 7% / Pull 8% | 14 of 667 |

## Chosen variant vs targets
| target | value | verdict |
|---|---|---|
| best (strong search) HP taken 0-5 %, clearly below lookahead-2 | lookahead-3 9.4%, rollouts 8.8% (lookahead-2 9.4%) | MISS / MISS |
| lookahead-2 HP taken 4-10 % | 9.4% | ok |
| greedy HP taken 8-15 % | 13.9% | ok |
| sensible novice HP taken 12-20 % | 20.3% | MISS |
| greedy win 50-70 % | 47% | MISS |
| lookahead-2 win 70-88 % | 77% | ok |
| turn 2 at 0 HP under lookahead-2 <= 50 % of seeds | 57% (some line reaches 0: 63%) | MISS |
| real choice >= 60 % | E9 def 56%, E10 def 50% (band 0: 9%) | E9 def MISS, E10 def MISS |
| forecast value >= 30 % | 17% | MISS |
| Trigger >= 25 % of turns | 44% / 44% | ok |
| Twist >= 10 % | 7% / 15% | MISS |
| every card >= 4 % | lowest 7% | ok |
| fight = waves (6) + 1-2 turns | 6.61 / 6.8 (won fights 6.98 / 7.0) | MISS (won fights) |
| plan cap hit on <= 5 % of turns | 14 of 661 greedy turns; plans per turn mean 864, max 5000 | ok |

## Card use, chosen variant (share of turns whose line plays at least one copy)
| card | greedy | lookahead-2 | lookahead-3 | rollouts | novice |
|---|---|---|---|---|---|
| Brace | 27% | 28% | 27% | 26% | 28% |
| Firewall | 18% | 16% | 18% | 15% | 26% |
| Hold | 21% | 22% | 20% | 19% | 3% |
| Nudge | 38% | 41% | 43% | 30% | 38% |
| Pull | 10% | 8% | 10% | 10% | 4% |
| Shove | 19% | 18% | 14% | 16% | 18% |
| Spin2 | 29% | 32% | 28% | 34% | 32% |
| Spin3 | 12% | 9% | 12% | 10% | 13% |
| Strike | 33% | 33% | 33% | 30% | 34% |
| Trigger | 44% | 44% | 46% | 42% | 44% |
| Twist | 7% | 15% | 14% | 15% | 4% |

## Mechanics per fight (greedy / lookahead-2 / lookahead-3)
| measure | value |
|---|---|
| landings on the tower | 14.08 / 13.17 / 14.07 |
| landings blocked by a Brace | 1.76 / 1.9 / 1.87 |
| pips soaked by slices instead of HP | 4.37 / 4.23 / 4.33 |
| Triggers that hit a unit | 3.21 / 3.33 / 3.53 |
| units killed by a Trigger hit | 1.36 / 1.83 / 1.93 |
| kill refunds paid | 1.26 / 1.63 / 1.73 |

HP-first ranking: on a greedy turn 61.8 lines take 0 HP on average; the HP-first best line ranks 5.49 on the E9 score (mean).
Ring-climax fights: 20 greedy, won 40% (look 78% of 9). Max count on one unit 12 pips; board total mean 64.0, max 110.
Stars per fight: greedy 0.71, lookahead-2 1.17, lookahead-3 1.4.

## Notes
- **HP-first scoring does not open the ceiling.** It costs every planner about 1 point of HP taken (greedy 10.9 -> 12.2 %, lookahead-2 6.7 -> 7.7 % on E9 numbers): damage dealt now is what keeps the next landings small, and the tie-break weight alone does not bring it back (TIEW 0.25, 2 and 6 measure the same to the digit, since the ranking is lexicographic either way).
  With it, lookahead-3 (9.4 %) equals lookahead-2 (9.4 %) and rollouts take 8.8 %. Deeper search still buys at most 0.6 points. What is left is forced by the draw and the lineup, as in E9.
- **The BEST line is now the least-HP line.** On a greedy turn about 62 lines take the least HP on average; the HP-first best ranks about 5th on the E9 score (the E9 planner picked a line that took more HP on those turns).
- **The refund is cheap and small.** +1 RAM, cap 1: 1.3-1.7 refunds per fight, lookahead -4 win points / greedy +3 (noise at 30 seeds). Cap 2 adds only 0.2-0.3 refunds per fight. Draw 1 measures the same as +1 RAM.
  The refund does not widen the lookahead-2 / deeper gap. +1 RAM cap 1 is kept (simplest to read: a RAM pip pops). Note the draw is seeded by the state, so the planners see the drawn card (perfect information).
- **Turn 2 is hard to make hard.** Every single lever leaves turn 2 at 0 HP on 72-80 % of lookahead-2 seeds: RAM 3 on turns 1-2 (77 %), hand 4 (77 %), denser waves 1-2 (73-77 %), even RAM 2 on turn 2 (diagnostic: 16 of 20 greedy seeds). The cause is Brace plus soak:
  on turn 2 every slice is intact, so one Brace and the soak absorb a whole landing, at the price of slice pips. Only a pre-grown, full-ring wave 1 (3 units, width 6, +1 hit) with a hand of 4 brings it to 49 % greedy / 57 % lookahead-2.
  That also makes the whole fight harder (HP 12: greedy 35 %, lookahead-2 57 %), so the chosen build pays it back with HP 15.
- **Real choice stays at 50-56 % on both definitions**, and forecast value fell to 17 %: under an HP-first score, lookahead-2 agrees with greedy more often (same HP, different tie-break).
