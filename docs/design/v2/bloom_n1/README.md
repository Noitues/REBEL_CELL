# Bloom retune (bloom_n1)

Model: `bloom_n1.py` (extends the critic's `bloom2.py`; same event rules as `bloom_rules.gd`: entry gap += 1000 - entry pace, fight end gap -= turn pace x turns, CAUGHT at gap <= 0, DOSEs = ceil((1 - min gap)/1000), no 5000 clamp). Paths: 4000 random 7-layer paths (shipped map shape: REST in L4 or L5 taken 70 %, optional L4 Rack 35 %, elites L3-6 25 %, final Rack L7; normal fight 4/5/6 turns mean 4.8, Elite mean 5, Rack mean 6), plus the critic-style typical path (4 normal fights, REST, normal, Rack). Cells are MEAN DOSEs over paths (P of zero DOSEs), `typ` = typical path. `final.py` regenerates `tables.md`; `search.py`/`search2.py` are the parameter searches. Option (b) uses a random 32-Site graph (avg degree about 3.4) with the INFECTED Sites grown as a connected cluster; this adjacency model is an assumption.

## Proposal (option a, merged paces)

Rules change (bloom_rules.gd / solace_tide_rules.gd):
1. One entry cost, flat: every node entry advances the front by `bloom_pace_entry_milli` (no per-tier node pace). Fight end advances by `bloom_pace_turn_milli` x turns. Both still scaled by the Heat band, Virus (x75 %), Intel (turn x50 %). Tier difficulty comes from the start gap alone.
2. INFECTED: start gap offset = min(INFECTED, 2) x `bloom_infected_offset_milli`, a fixed number (not entry pace, not Heat scaled). Replaces `SolaceTideRules.bloom_start_gap` (`solace_tide_infected_front_step_pct` becomes unused; the 25 % Core HP rule is untouched).

Config values:
| key | now | proposed |
|---|---|---|
| bloom_start_gap_milli_by_tier | 4000/3500/3000/2500 | 5000/4750/4500/3750 |
| bloom_pace_node_milli_by_tier (T1-T4) | 500/600/650/700 | replaced by bloom_pace_entry_milli = 400 |
| bloom_hq_pace_node_milli | 700 | use bloom_pace_entry_milli (HQ ladder NOT modeled, see calls) |
| bloom_pace_turn_milli | 100 | 210 |
| bloom_pace_heat_pct_by_band | 100/110/125/140/160 | 100/105/110/120/130 |
| bloom_infected_offset_milli (new) | step = entry pace x Heat | 200 per card |
| bloom_infected_cap (new) | none | 2 cards |
| dose push 1000, price 15, max gap 5000, close 2000, catch 1000, cross 500, Virus 75, Intel 50 | | unchanged |

Start gap 5000 equals `bloom_max_gap_milli`, so a DOSE at T1 start cannot overshoot anything. Net per layer at COOL with 4.8-turn fights: 1000 - 400 - 1008 = about -410 per fight node.

Results vs targets (mean DOSEs, random paths; inf 0 / 2 / 4):
- T1 COOL 0/0/0 and the front closes 50 % of the start gap on average (42 % on the typical path; current: -8 %, inert). T1 HUNTED 0.22 / 0.44 / 0.44.
- T2 FLAGGED 0.04 / 0.14 / 0.14 (target 0-1): met.
- T3 HUNTED 0.44 / 0.84 / 0.84 (target at most 1 with 0-2 INFECTED): met. Current 1.27 / 3.17 / 5.04.
- T4 HUNTED 1.08 / 1.59 / 1.59 (target about 1-2): met. Current 2.27 / 4.26 / 6.26.
- PURGE stays punishing: T3 1.3-1.8, T4 2.1-2.5.

## Option a vs b
Measured both on the same base numbers. (b) (offset 400 per INFECTED Site adjacent to the run Site, cap 2): with 2 INFECTED only 16 % of runs have an adjacent one, with 4 only 25 %; mean T3 HUNTED goes 0.44 / 0.50 / 0.55, so INFECTED barely moves the Bloom (a lottery by Site, not a state). (a) is chosen: previewable (the number is the same at every Site), moves T3 HUNTED by 0.4 DOSE at 2 cards, and cannot cliff. (b) stays viable if the designer wants the Bloom to read the map; it needs a clustering rule and gives no signal about the city state at the HQ.

### CURRENT (shipped numbers, offset = INFECTED x entry pace x Heat, uncapped)

mean DOSEs needed (P(none needed)) over random 7-layer paths; `typ` = the critic-style typical path

| Tier | Heat band | INFECTED 0 | INFECTED 2 | INFECTED 4 | closed % at 0 inf |
|---|---|---|---|---|---|
| T1 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | -8 |
| T1 | NOTICED | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 9 |
| T1 | FLAGGED | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.36 (64%) typ 0 | 34 |
| T1 | HUNTED | 0.00 (100%) typ 0 | 0.27 (73%) typ 0 | 1.66 (0%) typ 1 | 59 |
| T1 | PURGE | 0.27 (73%) typ 0 | 1.85 (0%) typ 2 | 3.37 (0%) typ 3 | 92 |
| T2 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.01 (98%) typ 0 | 11 |
| T2 | NOTICED | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.79 (23%) typ 1 | 32 |
| T2 | FLAGGED | 0.00 (100%) typ 0 | 0.81 (23%) typ 1 | 2.27 (0%) typ 2 | 64 |
| T2 | HUNTED | 0.36 (64%) typ 0 | 2.04 (0%) typ 2 | 3.66 (0%) typ 3 | 95 |
| T2 | PURGE | 1.85 (0%) typ 2 | 3.70 (0%) typ 3 | 5.66 (0%) typ 5 | 138 |
| T3 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.94 (7%) typ 1 | 24 |
| T3 | NOTICED | 0.00 (100%) typ 0 | 0.36 (64%) typ 0 | 1.94 (0%) typ 2 | 50 |
| T3 | FLAGGED | 0.20 (80%) typ 0 | 1.81 (0%) typ 2 | 3.36 (0%) typ 3 | 89 |
| T3 | HUNTED | 1.27 (0%) typ 1 | 3.17 (0%) typ 3 | 5.04 (0%) typ 5 | 128 |
| T3 | PURGE | 2.91 (0%) typ 3 | 5.04 (0%) typ 5 | 7.10 (0%) typ 7 | 179 |
| T4 | COOL | 0.00 (100%) typ 0 | 0.48 (52%) typ 0 | 2.01 (0%) typ 2 | 43 |
| T4 | NOTICED | 0.04 (96%) typ 0 | 1.36 (0%) typ 1 | 3.05 (0%) typ 3 | 76 |
| T4 | FLAGGED | 1.19 (1%) typ 1 | 2.98 (0%) typ 3 | 4.64 (0%) typ 4 | 124 |
| T4 | HUNTED | 2.27 (0%) typ 2 | 4.26 (0%) typ 4 | 6.26 (0%) typ 6 | 173 |
| T4 | PURGE | 3.91 (0%) typ 4 | 6.24 (0%) typ 6 | 8.37 (0%) typ 8 | 237 |

### PROPOSED (a): flat entry 400 + 210/turn, Heat 100/105/110/120/130, start 5000/4750/4500/3750, offset 200 per INFECTED capped at 2 cards

mean DOSEs needed (P(none needed)) over random 7-layer paths; `typ` = the critic-style typical path

| Tier | Heat band | INFECTED 0 | INFECTED 2 | INFECTED 4 | closed % at 0 inf |
|---|---|---|---|---|---|
| T1 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 50 |
| T1 | NOTICED | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 59 |
| T1 | FLAGGED | 0.02 (98%) typ 0 | 0.08 (92%) typ 0 | 0.08 (92%) typ 0 | 69 |
| T1 | HUNTED | 0.22 (80%) typ 0 | 0.44 (64%) typ 0 | 0.44 (64%) typ 0 | 88 |
| T1 | PURGE | 0.86 (38%) typ 0 | 1.21 (23%) typ 1 | 1.21 (23%) typ 1 | 107 |
| T2 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 52 |
| T2 | NOTICED | 0.00 (100%) typ 0 | 0.02 (98%) typ 0 | 0.02 (98%) typ 0 | 62 |
| T2 | FLAGGED | 0.04 (96%) typ 0 | 0.14 (86%) typ 0 | 0.14 (86%) typ 0 | 72 |
| T2 | HUNTED | 0.31 (73%) typ 0 | 0.62 (52%) typ 0 | 0.62 (52%) typ 0 | 92 |
| T2 | PURGE | 1.08 (23%) typ 1 | 1.52 (10%) typ 1 | 1.52 (10%) typ 1 | 112 |
| T3 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 55 |
| T3 | NOTICED | 0.01 (98%) typ 0 | 0.04 (96%) typ 0 | 0.04 (96%) typ 0 | 66 |
| T3 | FLAGGED | 0.08 (92%) typ 0 | 0.20 (80%) typ 0 | 0.20 (80%) typ 0 | 76 |
| T3 | HUNTED | 0.44 (64%) typ 0 | 0.84 (38%) typ 0 | 0.84 (38%) typ 0 | 97 |
| T3 | PURGE | 1.34 (10%) typ 1 | 1.81 (3%) typ 1 | 1.81 (3%) typ 1 | 119 |
| T4 | COOL | 0.04 (96%) typ 0 | 0.14 (86%) typ 0 | 0.14 (86%) typ 0 | 66 |
| T4 | NOTICED | 0.14 (86%) typ 0 | 0.29 (73%) typ 0 | 0.29 (73%) typ 0 | 79 |
| T4 | FLAGGED | 0.31 (73%) typ 0 | 0.62 (52%) typ 0 | 0.62 (52%) typ 0 | 92 |
| T4 | HUNTED | 1.08 (23%) typ 1 | 1.59 (3%) typ 1 | 1.59 (3%) typ 1 | 117 |
| T4 | PURGE | 2.08 (1%) typ 2 | 2.52 (0%) typ 2 | 2.52 (0%) typ 2 | 142 |

### OPTION (b) on the same base: offset 400 per INFECTED Site adjacent to the run Site (cap 2); INFECTED clustered, random run Site

mean DOSEs needed (P(none needed)) over random 7-layer paths; `typ` = the critic-style typical path

| Tier | Heat band | INFECTED 0 | INFECTED 2 | INFECTED 4 | closed % at 0 inf |
|---|---|---|---|---|---|
| T1 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 50 |
| T1 | NOTICED | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 59 |
| T1 | FLAGGED | 0.02 (98%) typ 0 | 0.03 (97%) typ 0 | 0.03 (97%) typ 0 | 69 |
| T1 | HUNTED | 0.22 (80%) typ 0 | 0.26 (77%) typ 0 | 0.27 (76%) typ 0 | 88 |
| T1 | PURGE | 0.86 (38%) typ 0 | 0.93 (35%) typ 1 | 0.95 (34%) typ 1 | 107 |
| T2 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 52 |
| T2 | NOTICED | 0.00 (100%) typ 0 | 0.01 (99%) typ 0 | 0.01 (99%) typ 0 | 62 |
| T2 | FLAGGED | 0.04 (96%) typ 0 | 0.05 (95%) typ 0 | 0.06 (94%) typ 0 | 72 |
| T2 | HUNTED | 0.31 (73%) typ 0 | 0.36 (69%) typ 0 | 0.39 (67%) typ 0 | 92 |
| T2 | PURGE | 1.08 (23%) typ 1 | 1.15 (21%) typ 1 | 1.20 (19%) typ 1 | 112 |
| T3 | COOL | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 0.00 (100%) typ 0 | 55 |
| T3 | NOTICED | 0.01 (98%) typ 0 | 0.02 (98%) typ 0 | 0.02 (98%) typ 0 | 66 |
| T3 | FLAGGED | 0.08 (92%) typ 0 | 0.10 (90%) typ 0 | 0.11 (89%) typ 0 | 76 |
| T3 | HUNTED | 0.44 (64%) typ 0 | 0.50 (60%) typ 0 | 0.55 (56%) typ 0 | 97 |
| T3 | PURGE | 1.34 (10%) typ 1 | 1.42 (9%) typ 1 | 1.47 (8%) typ 1 | 119 |
| T4 | COOL | 0.04 (96%) typ 0 | 0.05 (95%) typ 0 | 0.06 (94%) typ 0 | 66 |
| T4 | NOTICED | 0.14 (86%) typ 0 | 0.17 (84%) typ 0 | 0.18 (83%) typ 0 | 79 |
| T4 | FLAGGED | 0.31 (73%) typ 0 | 0.36 (69%) typ 0 | 0.40 (67%) typ 0 | 92 |
| T4 | HUNTED | 1.08 (23%) typ 1 | 1.16 (20%) typ 1 | 1.22 (18%) typ 1 | 117 |
| T4 | PURGE | 2.08 (1%) typ 2 | 2.15 (1%) typ 2 | 2.20 (0%) typ 2 | 142 |

INFECTED 2: adjacent count 0/1/2/3 = 84%/16%/1%/0%
INFECTED 4: adjacent count 0/1/2/3 = 75%/22%/2%/0%

| Tier | band | closed % of start gap, typical path (0 inf) | min gap on typical path |
|---|---|---|---|
| T1 | COOL current | -12 | 4000 |
| T1 | COOL proposed | 42 | 2900 |
| T2 | FLAGGED current | 57 | 1500 |
| T2 | FLAGGED proposed | 63 | 1740 |
| T3 | HUNTED current | 119 | -570 |
| T3 | HUNTED proposed | 87 | 580 |
| T4 | HUNTED current | 162 | -1560 |
| T4 | HUNTED proposed | 105 | -170 |