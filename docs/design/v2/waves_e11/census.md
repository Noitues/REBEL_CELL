# D4-E11 Shifting Waves, eleventh pass: census

Netrun census through `tuning/netrun.py` (policies as E10's `tuning/fast.py`; HP-first score). Chosen build = the sim.py defaults: RUN HP 30, 4 waves, netrun Router > Router > Elite > Router > REST (30 %) > Server Rack. The per-fight table is `fin_main,fin_best` (no heal, so every fight is played at the HP the run brings in without the REST); survival with the chosen REST is the next table (`h1_rest30,h1_look`).
HP lost per fight = HP the operative loses in that fight (all landings and Trigger tower hits), as % of RUN HP. A fight played at low HP still counts its full loss.
Survival = share of netruns that clear every node. Real choice = E10's new definition (2+ outcome-distinct Pareto lines within 1 HP of the least-HP line, greedy turns). Forecast value = share of lookahead-2 turns whose line has a different outcome than the greedy line.

## Per-fight tiers and netrun survival (chosen build)
| policy (tier) | netruns | survival, no heal | survival target (with the REST) | HP lost per normal fight | band | turns per normal fight | Elite fight | Rack fight | normal fights at 0 HP | fights reached |
|---|---|---|---|---|---|---|---|---|---|---|
| lookahead-3 (best) | 15 | 100% | 95-100 % ok | 1.96 pips = 6.5% | 0-3 % MISS | 4.89 | 2.93 pips = 9.8% (15) | 3.27 pips = 10.9% (15) | 31% | 5.0 |
| rollouts, best-of-3 (best) | 15 | 100% | 95-100 % ok | 1.67 pips = 5.6% | 0-3 % MISS | 4.73 | 2.4 pips = 8.0% (15) | 4.0 pips = 13.3% (15) | 44% | 5.0 |
| lookahead-2 (good) | 30 | 97% (REST: 100%) | 85-100 % ok | 1.91 pips = 6.4% | 4-10 % ok | 4.83 | 2.8 pips = 9.3% (30) | 5.4 pips = 18.0% (30) | 38% | 5.0 |
| greedy (okay) | 100 | 75% (REST: 90%) | 80-90 % ok | 3.22 pips = 10.7% | 8-15 % ok | 4.81 | 4.82 pips = 16.1% (99) | 8.03 pips = 26.8% (94) | 25% | 4.91 |
| sensible novice (bad) | 40 | 5% (REST: 15%) | 15-40 % ok | 8.12 pips = 27.1% | 12-25 % MISS | 4.75 | 8.32 pips = 27.7% (37) | 9.08 pips = 30.3% (13) | 6% | 3.9 |

## Netrun survival with the chosen heal (`rest`, REST 30 % before the Rack); per-fight losses as above
| policy | netruns | survival (heal) | survival (no heal, table above) | HP left at the end (survivors) | healed per run | deaths by fight index |
|---|---|---|---|---|---|---|
| lookahead-2 (good) | 20 | 100% | 97% | 24.0 | 6.25 | {'0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0} |
| greedy (okay) | 60 | 90% | 75% | 18.6 | 7.77 | {'0': 0, '1': 1, '2': 1, '3': 1, '4': 3, '5': 0} |
| sensible novice (bad) | 40 | 15% | 5% | 9.3 | 2.92 | {'0': 0, '1': 3, '2': 11, '3': 13, '4': 7, '5': 0} |

Deaths by fight (index in the netrun, REST counted): look3 {'0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0}; strong {'0': 0, '1': 0, '2': 0, '3': 0, '4': 0, '5': 0}; look {'0': 0, '1': 0, '2': 0, '3': 0, '4': 1, '5': 0}; greedy {'0': 0, '1': 1, '2': 1, '3': 4, '4': 19, '5': 0}; novice {'0': 0, '1': 3, '2': 11, '3': 13, '4': 11, '5': 0}

## Variants (fight mode: standalone fights at full HP, MAXHP 99 so nobody dies; HP lost shown in pips and as % of the chosen RUN HP)
| variant | waves | turns g / l | normal HP lost g / l / n (pips) | as % of RUN HP | Elite g / l / n | Rack g / l / n | real choice | forecast value | Trigger g | lowest card g | plan-capped |
|---|---|---|---|---|---|---|---|---|---|---|---|
| E10 opening + E10 climax (4 waves) | 4 | 5.0 / 4.9 | 9.37 / 6.5 / 17.4 | 31.2 / 21.7 / 58.0 % | 7.33 / 3.6 / 15.75 | 14.47 / 8.0 / 27.75 | 45% | 12% | 38% | Twist 8% | 4 of 150 |
| plain opening + E10 climax | 4 | 5.0 / 5.0 | 5.4 / 3.3 / 9.67 | 18.0 / 11.0 / 32.2 % | 5.33 / 2.6 / 16.0 | 8.87 / 4.6 / 22.38 | 42% | 18% | 33% | Spin3 10% | 5 of 150 |
| b + Packet hit 1 | 4 | 5.0 / 5.0 | 4.03 / 3.4 / 10.27 | 13.4 / 11.3 / 34.2 % | 5.07 / 2.8 / 11.0 | 7.07 / 4.8 / 22.62 | 43% | 20% | 33% | Twist 10% | 5 of 150 |
| b + every hit -1 | 4 | 5.0 / 5.0 | 3.53 / 3.0 / 7.87 | 11.8 / 10.0 / 26.2 % | 5.27 / 2.4 / 11.12 | 9.4 / 6.2 / 23.62 | 41% | 24% | 35% | Twist 11% | 3 of 150 |
| b + climax 2 units / width 4 / no Ring (CHOSEN Router) | 4 | 4.85 / 5.0 | 4.12 / 2.25 / 7.15 | 13.7 / 7.5 / 23.8 % | 5.65 / 2.83 / 13.6 | 9.85 / 3.83 / 20.9 | 43% | 17% | 35% | Twist 8% | 3 of 194 |
| n1 with 5 waves | 5 | 5.78 / 5.83 | 6.05 / 2.83 / 15.3 | 20.2 / 9.4 / 51.0 % | 9.85 / 3.83 / 20.9 | 9.25 / 1.67 / 21.2 | 45% | 20% | 38% | Twist 11% | 5 of 231 |
| n1 + Pull 1 RAM | 4 | 4.85 / 4.92 | 3.9 / 2.33 / 7.25 | 13.0 / 7.8 / 24.2 % | 4.4 / 2.5 / 9.7 | 10.1 / 6.17 / 18.0 | 43% | 19% | 35% | Twist 9% | 2 of 194 |
| n1 + Twist 1 RAM | 4 | 4.88 / 5.0 | 3.92 / 2.5 / 7.25 | 13.1 / 8.3 / 24.2 % | 4.95 / 2.33 / 9.7 | 9.15 / 5.83 / 17.9 | 43% | 15% | 34% | Twist 1% | 1 of 195 |
| netrun, Elite grown +1 (no heal) | 4 | 4.78 / 4.81 | 3.28 / 2.06 / 7.95 | 10.9 / 6.9 / 26.5 % | 3.92 / 1.67 / 9.46 | 9.24 / 4.42 / 7.75 | 46% | 18% | 38% | Spin3 13% | 17 of 573 |
| netrun, mild Elite / Rack (no heal) | 4 | 4.79 / 4.81 | 3.31 / 2.06 / 7.86 | 11.0 / 6.9 / 26.2 % | 2.65 / 1.92 / 7.73 | 5.58 / 2.5 / 9.07 | 46% | 18% | 40% | Twist 13% | 17 of 575 |
| netrun, Elite = E10 climax (no heal) | 4 | 4.79 / 4.81 | 3.28 / 2.06 / 8.12 | 10.9 / 6.9 / 27.1 % | 3.7 / 2.25 / 8.32 | 8.84 / 4.67 / 9.08 | 46% | 18% | 38% | Twist 12% | 16 of 570 |
| netrun, post-fight heal 1 (greedy / novice) | 4 | 4.79 / None | 3.3 / - / 8.27 | 11.0 / 0.0 / 27.6 % | 3.9 / - / 8.81 | 9.51 / - / 11.18 | 46% | 0% | 37% | Spin3 13% | 27 of 858 |
| netrun, REST 30 % (CHOSEN, greedy / novice) | 4 | 4.8 / None | 3.31 / - / 8.12 | 11.0 / 0.0 / 27.1 % | 3.9 / - / 8.32 | 8.11 / - / 13.77 | 46% | 0% | 37% | Spin3 13% | 26 of 855 |

## Card use (share of turns whose line plays at least one copy)
Before = E10 rules with Trace (`e10ref_4w`, same 4-wave lineup, E10 sim read-only); after = E11 without Trace (`a0_after`, fight mode, same lineup); chosen = the netrun census.
| card | RAM cost | before g / l | after g / l | chosen netrun g / l / l3 / rollouts / novice |
|---|---|---|---|---|
| Brace | 1 | 26% / 27% | 24% / 25% | 24% / 23% / 24% / 26% / 23% |
| Firewall | 2 | 17% / 12% | 21% / 23% | 20% / 18% / 18% / 16% / 24% |
| Hold | 0 | 22% / 20% | 22% / 17% | 20% / 20% / 20% / 20% / 1% |
| Nudge | 1 | 40% / 42% | 36% / 33% | 36% / 33% / 33% / 31% / 34% |
| Pull | 0 | 15% / 18% | 22% / 18% | 21% / 17% / 17% / 20% / 6% |
| Shove | 2 | 24% / 18% | 23% / 22% | 25% / 24% / 23% / 24% / 23% |
| Spin2 | 1 | 34% / 30% | 29% / 30% | 29% / 30% / 29% / 27% / 34% |
| Spin3 | 1 | 10% / 18% | 9% / 14% | 13% / 13% / 15% / 14% / 14% |
| Strike | 1 | 35% / 30% | 35% / 31% | 36% / 34% / 35% / 35% / 35% |
| Trigger | 1 | 34% / 35% | 35% / 38% | 38% / 41% / 41% / 44% / 34% |
| Twist | 0 | 6% / 13% | 8% / 15% | 14% / 18% / 15% / 19% / 4% |

## Chosen build vs targets
| target | value | verdict |
|---|---|---|
| lookahead-3 (best): HP lost per normal fight 0-3 % | 6.5% | MISS |
| lookahead-3 (best): netrun survival 95-100 % (no-heal run only) | 100% (REST can only raise it) | ok |
| rollouts, best-of-3 (best): HP lost per normal fight 0-3 % | 5.6% | MISS |
| rollouts, best-of-3 (best): netrun survival 95-100 % (no-heal run only) | 100% (REST can only raise it) | ok |
| lookahead-2 (good): HP lost per normal fight 4-10 % | 6.4% | ok |
| lookahead-2 (good): netrun survival with the REST 85-100 % (coordinator) | 100% (20 runs) | ok |
| greedy (okay): HP lost per normal fight 8-15 % | 10.7% | ok |
| greedy (okay): netrun survival with the REST 80-90 % (coordinator) | 90% (60 runs) | ok |
| sensible novice (bad): HP lost per normal fight 12-25 % | 27.1% | MISS |
| sensible novice (bad): netrun survival with the REST 15-40 % (coordinator) | 15% (40 runs) | ok |
| Trigger on >= 25 % of turns | 38% / 41% | ok |
| every card on >= 4 % of turns | lowest Spin3 13% | ok |
| plan cap hit on <= 5 % of turns | 40 of 1434 greedy normal turns | ok |
| fight = waves (4) + 1-2 turns; designer addendum: about 4-5 turns | normal 4.81 (fights that end early on an Adjuster kill or a loss pull it below 5) (lookahead-2 4.83) | ok |
| a netrun is about 5 combats | 5 combats | ok |
| real choice (report) | 47% (band 0: 13%) | report |
| forecast value (report) | 16% | report |

## Notes
- **Almost all HP is lost to the climax.** On a 4-wave Router (greedy, 40 fights), 3.25 of 4.1 pips per fight come from the climax Payload, and the turn the climax lands
  carries about 80 % of the fight's HP loss (measured at the E10 climax). Lowering every unit's hit by 1 barely moved greedy (5.4 -> 3.5 pips at the E10 climax); shrinking the climax (2 units, width 4,
  no Ring) did (5.4 -> 4.1 pips) and kept the skill spread (lookahead-2 2.25, novice 7.2 pips). So the climax size is the per-fight lever, and the Elite / Rack are the E10 climax.
- **Fight length.** 4 waves = 4.8 turns per Router fight (5 with the climax), 5 waves = 5.8, 6 waves (E10) = 6.6-7. With 5 waves the same climax costs greedy 6.05 pips,
  lookahead-2 2.8 and the novice 15.3 per normal fight: that needs RUN HP about 45-50 to sit in the bands. Recommended: **4 waves with RUN HP 30**.
- **E10's harder opening is off.** With HP carried over it doubled the normal fight's cost (greedy 9.4 vs 5.4 pips at the E10 climax, 4 waves).
- **Elite entry growth does nothing measurable.** Units entering grown +1 changed greedy Elite / Rack losses by less than the noise (r1 vs r3, 40 netruns), so the Elite is
  just the E10 climax and the Rack adds one wave. A milder Rack (normal climax + growth, r2) lifts greedy survival to 85 % with no heal but leaves the novice at 5 %.
- **The heal is what moves the novice.** No heal: greedy 75 %, novice 5 %. A post-fight heal of 1 pip: greedy 83 %, novice 8 %. A REST of 30 % before the Rack:
  greedy 90 %, novice 15 %. The novice dies across fights 2-5 (not only at the Rack), because its normal-fight loss (27 % of RUN HP) is above its band; 1.5 of its 8.1 pips per
  fight are lost to a random soak pick alone (diag2.py). Making the novice's soak "sensible" would be a policy change, not a rule change, so it is reported only.
- **Trace removal.** Same lineup, E10 rules with Trace (before) vs E11 (after): the formerly-Trace cards are played a little more (Pull 15 -> 22 % of greedy turns,
  Firewall 17 -> 21 %, Twist 6 -> 8 %, Trigger 34 -> 35 %), and HP per fight does not change beyond noise. Pull at 1 RAM (`t1_pull1`) halves its use (22 -> 10 %) with no
  HP change; Twist at 1 RAM (`t2_twist1`) kills it (1 %). Pull, Twist and Hold stay at 0 RAM: each is one copy and once per turn, so none is a free repeatable tie-break.
- **The skill ceiling gap is still there.** See the tier table: lookahead-3 and rollouts barely beat lookahead-2 per normal fight (known; not worked on).
- **Missing / partial results.** One `fin_main` launch (inside q2.sh) was killed by hand to switch the Elite default to the no-growth build; that is the `WinError 87` line in
  s4.txt. It was re-run in full as `fin_main` (s_main.txt). The 6-wave fight-mode sweep (`n6`) was stopped for CPU; E10's census already covers 6 waves (6.6-7 turns).

