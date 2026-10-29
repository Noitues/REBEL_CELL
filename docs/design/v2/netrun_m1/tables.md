## Task 1: GDD 2.10 table under E12 (adopted rule; jack out at HP < 9 after the layer-4 Rack and after layer 6; REST 9; planners cannot see unrevealed sectors)

| Tier (policy) | Router (mean; no / with Adjuster) | Elite | Final Rack | Band (Router) | Survival / clear, no jack out | Survival / clear, WITH jack out |
|---|---|---|---|---|---|---|
| Good (lookahead-2) | 8.5 % (7.2 / 11.2) | 11.1 % | 18.4 % | 4-10 % ok | 82.5 % / 82.5 % (CI 76.7-89) | 88.4 % / 74.8 % (CI 84.3-92.3 / 64.7-82.3) |
| Okay (greedy) | 9.7 % (7.9 / 13.2) | 16.4 % | 25.8 % | 8-15 % ok | 84.0 % / 84.0 % (CI 76-89) | 87.0 % / 80.4 % (CI 85.7-90.3 / 66.7-85.3) |
| Bad (novice) | 23.4 % (20.9 / 28.3) | 34.6 % | 52.0 % | 12-25 % ok | 9.8 % / 9.8 % (CI 7-12.7) | 33.1 % / 8.0 % (CI 29.7-39 / 4.7-10.3) |

Pool sizes (unique fight seeds): Good (lookahead-2): {'N': 70, 'N-': 80, 'E': 50, 'K': 50, 'R': 46}; Okay (greedy): {'N': 120, 'N-': 120, 'E': 120, 'K': 120, 'R': 120}; Bad (novice): {'N': 120, 'N-': 120, 'E': 120, 'K': 120, 'R': 120}

Standard error of the pool means (% of run HP 30): Good (lookahead-2): N 1.4, N- 0.8, E 2.1, R 3.0; Okay (greedy): N 1.2, N- 0.7, E 1.4, R 2.3; Bad (novice): N 1.4, N- 1.4, E 2.0, R 2.5

With jack out: leavers (share of runs) and what they would have done, deaths by node (counts of 1000 runs):

| policy | leave at layer-4 Rack | leave at layer 6 | leavers who would have cleared | deaths R/E/K/F (no jack) | deaths R/E/K/F (jack) | fights per run |
|---|---|---|---|---|---|---|
| Good (lookahead-2) | 3.4 % | 10.2 % | 57 % | 21/37/8/109 | 15/31/8/62 | 6.20 |
| Okay (greedy) | 3.7 % | 2.9 % | 55 % | 7/19/16/118 | 4/17/16/93 | 5.39 |
| Bad (novice) | 11.2 % | 13.9 % | 7 % | 231/282/133/256 | 192/259/133/85 | 4.42 |

Chance to die at the final Rack by HP on arrival (share of Rack pool fights with loss >= HP): Good (lookahead-2): 9 HP 22 %, 15 HP 13 %, 24 HP 2 %; Okay (greedy): 9 HP 36 %, 15 HP 22 %, 24 HP 3 %; Bad (novice): 9 HP 78 %, 15 HP 50 %, 24 HP 22 %

## Task 2: tier table under E12 (greedy, generated maps, REST 9, no jack out unless stated)

| Tier / build | greedy pips per normal fight (% of run HP 30) | Step vs previous tier | vs T1 | Elite pips | Final Rack pips | Survival (CI) | Survival with jack out / clear | pool n (N, N-, E, R) |
|---|---|---|---|---|---|---|---|---|
| T1 start | 2.89 (9.6 %) |  | x1.00 | 4.92 | 7.74 | 84.0 % (76-89) | 87.0 % / 80.4 % | 120, 120, 120, 120 |
| T2 start | 4.90 (16.3 %) | x1.70 | x1.70 | 5.37 | 8.29 | 74.2 % (68.7-80) | 79.8 % / 68.3 % | 81, 81, 51, 51 |
| T3 start | 8.29 (27.6 %) | x1.69 | x2.87 | 7.88 | 12.41 | 40.8 % (32.7-48.3) | 53.2 % / 36.7 % | 81, 81, 51, 51 |
| T4 start | 12.38 (41.3 %) | x1.49 | x4.28 | 11.51 | 16.73 | 15.2 % (10.7-18.3) | 25.5 % / 12.6 % | 81, 81, 51, 51 |
| T2 veteran (1 chip, 1 soak, HP 31) | 3.80 (12.7 %) |  | x1.31 | 3.65 | 5.31 | 81.2 % (77.3-87.7) | 87.4 % / 73.8 % | 81, 81, 51, 51 |
| T3 veteran (2 chips, 1 soak, HP 32) | 4.34 (14.5 %) |  | x1.50 | 4.82 | 6.80 | 77.9 % (74-81.7) | 83.6 % / 69.8 % | 81, 81, 51, 51 |
| T4 veteran (3 chips, 2 soaks, HP 33) | 4.66 (15.5 %) |  | x1.61 | 4.53 | 8.25 | 77.8 % (68.7-82) | 82.9 % / 71.0 % | 81, 81, 51, 51 |

Lookahead-2 normal fight at tier (Routers only; T1 = 2.55 pips, 8.5 %, n 70 / 80):

| Tier / build | pips per normal fight (% of run HP 30) | no Adjuster / with | x T1 | n (N-, N) |
|---|---|---|---|---|
| T2 start | 3.89 (13.0 %) | 3.42 / 4.83 | x1.53 | 12, 12 |
| T3 start | 6.00 (20.0 %) | 5.00 / 8.00 | x2.35 | 12, 12 |
| T4 start | 6.72 (22.4 %) | 4.92 / 10.33 | x2.64 | 12, 12 |
| T2 veteran | 2.89 (9.6 %) | 2.92 / 2.83 | x1.13 | 12, 12 |
| T3 veteran | 4.11 (13.7 %) | 3.33 / 5.67 | x1.61 | 12, 12 |
| T4 veteran | 2.53 (8.4 %) | 2.17 / 3.25 | x0.99 | 12, 12 |

## Task 3: campaign Heat budget (okay play; fixed slots = 24 or 8 netrun attempts; quota = attempts until 24 or 8 clears)


### fast 8-run, fixed slots

| Variant | Final Heat mean (p10-p90) | Peak (p10-p90) | Run first at 50: median (p10-p90; % of campaigns) | at 75 | at 100 | Raids queued | Deaths | Jack outs | Attempts |
|---|---|---|---|---|---|---|---|---|---|
| baseline (GDD 11.4) | 84.3 (68-100) | 84.3 (68-100) | 6 (5-7; 100 %) | 8 (6-8; 75 %) | 8 (8-8; 12 %) | 4.0 (cad 1.0 / major 2.9 / retal 0.2) | 1.1 | 0.7 | 8.0 |
| (a) only the final Rack adds Rack Heat | 71.3 (58-88) | 71.3 (58-88) | 7 (5-8; 97 %) | 8 (7-8; 32 %) | 8 (8-8; 1 %) | 3.4 (cad 1.0 / major 2.3 / retal 0.1) | 1.1 | 0.6 | 8.0 |
| (b) clean defense -5 instead of +5 | 63.7 (51-75) | 63.7 (51-75) | 7 (6-8; 96 %) | 8 (8-8; 15 %) | 8 (8-8; 0 %) | 3.1 (cad 1.0 / major 2.1 / retal 0.0) | 1.1 | 0.6 | 8.0 |
| (c) both | 52.1 (41-65) | 52.1 (41-65) | 8 (6-8; 68 %) | 8 (8-8; 1 %) | never | 2.9 (cad 1.2 / major 1.7 / retal 0.0) | 1.1 | 0.6 | 8.0 |
| ICE 5 baseline (gain +10 %, one -5 objective Site fewer) | 91.8 (78-100) | 91.8 (78-100) | 6 (5-7; 100 %) | 7 (6-8; 92 %) | 8 (7-8; 36 %) | 4.4 (cad 0.9 / major 3.3 / retal 0.3) | 1.1 | 0.7 | 8.0 |
| ICE 5 + (c) | 57.5 (45-71) | 57.6 (45-71) | 7 (6-8; 84 %) | 8 (8-8; 6 %) | never | 3.0 (cad 1.1 / major 1.9 / retal 0.0) | 1.1 | 0.6 | 8.0 |

### average 24-run, fixed slots

| Variant | Final Heat mean (p10-p90) | Peak (p10-p90) | Run first at 50: median (p10-p90; % of campaigns) | at 75 | at 100 | Raids queued | Deaths | Jack outs | Attempts |
|---|---|---|---|---|---|---|---|---|---|
| baseline (GDD 11.4) | 99.5 (99-100) | 100.0 (100-100) | 8 (6-10; 100 %) | 11 (10-12; 100 %) | 14 (11-21; 100 %) | 10.2 (cad 4.9 / major 3.9 / retal 1.4) | 3.2 | 2.0 | 24.0 |
| (a) only the final Rack adds Rack Heat | 99.4 (99-100) | 100.0 (100-100) | 10 (7-11; 100 %) | 12 (10-16; 100 %) | 17 (12-22; 98 %) | 10.0 (cad 5.1 / major 3.8 / retal 1.1) | 3.2 | 2.0 | 24.0 |
| (b) clean defense -5 instead of +5 | 97.9 (94-100) | 98.8 (98-100) | 11 (9-12; 100 %) | 16 (12-21; 100 %) | 22 (17-24; 63 %) | 9.3 (cad 5.0 / major 3.5 / retal 0.8) | 3.2 | 1.9 | 24.0 |
| (c) both | 88.3 (70-99) | 88.6 (70-100) | 12 (10-20; 100 %) | 21 (14-24; 86 %) | 23 (18-24; 21 %) | 8.9 (cad 5.5 / major 3.0 / retal 0.3) | 3.2 | 1.9 | 24.0 |
| ICE 5 baseline (gain +10 %, one -5 objective Site fewer) | 99.5 (99-100) | 100.0 (100-100) | 8 (6-10; 100 %) | 10 (9-12; 100 %) | 12 (11-15; 100 %) | 10.4 (cad 4.9 / major 3.9 / retal 1.6) | 3.2 | 2.0 | 24.0 |
| ICE 5 + (c) | 95.1 (85-100) | 95.9 (85-100) | 12 (10-16; 100 %) | 17 (12-23; 98 %) | 22 (17-24; 45 %) | 9.1 (cad 5.3 / major 3.4 / retal 0.5) | 3.2 | 1.9 | 24.0 |

### fast 8-run, quota

| Variant | Final Heat mean (p10-p90) | Peak (p10-p90) | Run first at 50: median (p10-p90; % of campaigns) | at 75 | at 100 | Raids queued | Deaths | Jack outs | Attempts |
|---|---|---|---|---|---|---|---|---|---|
| baseline (GDD 11.4) | 94.4 (81-100) | 94.4 (81-100) | 6 (5-7; 100 %) | 8 (7-9; 94 %) | 10 (9-11; 59 %) | 5.2 (cad 1.1 / major 3.5 / retal 0.6) | 1.4 | 0.8 | 10.2 |
| (a) only the final Rack adds Rack Heat | 85.6 (66-100) | 85.6 (66-100) | 7 (6-8; 100 %) | 9 (8-10; 70 %) | 10 (9-12; 30 %) | 4.6 (cad 1.1 / major 3.0 / retal 0.5) | 1.4 | 0.8 | 10.2 |
| (b) clean defense -5 instead of +5 | 77.9 (59-99) | 78.0 (59-99) | 7 (7-9; 100 %) | 10 (9-11; 59 %) | 12 (10-13; 16 %) | 4.2 (cad 1.1 / major 2.8 / retal 0.3) | 1.4 | 0.8 | 10.1 |
| (c) both | 65.1 (46-87) | 65.1 (46-87) | 8 (7-10; 88 %) | 11 (9-12; 28 %) | 13 (12-14; 4 %) | 3.8 (cad 1.4 / major 2.2 / retal 0.2) | 1.4 | 0.8 | 10.1 |
| ICE 5 baseline (gain +10 %, one -5 objective Site fewer) | 97.7 (90-100) | 97.7 (90-100) | 6 (5-7; 100 %) | 7 (6-9; 99 %) | 9 (8-10; 77 %) | 5.5 (cad 1.0 / major 3.8 / retal 0.7) | 1.4 | 0.8 | 10.2 |
| ICE 5 + (c) | 71.1 (52-95) | 71.1 (52-95) | 8 (7-9; 97 %) | 10 (9-12; 42 %) | 12 (11-14; 8 %) | 4.0 (cad 1.2 / major 2.5 / retal 0.3) | 1.4 | 0.8 | 10.1 |

### average 24-run, quota

| Variant | Final Heat mean (p10-p90) | Peak (p10-p90) | Run first at 50: median (p10-p90; % of campaigns) | at 75 | at 100 | Raids queued | Deaths | Jack outs | Attempts |
|---|---|---|---|---|---|---|---|---|---|
| baseline (GDD 11.4) | 99.3 (99-100) | 100.0 (100-100) | 8 (6-11; 100 %) | 12 (10-13; 100 %) | 14 (13-18; 100 %) | 13.0 (cad 6.7 / major 4.0 / retal 2.4) | 4.1 | 2.6 | 30.7 |
| (a) only the final Rack adds Rack Heat | 99.3 (99-100) | 100.0 (100-100) | 10 (7-12; 100 %) | 13 (11-15; 100 %) | 16 (14-23; 100 %) | 12.8 (cad 6.9 / major 3.9 / retal 2.0) | 4.1 | 2.6 | 30.7 |
| (b) clean defense -5 instead of +5 | 98.3 (96-99) | 99.7 (99-100) | 12 (9-13; 100 %) | 16 (13-21; 100 %) | 23 (17-27; 84 %) | 12.1 (cad 6.7 / major 3.8 / retal 1.6) | 4.1 | 2.5 | 30.6 |
| (c) both | 95.0 (85-99) | 95.9 (85-100) | 13 (11-18; 100 %) | 20 (15-27; 96 %) | 26 (20-30; 51 %) | 11.6 (cad 7.1 / major 3.4 / retal 1.0) | 4.1 | 2.5 | 30.6 |
| ICE 5 baseline (gain +10 %, one -5 objective Site fewer) | 99.3 (99-100) | 100.0 (100-100) | 8 (6-10; 100 %) | 11 (9-13; 100 %) | 13 (12-15; 100 %) | 13.1 (cad 6.6 / major 4.0 / retal 2.5) | 4.2 | 2.6 | 30.8 |
| ICE 5 + (c) | 97.7 (94-99) | 98.9 (99-100) | 13 (10-16; 100 %) | 18 (14-24; 100 %) | 24 (19-29; 70 %) | 11.7 (cad 6.9 / major 3.6 / retal 1.2) | 4.0 | 2.5 | 30.5 |

### Heat by run, fast 8-run (fixed slots; mean (p10-p90), after the netrun and its raid)

| run | baseline (GDD 11.4) | (a) only the final Rack adds Rack Heat | (b) clean defense -5 instead of +5 | (c) both |
|---|---|---|---|---|
| 1 | 5 (3-12) | 4 (2-11) | 5 (3-12) | 4 (2-11) |
| 2 | 11 (6-18) | 9 (5-16) | 11 (6-18) | 9 (5-16) |
| 3 | 20 (13-28) | 17 (10-25) | 14 (7-23) | 11 (4-20) |
| 4 | 34 (22-44) | 28 (19-40) | 24 (16-33) | 20 (13-28) |
| 5 | 46 (36-59) | 40 (30-51) | 33 (24-43) | 28 (21-38) |
| 6 | 60 (45-74) | 51 (39-65) | 43 (34-53) | 37 (27-47) |
| 7 | 70 (57-88) | 60 (45-73) | 52 (41-63) | 44 (33-55) |
| 8 | 84 (68-100) | 71 (58-88) | 64 (51-75) | 52 (41-65) |

### Heat by run, average 24-run (fixed slots; mean (p10-p90), after the netrun and its raid)

| run | baseline (GDD 11.4) | (a) only the final Rack adds Rack Heat | (b) clean defense -5 instead of +5 | (c) both |
|---|---|---|---|---|
| 1 | 5 (3-12) | 4 (2-11) | 5 (3-12) | 4 (2-11) |
| 2 | 11 (6-18) | 9 (5-16) | 11 (6-18) | 9 (5-16) |
| 3 | 20 (13-28) | 17 (10-25) | 14 (7-23) | 11 (4-20) |
| 4 | 27 (17-38) | 22 (13-35) | 19 (11-28) | 15 (7-24) |
| 5 | 33 (20-45) | 27 (16-40) | 23 (14-33) | 19 (10-29) |
| 6 | 39 (28-53) | 33 (22-45) | 26 (16-39) | 21 (10-33) |
| 7 | 45 (33-60) | 38 (25-53) | 30 (19-43) | 24 (13-37) |
| 8 | 52 (37-66) | 44 (30-59) | 34 (22-47) | 27 (15-41) |
| 9 | 58 (42-73) | 48 (34-64) | 38 (24-52) | 30 (16-45) |
| 10 | 71 (55-87) | 60 (44-77) | 46 (33-60) | 37 (22-52) |
| 11 | 83 (67-100) | 72 (56-91) | 55 (42-69) | 45 (29-59) |
| 12 | 93 (79-100) | 83 (66-100) | 63 (49-78) | 52 (38-67) |
| 13 | 91 (81-100) | 83 (66-96) | 65 (50-81) | 52 (36-70) |
| 14 | 92 (82-100) | 84 (66-96) | 66 (50-83) | 52 (34-71) |
| 15 | 97 (90-100) | 90 (73-100) | 70 (53-89) | 56 (38-74) |
| 16 | 98 (96-100) | 93 (81-100) | 75 (58-94) | 60 (41-79) |
| 17 | 99 (99-100) | 95 (85-100) | 80 (63-99) | 64 (45-85) |
| 18 | 94 (91-100) | 92 (84-100) | 79 (61-93) | 62 (42-85) |
| 19 | 93 (89-100) | 91 (85-100) | 79 (62-92) | 62 (40-84) |
| 20 | 98 (96-100) | 96 (91-100) | 86 (69-99) | 67 (45-90) |
| 21 | 100 (99-100) | 98 (96-100) | 90 (74-99) | 72 (49-95) |
| 22 | 99 (99-100) | 99 (99-100) | 94 (82-100) | 77 (55-99) |
| 23 | 99 (99-100) | 99 (99-100) | 97 (92-100) | 83 (62-99) |
| 24 | 100 (99-100) | 99 (99-100) | 98 (94-100) | 88 (70-99) |
