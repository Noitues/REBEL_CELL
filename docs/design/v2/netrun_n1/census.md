# D4-N1 netrun census on generated maps (game-v2, Shifting Waves E11 combat)

How the numbers are made (README.md has the detail): every fight is played once by its combat policy (fights.py, hp 999 so nobody dies mid-fight) into a pool;
a netrun walks a generated map (netrun2.gen_map, the shipped generator shape) and draws each fight from the pool of its kind; run HP 30 carries over and a fight whose
loss reaches the HP left kills the operative. The combat policies never read run HP, so this equals the carried run (tools/validate.py: 80 fights replayed at 4-8 HP,
0 mismatches). Netruns per row: 1000 generated maps (maps 1-1000, the same maps for every row); the CI is the 5-95 % range over 20-30 pool bootstraps x 300 netruns.
Pool fights read: 7331 (1 line(s) lost to a concurrent append).

## Fight pools (tier 1, HP lost per fight; N = Router, E = Elite lineup (also the layer-4 Rack), R = Rack lineup; "-" = no Adjuster)
| policy | N | N- | E | E- | R | R- |
|---|---|---|---|---|---|---|
| lookahead-2 (good) | 2.4 = 8.0 % (n 40, 0 HP 28 %) | 2.2 = 7.3 % (n 40, 0 HP 32 %) | 3.17 = 10.6 % (n 30, 0 HP 37 %) | 2.03 = 6.8 % (n 30, 0 HP 50 %) | 6.53 = 21.8 % (n 30, 0 HP 27 %) | 2.47 = 8.2 % (n 30, 0 HP 60 %) |
| greedy (okay) | 3.52 = 11.7 % (n 150, 0 HP 20 %) | 2.55 = 8.5 % (n 150, 0 HP 23 %) | 5.08 = 16.9 % (n 40, 0 HP 28 %) | 2.83 = 9.4 % (n 40, 0 HP 42 %) | 8.85 = 29.5 % (n 40, 0 HP 15 %) | 3.2 = 10.7 % (n 40, 0 HP 38 %) |
| novice (bad) | 7.85 = 26.2 % (n 60, 0 HP 2 %) | 6.13 = 20.4 % (n 100, 0 HP 6 %) | 9.85 = 32.8 % (n 40, 0 HP 0 %) | 7.35 = 24.5 % (n 40, 0 HP 8 %) | 17.05 = 56.8 % (n 40, 0 HP 0 %) | 9.62 = 32.1 % (n 40, 0 HP 2 %) |

## Task 1 (C7): generated map paths vs the old census path (Adjuster in every fight, E11)
Old path = Router, Router, Elite, Router, REST (9), Server Rack. Generated = 7 layers; the route chooser plans per policy (README). "HP at the final Rack" = HP on
arrival at the final Rack (runs that reach it). Deaths count where the run ended.
| policy | path | survival | CI | fights per run | took the L4 Rack | reached the final Rack | HP at the final Rack | HP left (survivors) | deaths by node |
|---|---|---|---|---|---|---|---|---|---|
| lookahead-2 (good) | old census path | 97.8 % | - | 5.0 | - | 99.8 % | 27.0 | 21.2 | Router 2, Elite 0, Rack 20 |
| lookahead-2 (good) | generated map | 84.0 % | (80, 90) | 6.21 | 64.8 % | 98.4 % | 17.3 | 13.6 | Router 8, Elite 6, L4 Rack 2, final Rack 144 |
| greedy (okay) | old census path | 86.8 % | - | 4.93 | - | 95.0 % | 23.9 | 17.0 | Router 30, Elite 20, Rack 82 |
| greedy (okay) | generated map | 82.7 % | (74, 86) | 5.23 | 32.9 % | 96.4 % | 20.8 | 14.8 | Router 8, Elite 14, L4 Rack 14, final Rack 137 |
| novice (bad) | old census path | 17.2 % | - | 4.03 | - | 38.9 % | 15.5 | 7.5 | Router 361, Elite 250, Rack 217 |
| novice (bad) | generated map | 8.4 % | (4, 11) | 4.28 | 21.2 % | 34.7 % | 8.8 | 5.8 | Router 319, Elite 215, L4 Rack 119, final Rack 263 |

Same, with the recommended Adjuster regime (task 3: Elite and Racks always, 1 in 3 Routers):
| policy | path | survival | fights per run | took the L4 Rack | HP at the final Rack | HP left (survivors) | deaths by node |
|---|---|---|---|---|---|---|---|
| lookahead-2 (good) | old census path | 95.6 % | 4.99 | - | 27.3 | 21.5 | Router 6, Elite 3, Rack 35 |
| lookahead-2 (good) | generated map | 83.5 % | 6.21 | 64.2 % | 17.6 | 13.9 | Router 12, Elite 7, L4 Rack 5, final Rack 141 |
| greedy (okay) | old census path | 90.7 % | 4.97 | - | 25.1 | 18.0 | Router 14, Elite 7, Rack 72 |
| greedy (okay) | generated map | 84.3 % | 5.36 | 37.9 % | 21.0 | 15.2 | Router 1, Elite 9, L4 Rack 8, final Rack 139 |
| novice (bad) | old census path | 28.5 % | 4.29 | - | 17.2 | 7.6 | Router 294, Elite 182, Rack 239 |
| novice (bad) | generated map | 11.0 % | 4.58 | 27.0 % | 10.1 | 6.2 | Router 243, Elite 246, L4 Rack 92, final Rack 309 |

## Task 2 (change 1): JACK OUT after the layer-4 Rack when HP < X (Adjuster regime: third)
Survival = not dead (an extraction survives). Clear = reached and won the final Rack. Netruns per cell: 1000; CI over 20 bootstraps x 300.
| policy | X | survival | CI | extracted | cleared | reached the final Rack | took the L4 Rack | fights per run |
|---|---|---|---|---|---|---|---|---|
| lookahead-2 (good) | never | 83.5 % | (81, 92) | 0.0 % | 83.5 % | 97.6 % | 64.2 % | 6.21 |
| lookahead-2 (good) | 6 | 84.1 % | (82, 92) | 1.3 % | 82.8 % | 96.7 % | 64.5 % | 6.19 |
| lookahead-2 (good) | 9 | 84.6 % | (83, 92) | 3.2 % | 81.4 % | 94.8 % | 64.6 % | 6.16 |
| lookahead-2 (good) | 12 | 85.9 % | (84, 93) | 7.6 % | 78.3 % | 90.7 % | 65.8 % | 6.07 |
| lookahead-2 (good) | 15 | 87.6 % | (86, 94) | 12.9 % | 74.7 % | 85.4 % | 66.0 % | 5.95 |
| lookahead-2 (good) | 18 | 88.6 % | (85, 93) | 18.6 % | 70.0 % | 79.8 % | 60.6 % | 5.82 |
| greedy (okay) | never | 84.3 % | (76, 88) | 0.0 % | 84.3 % | 98.2 % | 37.9 % | 5.36 |
| greedy (okay) | 6 | 84.4 % | (76, 88) | 2.6 % | 81.8 % | 94.7 % | 39.0 % | 5.33 |
| greedy (okay) | 9 | 84.9 % | (78, 88) | 5.9 % | 79.0 % | 91.3 % | 41.1 % | 5.28 |
| greedy (okay) | 12 | 85.4 % | (79, 89) | 11.6 % | 73.8 % | 85.4 % | 44.5 % | 5.21 |
| greedy (okay) | 15 | 85.8 % | (81, 90) | 20.2 % | 65.6 % | 76.2 % | 50.1 % | 5.09 |
| greedy (okay) | 18 | 85.8 % | (80, 90) | 26.8 % | 59.0 % | 69.6 % | 54.0 % | 5.0 |
| novice (bad) | never | 11.0 % | (6, 16) | 0.0 % | 11.0 % | 41.9 % | 27.0 % | 4.58 |
| novice (bad) | 6 | 18.2 % | (13, 23) | 7.8 % | 10.4 % | 37.7 % | 27.0 % | 4.47 |
| novice (bad) | 9 | 23.0 % | (17, 28) | 13.2 % | 9.8 % | 35.4 % | 27.0 % | 4.39 |
| novice (bad) | 12 | 26.0 % | (22, 31) | 16.9 % | 9.1 % | 33.4 % | 27.0 % | 4.33 |
| novice (bad) | 15 | 30.2 % | (25, 33) | 22.0 % | 8.2 % | 29.7 % | 27.0 % | 4.22 |
| novice (bad) | 18 | 32.1 % | (27, 36) | 24.4 % | 7.7 % | 27.8 % | 27.0 % | 4.17 |

Push-your-luck read: runs that captured the layer-4 Rack and pushed on (no extraction), by HP right after the capture (4000 netruns per policy):
| policy | 1-5 | 6-8 | 9-11 | 12-14 | 15-17 | 18-21 | 22-30 |
|---|---|---|---|---|---|---|---|
| lookahead-2 (good) | die 49 % (n 51, 1.75 fights left) | die 43 % (n 61, 2.03 fights left) | die 31 % (n 124, 2.19 fights left) | die 27 % (n 187, 2.18 fights left) | die 17 % (n 263, 2.29 fights left) | die 19 % (n 523, 2.66 fights left) | die 9 % (n 1446, 2.77 fights left) |
| greedy (okay) | die 53 % (n 66, 1.76 fights left) | die 17 % (n 69, 1.75 fights left) | die 22 % (n 119, 1.75 fights left) | die 19 % (n 165, 1.82 fights left) | die 17 % (n 193, 1.88 fights left) | die 6 % (n 282, 1.87 fights left) | die 11 % (n 528, 2.2 fights left) |
| novice (bad) | die 92 % (n 304, 1.38 fights left) | die 90 % (n 179, 1.59 fights left) | die 85 % (n 171, 1.83 fights left) | die 77 % (n 146, 2.02 fights left) | die 87 % (n 107, 2.11 fights left) | die 62 % (n 87, 2.21 fights left) | die 79 % (n 29, 2.69 fights left) |

## Task 3 (C2): Adjuster frequency
Normal fight = mean HP lost per Router as % of run HP 30 (bands: good 4-10, okay 8-15, novice 12-25). Survival on generated maps (1000 netruns; CI) and on the old path.
| policy | regime | normal fight | band | survival (generated) | CI | survival (old path) | fights per run | HP at the final Rack |
|---|---|---|---|---|---|---|---|---|
| lookahead-2 (good) | every fight (E11) | 8.0 % | 4-10 ok | 84.0 % | (80, 90) | 97.8 % | 6.21 | 17.3 |
| lookahead-2 (good) | Elite and Racks only | 7.3 % | 4-10 ok | 83.8 % | (78, 91) | 98.5 % | 6.22 | 17.5 |
| lookahead-2 (good) | Elite, Racks + 1 in 3 Routers | 7.6 % | 4-10 ok | 83.5 % | (77, 91) | 95.6 % | 6.21 | 17.6 |
| greedy (okay) | every fight (E11) | 11.7 % | 8-15 ok | 82.7 % | (74, 86) | 86.8 % | 5.23 | 20.8 |
| greedy (okay) | Elite and Racks only | 8.5 % | 8-15 ok | 85.9 % | (78, 90) | 91.8 % | 5.41 | 21.3 |
| greedy (okay) | Elite, Racks + 1 in 3 Routers | 9.6 % | 8-15 ok | 84.3 % | (76, 88) | 90.7 % | 5.36 | 21.0 |
| novice (bad) | every fight (E11) | 26.2 % | 12-25 MISS | 8.4 % | (4, 11) | 17.2 % | 4.28 | 8.8 |
| novice (bad) | Elite and Racks only | 20.4 % | 12-25 ok | 11.8 % | (7, 17) | 31.2 % | 4.71 | 10.4 |
| novice (bad) | Elite, Racks + 1 in 3 Routers | 22.3 % | 12-25 ok | 11.0 % | (6, 16) | 28.5 % | 4.58 | 10.1 |

## Task 4 (change 3): per-tier combat table (E_TIER; Adjuster regime third; starting deck at every tier)
Normal fight = 1/3 x N + 2/3 x N- (pool means). Step = this tier / the tier before (target 1.20-1.30). Survival: 1000 generated netruns at that tier (maps of that tier).
| tier | levers | policy | normal fight (pips, % of 30) | step | Router with / without Adjuster (n) | Elite (n) | Rack (n) | survival | fights per run | HP at the final Rack |
|---|---|---|---|---|---|---|---|---|---|---|
| T1 | E11: normal climax 2 units / width 4 / no Ring; waves of 2 units / width 4; 4 waves | lookahead-2 (good) | 2.27 (7.6 %) | - | 2.4 / 2.2 (40 / 40) | 3.17 (30) | 6.53 (30) | 83.5 % | 6.21 | 17.6 |
| T1 |  | greedy (okay) | 2.87 (9.6 %) | - | 3.52 / 2.55 (150 / 150) | 5.08 (40) | 8.85 (40) | 84.3 % | 5.36 | 21.0 |
| T1 |  | novice (bad) | 6.7 (22.3 %) | - | 7.85 / 6.13 (60 / 100) | 9.85 (40) | 17.05 (40) | 11.0 % | 4.58 | 10.1 |
| T2 | normal climax 3 units / width 6, no Ring (E_NODEN=0,0,10,3,6,0); Elite / Rack as T1 | lookahead-2 (good) | - (- %) | - | None / 2.83 (0 / 12) | 3.17 (30) | 6.53 (30) | not measured | - | - |
| T2 |  | greedy (okay) | 3.75 (12.5 %) | 1.31 | 4.97 / 3.15 (150 / 150) | 5.08 (40) | 8.85 (40) | 79.5 % | 5.14 | 20.6 |
| T2 |  | novice (bad) | 9.04 (30.1 %) | 1.35 | 10.62 / 8.25 (40 / 100) | 9.85 (40) | 17.05 (40) | 7.1 % | 4.02 | 9.9 |
| T3 | T2 + waves of 3 units / width 5 on every node (E_WU=3 E_WMAX=5) | lookahead-2 (good) | - (- %) | - | None / 2.75 (0 / 12) | None (0) | None (0) | not measured | - | - |
| T3 |  | greedy (okay) | 5.27 (17.6 %) | 1.41 | 6.97 / 4.42 (150 / 150) | 6.3 (30) | 13.27 (30) | 60.5 % | 4.51 | 20.0 |
| T3 |  | novice (bad) | 14.38 (47.9 %) | 1.59 | 17.45 / 12.85 (40 / 100) | 16.3 (30) | 27.4 (30) | 0.4 % | 2.71 | 8.8 |
| T4 | T2 + waves of 3 units / full ring on every node (E_WU=3 E_WMAX=6) | lookahead-2 (good) | - (- %) | - | None / 2.9 (0 / 10) | None (0) | None (0) | not measured | - | - |
| T4 |  | greedy (okay) | 7.18 (23.9 %) | 1.36 | 9.73 / 5.9 (60 / 120) | 10.64 (25) | 16.04 (25) | 35.9 % | 3.91 | 18.0 |
| T4 |  | novice (bad) | 18.19 (60.6 %) | 1.26 | 21.87 / 16.35 (30 / 60) | 22.48 (25) | 31.36 (25) | 0.0 % | 2.29 | 9.5 |

## Task 5 (C8): Heat 50 / ICE 7 lever (T1, base = the third regime; target greedy x1.15 per normal fight)
| policy | base normal fight | candidate | normal fight | x base | survival (generated, base -> lever) |
|---|---|---|---|---|---|
| lookahead-2 (good) | 2.27 | Adjuster in every Router | 2.4 | 1.057 | 83.5 % -> 84.0 % |
| lookahead-2 (good) | 2.27 | Adjuster in 2 of 3 Routers | 2.33 | 1.028 | - |
| greedy (okay) | 2.87 | Adjuster in every Router | 3.52 | 1.226 | 84.3 % -> 82.7 % |
| greedy (okay) | 2.87 | Adjuster in 2 of 3 Routers | 3.2 | 1.113 | - |
| greedy (okay) | 2.87 | climax +1 unit +1 width (E_HEATCLX=1) (n 150 / 150) | 3.19 | 1.111 | - |
| greedy (okay) | 2.87 | waves of 3 units / width 5 (n 40 / 120) | 3.65 | 1.272 | - |
| greedy (okay) | 2.87 | climax width +1 (E_HEATCLW=1) (n 150 / 150) | 3.08 | 1.073 | - |
| greedy (okay) | 2.87 | Packet hit +1 (n 150 / 150) | 2.98 | 1.038 | - |
| greedy (okay) | 2.87 | step mix 0,1,1,1,2,2 (n 150 / 150) | 2.78 | 0.969 | - |
| novice (bad) | 6.7 | Adjuster in every Router | 7.85 | 1.172 | 11.0 % -> 8.4 % |
| novice (bad) | 6.7 | Adjuster in 2 of 3 Routers | 7.28 | 1.086 | - |
| novice (bad) | 6.7 | climax +1 unit +1 width (E_HEATCLX=1) (n 40 / 100) | 8.11 | 1.21 | - |
| novice (bad) | 6.7 | climax width +1 (E_HEATCLW=1) (n 40 / 100) | 6.94 | 1.036 | - |
| novice (bad) | 6.7 | Packet hit +1 (n 40 / 100) | 7.27 | 1.085 | - |
| novice (bad) | 6.7 | step mix 0,1,1,1,2,2 (n 40 / 100) | 6.91 | 1.031 | - |

Recommended lever (Adjuster in 2 of 3 Routers instead of 1 of 3) at every tier (the tier pools of task 4; survival: 1000 generated netruns):
| policy | tier | normal fight, base | with Heat 50 | x base | survival base -> Heat 50 |
|---|---|---|---|---|---|
| lookahead-2 (good) | T1 | 2.27 | 2.33 | 1.028 | 83.5 % -> 83.7 % |
| greedy (okay) | T1 | 2.87 | 3.2 | 1.113 | 84.3 % -> 83.9 % |
| greedy (okay) | T2 | 3.75 | 4.36 | 1.163 | 79.5 % -> 77.7 % |
| greedy (okay) | T3 | 5.27 | 6.12 | 1.161 | 60.5 % -> 55.7 % |
| greedy (okay) | T4 | 7.18 | 8.46 | 1.178 | 35.9 % -> 29.2 % |
| novice (bad) | T1 | 6.7 | 7.28 | 1.086 | 11.0 % -> 8.9 % |
| novice (bad) | T2 | 9.04 | 9.83 | 1.088 | 7.1 % -> 5.1 % |
| novice (bad) | T3 | 14.38 | 15.92 | 1.107 | 0.4 % -> 0.2 % |
| novice (bad) | T4 | 18.19 | 20.03 | 1.101 | 0.0 % -> 0.0 % |

