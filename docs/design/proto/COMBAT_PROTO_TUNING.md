# Combat prototype P1: solver tuning log (PROTO1, 2026-11-03)

Rules: `docs/design/proto/COMBAT_PROTO.md`. Numbers: `tools/proto_combat/proto_config.tres`. Solver:
`godot --headless --path . -s res://tools/proto_combat/proto_solver.gd -- --seeds=200 --beam=6 --out=<file.json> [--set=key=value ...]`
(`--set` overrides a copy of the config: plain keys, `deck.<kind>=n`, `card_costs.<kind>=n`, `tower_layout=GUN,...`,
`drone_steps=-1,0,1`; `--trace=<seed>` prints the best fight of one seed). Only NUMBERS were changed; no rule.

## What the columns mean
- **Lines:** per turn the solver enumerates every card order and target and dedupes by end state (rotation, drones,
  braces). A line's score is the HP the END TURN costs plus the threat left (0.5 x hit per drone HP still alive).
- **2+ near-distinct:** share of turns (on BEST's own fights) with two or more lines within 1 HP of the best line that
  end clearly differently (another rotation, or another set of drones alive after END TURN). **Forced:** only one.
- **best > base by 2:** share of fights where BEST lost at least 2 HP less than BASELINE.
- **Play rate:** cards played / cards drawn, in BEST's lines (flag at > 0.90 or < 0.05).
- **BEST:** beam search over whole turns with the draws known (a ceiling). **GREEDY:** this turn's best line only, no
  knowledge of later draws (a careful human). **BASELINE:** the brief's "turn so the most GUNs face enemies, then Zap
  the nearest". **RANDOM:** random legal cards until none is left. Each fight: 4 waves, start HP 20.

## Tries (in order)

| try | overrides | seeds/beam | 2+ near-distinct | forced | best>base by 2 | play rate turn/zap/shove/brace | best win / HP lost | greedy win / HP lost | baseline win / HP lost | random win / HP lost |
|---|---|---|---|---|---|---|---|---|---|---|
| F0 (iteration 0) | sheet | 200/6 | 0.99 | 0.01 | 1.00 | 0.44 / 0.87 / 0.76 / 0.55 | 1.00 / 0.00 | 1.00 / 0.00 | 1.00 / 6.29 | 1.00 / 6.25 |
| t1 | wave_size=3 | 40/4 | 0.99 | 0.01 | 1.00 | 0.42 / **0.92** / 0.86 / 0.57 | 1.00 / 0.00 | - | 1.00 / 11.85 | 1.00 / 9.60 |
| t2 | drone_hit=3 | 40/4 | 0.99 | 0.01 | 1.00 | 0.44 / **0.91** / 0.78 / 0.51 | 1.00 / 0.00 | - | 1.00 / 9.45 | 1.00 / 9.68 |
| t3 | wave_size=3, drone_hit=3 | 40/4 | 0.98 | 0.01 | 1.00 | 0.41 / 0.89 / 0.87 / 0.57 | 1.00 / 0.00 | - | 0.72 / 17.05 | 0.90 / 14.00 |
| t4 | energy_per_turn=2 | 40/4 | 0.99 | 0.01 | 1.00 | 0.19 / 0.81 / 0.62 / 0.31 | 1.00 / 0.00 | - | 1.00 / 7.60 | 1.00 / 6.80 |
| t5 | drone_hp=4 | 40/4 | 0.95 | 0.05 | 1.00 | 0.42 / 0.89 / 0.87 / 0.51 | 1.00 / 0.00 | - | 1.00 / 10.15 | 1.00 / 7.95 |
| t6 | wave_size=3, drone_hp=4 | 40/4 | 0.91 | 0.10 | 1.00 | 0.39 / **0.93** / 0.90 / 0.67 | 1.00 / 0.00 | - | 0.97 / 14.60 | 0.95 / 12.30 |
| t7 | wave_size=3, energy_per_turn=2 | 40/4 | 0.85 | 0.15 | 1.00 | 0.16 / 0.79 / 0.64 / 0.46 | 1.00 / 0.05 | - | 1.00 / 12.45 | 1.00 / 11.05 |
| t8 | wave_size=3, deck.zap=1, deck.turn=4 | 40/4 | 0.96 | 0.04 | 1.00 | 0.38 / **0.92** / 0.89 / 0.69 | 1.00 / 0.00 | - | 0.90 / 15.30 | 1.00 / 11.40 |
| u1 | wave_size=3, energy_per_turn=2, drone_hit=3 | 40/4 | 0.85 | 0.15 | 1.00 | 0.16 / 0.78 / 0.67 / 0.47 | 1.00 / 0.15 | - | 0.62 / 17.48 | 0.72 / 15.85 |
| u2 | wave_size=3, tower_layout=GUN,GUN,SHIELD,GUN,GUN,(blank) | 40/4 | 0.97 | 0.03 | 1.00 | 0.32 / **0.91** / **0.93** / 0.68 | 1.00 / 0.10 | - | 1.00 / 13.50 | 1.00 / 10.85 |
| u3 | wave_size=3, deck.shove=1, deck.turn=4 | 40/4 | 0.97 | 0.03 | 1.00 | 0.38 / **0.95** / **0.95** / 0.70 | 1.00 / 0.00 | - | 1.00 / 12.60 | 1.00 / 10.50 |
| u4 | wave_size=4 | 40/4 | 0.94 | 0.07 | 1.00 | 0.33 / **0.92** / **0.92** / 0.79 | 1.00 / 0.15 | - | 0.82 / 16.30 | 0.85 / 14.70 |
| u5 | wave_size=3, energy_per_turn=2, wave_count=5 | 40/4 | 0.78 | 0.22 | 1.00 | 0.16 / 0.80 / 0.69 / 0.48 | 1.00 / 0.15 | 1.00 / 0.35 | 0.88 / 15.55 | 0.95 / 14.05 |
| u6 | wave_size=3, energy_per_turn=2, deck.shove=1, deck.turn=4 | 40/4 | 0.82 | 0.17 | 1.00 | 0.17 / 0.85 / 0.73 / 0.57 | 1.00 / 0.05 | 1.00 / 0.50 | 0.95 / 13.30 | 1.00 / 10.70 |
| u7 | tower_layout=GUN,GUN,SHIELD,GUN,GUN,(blank) | 40/4 | 0.99 | 0.01 | 1.00 | 0.46 / **0.91** / 0.76 / 0.61 | 1.00 / 0.00 | 1.00 / 0.05 | 1.00 / 6.05 | 1.00 / 7.25 |
| u8 | wave_size=3, energy_per_turn=2, one-shield layout | 40/4 | 0.74 | 0.26 | 1.00 | 0.14 / 0.81 / 0.66 / 0.49 | 1.00 / 0.90 | 1.00 / 2.20 | 1.00 / 13.80 | 0.93 / 13.70 |
| v1 | wave_size=3, energy_per_turn=2, drone_hit=3 | 60/4 | 0.85 | 0.15 | 1.00 | 0.17 / 0.78 / 0.66 / 0.47 | 1.00 / 0.10 | 1.00 / 0.35 | 0.55 / 17.75 | 0.75 / 15.65 |
| v2 | wave_size=3, energy_per_turn=2 | 60/4 | 0.85 | 0.15 | 1.00 | 0.18 / 0.78 / 0.64 / 0.46 | 1.00 / 0.03 | 1.00 / 0.23 | 1.00 / 12.73 | 0.98 / 10.93 |
| v3 | v1 + card_costs.turn=0 | 60/4 | 0.97 | 0.03 | 1.00 | 0.60 / 0.78 / 0.83 / 0.49 | 1.00 / 0.00 | 1.00 / 0.05 | 0.65 / 17.40 | 0.82 / 14.47 |
| v4 | v1 + wave_count=5 | 60/4 | 0.84 | 0.16 | 1.00 | 0.16 / 0.82 / 0.66 / 0.44 | 1.00 / 0.05 | 1.00 / 0.45 | 0.18 / 19.43 | 0.35 / 18.65 |
| v5 | energy_per_turn=2, drone_hit=3 | 60/4 | 0.99 | 0.01 | 1.00 | 0.20 / 0.79 / 0.63 / 0.33 | 1.00 / 0.00 | 1.00 / 0.00 | 1.00 / 11.65 | 1.00 / 10.40 |
| w1 | wave_size=4, energy_per_turn=2 | 40/4 | 0.59 | 0.41 | 1.00 | 0.14 / 0.73 / 0.71 / 0.58 | 1.00 / 2.35 | 1.00 / 3.45 | 0.75 / 16.55 | 0.85 / 15.55 |
| w2 | wave_size=4, energy_per_turn=2, drone_hit=3 | 40/4 | 0.57 | 0.43 | 1.00 | 0.14 / 0.68 / 0.74 / 0.63 | 1.00 / 3.23 | 1.00 / 5.18 | 0.15 / 19.63 | 0.20 / 19.30 |
| w3 | wave_size=3, energy_per_turn=2, drone_hp=4 | 40/4 | 0.53 | 0.47 | 1.00 | 0.18 / 0.76 / 0.57 / 0.65 | 1.00 / 0.70 | 1.00 / 1.55 | 0.88 / 15.10 | 0.97 / 13.35 |
| w4 | wave_size=3, energy_per_turn=2, hand_size=3 | 40/4 | 0.74 | 0.26 | 1.00 | 0.32 / 0.88 / 0.83 / 0.61 | 1.00 / 0.30 | 1.00 / 1.10 | 1.00 / 12.90 | 0.97 / 12.75 |
| w5 | wave_size=3, energy_per_turn=2, deck.brace=0, deck.zap=3 | 40/4 | 0.89 | 0.12 | 1.00 | 0.18 / 0.71 / 0.61 / - | 1.00 / 0.00 | 1.00 / 0.40 | 1.00 / 11.90 | 1.00 / 10.35 |
| w6 | wave_size=3, energy_per_turn=2, drone_steps=0 | 40/4 | 0.86 | 0.14 | 1.00 | 0.16 / 0.75 / 0.69 / 0.47 | 1.00 / 0.00 | 1.00 / 0.40 | 1.00 / 12.10 | 1.00 / 11.90 |
| x1 | wave_size=4, energy_per_turn=2, card_costs.turn=0 | 60/4 | 0.86 | 0.14 | 1.00 | 0.56 / 0.82 / 0.76 / 0.69 | 1.00 / 0.17 | 1.00 / 1.03 | 0.80 / 16.60 | 0.82 / 15.13 |
| x2 | x1 + drone_hit=3 | 60/4 | 0.87 | 0.13 | 1.00 | 0.56 / 0.85 / 0.75 / 0.64 | 1.00 / 0.15 | 1.00 / 1.55 | 0.10 / 19.75 | 0.30 / 18.90 |
| x3 | wave_size=3, energy_per_turn=2, drone_hp=4, card_costs.turn=0 | 60/4 | 0.90 | 0.10 | 1.00 | 0.59 / 0.86 / 0.69 / 0.67 | 1.00 / 0.00 | 1.00 / 0.47 | 0.97 / 14.67 | 0.98 / 12.43 |
| x4 | wave_size=3, energy_per_turn=1, card_costs.turn=0 | 60/4 | 0.62 | 0.38 | 1.00 | 0.62 / 0.56 / 0.28 / 0.32 | 1.00 / 0.77 | 1.00 / 2.00 | 1.00 / 12.37 | 0.97 / 13.20 |
| x5 | x1 + drone_hp=4 | 60/4 | 0.69 | 0.31 | 1.00 | 0.59 / 0.84 / 0.68 / 0.77 | 1.00 / 3.37 | 1.00 / 4.47 | 0.45 / 18.73 | 0.58 / 17.77 |
| x6 | wave_size=3, energy_per_turn=1, drone_hp=4, card_costs.turn=0 | 60/4 | 0.53 | 0.47 | 1.00 | 0.62 / 0.46 / 0.24 / 0.55 | 1.00 / 2.47 | 1.00 / 3.93 | 0.90 / 15.40 | 0.92 / 15.13 |
| F1 | x1 at full size | 200/6 | 0.89 | 0.11 | 1.00 | 0.58 / 0.85 / 0.75 / 0.62 | 1.00 / 0.14 | 1.00 / 1.23 | 0.71 / 16.84 | 0.86 / 14.74 |
| F2 | x2 at full size | 200/6 | 0.88 | 0.12 | 1.00 | 0.59 / 0.84 / 0.76 / 0.64 | 1.00 / 0.20 | 1.00 / 1.82 | 0.10 / 19.75 | 0.30 / 18.84 |

| **FINAL** | shipped proto_config.tres | 200/6 | 0.89 | 0.11 | 1.00 | 0.58 / 0.85 / 0.75 / 0.62 | 1.00 / 0.14 | 1.00 / 1.23 | 0.71 / 16.87 | 0.86 / 14.74 |
| FINAL hard | shipped + drone_hit=3 | 200/6 | 0.88 | 0.12 | 1.00 | 0.59 / 0.84 / 0.76 / 0.64 | 1.00 / 0.20 | 1.00 / 1.82 | 0.10 / 19.75 | 0.30 / 18.84 |

(t1 to u4 ran before GREEDY existed. F1 and F2 ran with a baseline that could turn at most "energy" times while Turn cost
0; FINAL lifts that cap, which moved baseline by 0.03 HP.)

## Reading
1. **The sheet's numbers are not a puzzle for a careful player:** at F0, BEST and GREEDY lose 0 HP in all 200 fights and
   RANDOM wins all 200 too. HP pressure is the missing piece, not choice: 0.99 of turns already have 2+ distinct
   near-best lines. The usual zero-loss answer is Shove: an OUTER drone shoved one sector so its printed step lands
   it on a SHIELD (its ghost shows where), plus Brace and Zap for the rest (`--trace=1003` shows a full fight).
2. **More drones alone pushes Zap and Shove over 0.90** (t1, t2, t6, t8, u2 to u4): they become "always play".
3. **Energy 2 fixes the flags but starves Turn** (t4, t7, u1 and on: Turn played 0.14 to 0.20 of the times it is
   held). Turning, the sheet's one idea, loses to Zap / Shove / Brace for the same energy.
4. **Turn at cost 0** (a number: `card_costs.turn`) brings Turn to 0.56 to 0.62 and keeps near-ties high (v3, x1 to
   x3); it needs more drones to keep the pressure (x1, x2).
5. **Pressure without free Turn** (w1, w2, w3, x5, x6) makes turns forced (0.31 to 0.47 one line) before skilled play
   loses real HP.

## Chosen (shipped in proto_config.tres): F1
`wave_size 4, energy_per_turn 2, card_costs.turn 0` (everything else as the sheet). Puzzle: 0.89 of turns have 2+
distinct near-best lines, 0.11 forced, no card flagged, Turn played 0.58 of the times it is held (0.14 at energy 2
with cost 1). Skilled play
loses about 1 HP a fight, a novice still usually wins (random 0.86). The harder setting is one number:
`drone_hit = 3` (F2: random wins 0.30, baseline 0.10, skilled still loses under 2 HP).


# Iteration 2 (coordinator rulings R1-R5, 2026-11-03)

Rules now: free tower turning (no Turn cards; deck Zap / Shove / Brace), Shove on INNER drones only, the next wave marked
one turn ahead, END TURN playback. Solver changes: a line is its cards then one of the 6 free rotations (cards never
read the rotation); "clearly different" now means another set of drones alive or another set of landings blocked (a
rotation alone is not a different line); the baseline turns freely to the most GUNs on enemies; RANDOM picks a random
rotation, then random cards. `--beam=0` rows are a fast screen (GREEDY / BASELINE / RANDOM only: the near-tie, forced,
play-rate and BEST columns read 0 there). Overrides are on top of the iteration-2 start: wave_size 3, energy 2, deck
Zap 3 / Shove 2 / Brace 2, drone 3 HP / hit 2, 4 waves, sheet layout. "1sh" = `GUN,GUN,SHIELD,GUN,(blank),(blank)`;
"2gun" = `GUN,(blank),SHIELD,GUN,SHIELD,(blank)`.

Targets (200 seeds): GREEDY loses 3-8 and wins >= 0.9; RANDOM wins 0.3-0.7; BEST loses <= 2; 2+ near-distinct >= 0.7;
no card > 0.90 or < 0.05.

Start (20 seeds, beam 4): GREEDY and BEST lose 0.00, RANDOM wins 1.00: free turning makes every landing blockable.

| try | overrides | seeds/beam | 2+ near-distinct | forced | best>base by 2 | play rate turn/zap/shove/brace | best win / HP lost | greedy win / HP lost | baseline win / HP lost | random win / HP lost |
|---|---|---|---|---|---|---|---|---|---|---|
| a1_w3_hit4_hp4 | drone_hit=4, drone_hp=4 | 40/4 | 0.88 | 0.12 | 1.00 | nan / 0.75 / 0.26 / 0.35 | 1.00 / 0.00 | 1.00 / 0.00 | 0.05 / 19.80 | 0.17 / 19.30 |
| a2_w3_hit4_hp5 | drone_hit=4, drone_hp=5 | 40/4 | 0.82 | 0.17 | 1.00 | nan / 0.67 / 0.20 / 0.53 | 1.00 / 0.00 | 1.00 / 0.00 | 0.00 / 20.00 | 0.05 / 19.80 |
| a3_w3_hit3_hp4_e1 | drone_hit=3, drone_hp=4, energy_per_turn=1 | 40/4 | 0.38 | 0.62 | 1.00 | nan / 0.28 / 0.09 / 0.37 | 1.00 / 0.15 | 1.00 / 1.27 | 0.12 / 19.60 | 0.35 / 19.08 |
| a4_w3_hit4_hp4_e1 | drone_hit=4, drone_hp=4, energy_per_turn=1 | 40/4 | 0.38 | 0.62 | 1.00 | nan / 0.28 / 0.09 / 0.37 | 1.00 / 0.20 | 1.00 / 1.70 | 0.03 / 19.90 | 0.00 / 20.00 |
| a5_w2_hit4_hp4_e1 | wave_size=2, drone_hit=4, drone_hp=4, energy_per_turn=1 | 40/4 | 0.78 | 0.22 | 1.00 | nan / 0.42 / 0.09 / 0.13 | 1.00 / 0.00 | 1.00 / 0.00 | 0.25 / 18.60 | 0.57 / 16.00 |
| a6_w2_hit5_hp5_e1 | wave_size=2, drone_hit=5, drone_hp=5, energy_per_turn=1 | 40/4 | 0.40 | 0.60 | 1.00 | nan / 0.31 / 0.15 / 0.27 | 1.00 / 0.00 | 1.00 / 0.00 | 0.00 / 20.00 | 0.17 / 18.75 |
| a7_w3_hit3_hp5 | drone_hit=3, drone_hp=5 | 40/4 | 0.83 | 0.17 | 1.00 | nan / 0.70 / 0.17 / 0.51 | 1.00 / 0.00 | 1.00 / 0.08 | 0.20 / 19.45 | 0.45 / 18.35 |
| a8_w2_hit5_hp4 | wave_size=2, drone_hit=5, drone_hp=4 | 40/4 | 0.81 | 0.20 | 1.00 | nan / 0.83 / 0.15 / 0.23 | 1.00 / 0.00 | 1.00 / 0.00 | 0.68 / 15.38 | 0.30 / 17.63 |
| b1_w3_1sh | tower_layout=GUN,GUN,SHIELD,GUN,, | 40/4 | 0.99 | 0.01 | 1.00 | nan / 0.76 / 0.12 / 0.47 | 1.00 / 0.00 | 1.00 / 0.00 | 1.00 / 10.35 | 0.97 / 12.80 |
| b2_w3_1sh_hp4 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4 | 40/4 | 0.70 | 0.29 | 1.00 | nan / 0.65 / 0.11 / 0.67 | 1.00 / 0.45 | 1.00 / 1.00 | 0.97 / 14.15 | 0.93 / 15.05 |
| b3_w3_hp4_brace1 | drone_hp=4, deck.zap=2, deck.brace=1 | 40/4 | 0.89 | 0.11 | 1.00 | nan / 0.78 / 0.20 / 0.48 | 1.00 / 0.00 | 1.00 / 0.00 | 1.00 / 12.65 | 1.00 / 12.20 |
| b4_w3_1sh_hp4_brace1 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, deck.brace=1 | 40/4 | 0.73 | 0.27 | 1.00 | nan / 0.67 / 0.09 / 0.77 | 1.00 / 0.65 | 1.00 / 1.45 | 1.00 / 13.05 | 0.88 / 15.00 |
| b5_w2_e1_1sh_hp4_hit3 | wave_size=2, energy_per_turn=1, tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, drone_hit=3 | 40/4 | 0.47 | 0.53 | 1.00 | nan / 0.36 / 0.07 / 0.26 | 1.00 / 0.30 | 1.00 / 0.53 | 0.97 / 15.80 | 0.88 / 16.68 |
| b6_w3_hp5 | drone_hp=5 | 40/4 | 0.84 | 0.15 | 1.00 | nan / 0.67 / 0.20 / 0.53 | 1.00 / 0.00 | 1.00 / 0.00 | 1.00 / 15.00 | 0.97 / 13.25 |
| b7_w3_hp4_waves5 | drone_hp=4, wave_count=5 | 40/4 | 0.93 | 0.07 | 1.00 | nan / 0.78 / 0.26 / 0.29 | 1.00 / 0.00 | 1.00 / 0.00 | 0.95 / 15.40 | 0.97 / 14.55 |
| b8_w3_1sh_waves5 | tower_layout=GUN,GUN,SHIELD,GUN,,, wave_count=5 | 40/4 | 0.99 | 0.01 | 1.00 | nan / 0.78 / 0.14 / 0.40 | 1.00 / 0.00 | 1.00 / 0.00 | 0.95 / 13.60 | 0.93 / 15.70 |
| s1_2gun_hp3 | tower_layout=GUN,,SHIELD,GUN,SHIELD, | 60/0 | 0.00 | 0.00 | 0.98 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 1.00 / 10.23 | 0.98 / 10.53 |
| s2_2gun_hp4 | tower_layout=GUN,,SHIELD,GUN,SHIELD,, drone_hp=4 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 1.00 / 12.63 | 0.98 / 13.10 |
| s3_1sh_hp4_zap2_brace1 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, deck.zap=2, deck.brace=1 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 1.07 | 1.00 / 14.27 | 0.90 / 16.23 |
| s4_1sh_hp5 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 3.10 | 0.77 / 16.87 | 0.85 / 16.90 |
| s5_2gun_hp4_zap2_brace1 | tower_layout=GUN,,SHIELD,GUN,SHIELD,, drone_hp=4, deck.zap=2, deck.brace=1 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 1.00 / 12.70 | 0.98 / 13.20 |
| s6_2gun_1sh_hp3 | tower_layout=GUN,,SHIELD,GUN,, | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 1.00 / 12.43 | 0.98 / 13.53 |
| s7_hp4_zap1_brace1 | drone_hp=4, deck.zap=1, deck.brace=1 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 0.90 / 16.03 | 0.97 / 12.77 |
| s9_1sh_hp4_zapdmg1 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, zap_damage=1 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 4.27 | 0.48 / 18.40 | 0.80 / 17.20 |
| s11_1sh_hp4_waves5 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, wave_count=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 1.20 | 0.72 / 17.50 | 0.48 / 18.37 |
| s12_2gun_hp4_waves5 | tower_layout=GUN,,SHIELD,GUN,SHIELD,, drone_hp=4, wave_count=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 0.82 / 15.73 | 0.85 / 15.90 |
| s13_2gun_1sh_hp4 | tower_layout=GUN,,SHIELD,GUN,,, drone_hp=4 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 2.00 | 0.93 / 15.03 | 0.88 / 16.10 |
| s14_2gun_hp4_hit3 | tower_layout=GUN,,SHIELD,GUN,SHIELD,, drone_hp=4, drone_hit=3 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.00 | 0.50 / 17.55 | 0.52 / 18.12 |
| g1_1sh_hp5_w5 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 3.77 | 0.32 / 19.20 | 0.28 / 19.23 |
| g2_1sh_hp4_zd1_w5 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, zap_damage=1, wave_count=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 4.97 | 0.03 / 19.93 | 0.23 / 19.37 |
| g7_1sh_hp5_hit3 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, drone_hit=3 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 5.10 | 0.07 / 19.87 | 0.03 / 19.93 |
| g8_1sh_hp4_zd1_hit3 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, zap_damage=1, drone_hit=3 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 6.40 | 0.02 / 19.97 | 0.05 / 19.90 |
| g9_1sh_hp3_zd1_w5 | tower_layout=GUN,GUN,SHIELD,GUN,,, zap_damage=1, wave_count=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.93 | 0.52 / 18.30 | 0.52 / 18.10 |
| g10_1sh_hp4_zd1_w2x6 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, zap_damage=1, wave_size=2, wave_count=6 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.20 | 0.65 / 17.90 | 0.72 / 16.93 |
| h1_g1_brace3 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, deck.brace=3 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 3.67 | 0.12 / 19.77 | 0.23 / 19.30 |
| h2_g1_zap4 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, deck.zap=4 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 4.33 | 0.45 / 18.67 | 0.18 / 19.60 |
| h3_g1_hand5 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, hand_size=5 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 2.70 | 0.55 / 18.00 | 0.22 / 19.33 |
| h4_g1_shove1_brace3 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, deck.shove=1, deck.brace=3 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 2.57 | 0.32 / 19.20 | 0.35 / 19.10 |
| h5_1sh_hp5_w5_e3 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, energy_per_turn=3 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 0.13 | 0.35 / 19.13 | 0.30 / 18.87 |
| k1_1sh_hp6_w4 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=6 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 4.23 | 0.48 / 18.37 | 0.78 / 17.47 |
| k2_1sh_hp5_zd1_w4 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, zap_damage=1 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 6.50 | 0.33 / 19.23 | 0.77 / 17.67 |
| k3_1sh_hp5_w5_bump2 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, shove_bump_damage=2 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 3.17 | 0.32 / 19.20 | 0.35 / 18.87 |
| k4_1sh_hp4_zd1_w4_hit3 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=4, zap_damage=1, drone_hit=3, start_hp=20 | 60/0 | 0.00 | 0.00 | 1.00 | nan / 0.00 / 0.00 / 0.00 | 0.00 / 0.00 | 1.00 / 6.40 | 0.02 / 19.97 | 0.05 / 19.90 |
| I2F_k3_200 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5, shove_bump_damage=2 | 200/6 | 0.55 | 0.45 | 1.00 | nan / 0.43 / 0.34 / 0.73 | 1.00 / 2.39 | 1.00 / 3.47 | 0.27 / 19.23 | 0.30 / 19.08 |
| I2F_g1_200 | tower_layout=GUN,GUN,SHIELD,GUN,,, drone_hp=5, wave_count=5 | 200/6 | 0.56 | 0.44 | 1.00 | nan / 0.54 / 0.11 / 0.80 | 1.00 / 3.63 | 1.00 / 3.95 | 0.27 / 19.23 | 0.23 / 19.39 |

## Reading (iteration 2)
1. Free turning makes careful play about 15 times better than random play (a random rotation points the shield away),
   so with two shields GREEDY loses about 0 while RANDOM loses 10-15 (a1-a8, b3, b6, s1, s2, s5, s7, s12, s14).
2. One shield plus tougher drones closes the gap (s4, s9, g1, k1-k3): GREEDY loses 3-6.
3. **Shipped (proto_config.tres): k3** = 1sh layout, drone 5 HP, 5 waves of 3, Shove bump 2 (energy 2, hand 4, deck
   Zap 3 / Shove 2 / Brace 2, hit 2, HP 20). At 200 seeds, beam 6: GREEDY loses 3.47 and wins 1.00, RANDOM wins 0.305,
   baseline wins 0.265, no card flagged (Zap 0.43, Shove 0.35, Brace 0.73). Misses: **BEST loses 2.39 (target <= 2) and
   2+ near-distinct lines on 0.55 of turns (target >= 0.7; 0.45 forced)**. g1 (bump 1) is no better (0.56, BEST 3.63,
   Shove 0.11).
4. Not tried yet, the likely next levers for the near-ties: a second SHIELD with 5 HP drones and 5 waves (two
   blockers give more equal lines), hand 5 / energy 2 (more card choice), drone_steps 0 for some waves.

## Iteration 3 (PROTO1c, 2026-11-03): two SHIELDs back, pressure from a chip

Brief: k3 (one SHIELD) left 45 % of turns forced and turning mattered little, so go back to two SHIELDs and find
pressure elsewhere. New rule lever `shield_chip` (HP a drone still costs when it lands on a SHIELD or a braced slice; 0 =
the old full block). New measures: **turn-mattered** = share of BEST turns whose chosen line ends with a rotation
different from the one at turn start (target >= 0.5); **turn-needed** = the stricter share where no line that keeps the
start rotation reaches the best score. 60-seed rows are screens (beam 0: greedy / baseline / random only); F_ rows are
200 seeds, beam 6. Logs: D:/rc_tmp/protoc/s1..s3_*.out. ("hp5 w5" = drone 5 HP, 5 waves.)

| try | overrides (on the iteration-2 defaults; 2sh = GUN,GUN,SHIELD,GUN,SHIELD,blank) | seeds/beam | 2+ near-distinct | forced | turn-mattered | turn-needed | play rate zap / shove / brace | best win / HP lost | greedy win / HP lost | baseline win / HP lost | random win / HP lost |
|---|---|---|---|---|---|---|---|---|---|---|---|
| c1_base2 | 2sh, hp5 w5 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 0.00 | 0.62 / 17.97 | 0.85 / 15.80 |
| c2_hand5 | 2sh, hp5 w5, hand_size=5 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 0.00 | 0.85 / 16.03 | 0.83 / 16.33 |
| c3_brace1 | 2sh, hp5 w5, deck.brace=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 0.03 | 0.78 / 16.50 | 0.70 / 16.77 |
| c4_hit3 | 2sh, hp5 w5, drone_hit=3 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 0.00 | 0.00 / 20.00 | 0.15 / 19.50 |
| c5_chip | 2sh, hp5 w5, shield_chip=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 8.87 | 0.27 / 19.57 | 0.08 / 19.85 |
| c6_chip_hit3 | 2sh, hp5 w5, shield_chip=1, drone_hit=3 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 8.73 | 0.00 / 20.00 | 0.00 / 20.00 |
| c7_chip_brace1 | 2sh, hp5 w5, shield_chip=1, deck.brace=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 8.15 | 0.52 / 18.52 | 0.10 / 19.88 |
| c8_hand5_brace1 | 2sh, hp5 w5, hand_size=5, deck.brace=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 0.00 | 0.88 / 15.17 | 0.77 / 16.47 |
| d1_chip_hand5 | 2sh, hp5 w5, shield_chip=1, hand_size=5 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 7.52 | 0.67 / 18.13 | 0.10 / 19.87 |
| d2_chip_hand5_brace1 | 2sh, hp5 w5, shield_chip=1, hand_size=5, deck.brace=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 6.78 | 0.80 / 17.30 | 0.07 / 19.82 |
| d3_chip_hp4 | 2sh, drone_hp=4, wave_count=5, shield_chip=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 5.12 | 0.75 / 17.82 | 0.30 / 19.33 |
| d4_chip_hp4_hand5 | 2sh, drone_hp=4, wave_count=5, shield_chip=1, hand_size=5 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 4.60 | 0.93 / 16.72 | 0.35 / 19.32 |
| d5_chip_hp25_hand5 | 2sh, hp5 w5, shield_chip=1, hand_size=5, start_hp=25 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 7.52 | 1.00 / 18.45 | 0.90 / 22.43 |
| d6_chip_w4 | 2sh, drone_hp=5, wave_count=4, shield_chip=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 6.83 | 0.97 / 16.83 | 0.78 / 17.65 |
| d7_chip_hp4_w4 | 2sh, drone_hp=4, wave_count=4, shield_chip=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 3.80 | 1.00 / 14.40 | 0.88 / 16.10 |
| d8_chip_hp4_hand5_brace1 | 2sh, drone_hp=4, wave_count=5, shield_chip=1, hand_size=5, deck.brace=1 | 60/0 | - | - | - | - | - / - / - | - | 1.00 / 4.20 | 1.00 / 16.13 | 0.30 / 19.25 |
| F_d3_chip_hp4 | 2sh, drone_hp=4, wave_count=5, shield_chip=1 | 200/6 | 0.91 | 0.09 | 0.80 | 0.68 | 0.64 / 0.69 / 0.07 | 1.00 / 4.43 | 1.00 / 5.16 | 0.67 / 18.11 | 0.30 / 19.34 |
| F_d4_chip_hp4_hand5 | 2sh, drone_hp=4, wave_count=5, shield_chip=1, hand_size=5 | 200/6 | 0.94 | 0.06 | 0.80 | 0.68 | 0.46 / 0.66 / 0.03 | 1.00 / 3.83 | 1.00 / 4.55 | 0.93 / 16.86 | 0.28 / 19.49 |
| F_d6_chip_hp5_w4 | 2sh, drone_hp=5, wave_count=4, shield_chip=1 | 200/6 | 0.88 | 0.12 | 0.83 | 0.70 | 0.65 / 0.65 / 0.11 | 1.00 / 6.03 | 1.00 / 6.84 | 0.94 / 16.64 | 0.76 / 17.87 |
| F_d8_chip_hp4_hand5_brace1 | 2sh, drone_hp=4, wave_count=5, shield_chip=1, hand_size=5, deck.brace=1 | 200/6 | 0.96 | 0.04 | 0.81 | 0.68 | 0.37 / 0.62 / 0.02 | 1.00 / 3.50 | 1.00 / 4.19 | 1.00 / 16.22 | 0.27 / 19.41 |

## Reading (iteration 3)
1. The briefed levers on two SHIELDs (c1-c4, c8): two shields + drone 5 HP + 5 waves alone (c1), hand 5 (c2), Brace 1
   (c3), hit 3 (c4) and hand 5 + Brace 1 (c8) leave GREEDY at 0-0.03 HP lost (c4, hit 3, also crushes RANDOM: wins 0.15,
   yet GREEDY still loses 0). Free turning keeps careful play far ahead of random whatever the drones weigh.
2. The chip (c5-c7) is the lever that works: with 1 HP per shielded landing every turn has a price. At drone 5 HP it is
   too harsh for RANDOM (wins 0.08-0.10) and GREEDY loses 7.5-8.9; easing with hand 5 / Brace 1 (d1, d2) helps GREEDY
   (6.8-7.5) but RANDOM stays under 0.3.
3. Drone 4 HP + chip (d3, d4, d8) brings RANDOM to 0.30-0.35 and GREEDY to 4-5. 25 HP (d5) and four waves (d6, d7) ease
   RANDOM too far (0.78-0.90).
4. 200 seeds, beam 6: **F_d3 shipped.** Layout GUN GUN SHIELD GUN SHIELD blank, drone 4 HP, hits 2 (chip 1 on a SHIELD),
   5 waves of 3, HP 20, energy 2, hand 4, deck Zap 3 / Shove 2 / Brace 2, Shove bump 2. GREEDY wins 1.00, loses 5.16
   (target 3-8: met); RANDOM wins 0.305 (0.3-0.7: met); 2+ near-distinct 0.91 (>= 0.7: met); no card flagged (Zap 0.64,
   Shove 0.69, Brace 0.07, close to the 0.05 floor); **turn-mattered 0.80** (>= 0.5: met; turn-needed 0.68).
   **Missed: BEST loses 4.43 (target <= 2).** With a chip every shielded landing costs 1 HP, so BEST's floor sits above 2;
   it is still 0.7 HP better than GREEDY. d4 / d8 (hand 5) get BEST to 3.8 / 3.5 but push Brace to 0.03 / 0.02 (flagged),
   so they were not shipped.


## PROTO1d (2026-11-03): turning is a decision
Rules change (flags in `proto_config.tres`): `free_turns` 1 and `extra_turn_cost` 1 (one free tower step per turn, each
further step costs 1 energy; the tower stays where it is left), `shield_chip` 0 (a shield blocks fully). The solver now
enumerates card plays AND tower steps in any order (a line is a sequence of both), BASELINE uses the free step only,
RANDOM takes a random free step (left, right or none) then random cards. New measures: **skill spread** = GREEDY HP lost
minus BEST HP lost, and the standard deviation of GREEDY's HP lost over seeds. `--first=N` runs seeds 1000+N... (the 200
seeds were run as 4 x 50 and merged: equal-weight means, total variance for the sd).

Targets (200 seeds, beam 6): GREEDY loses 3-8 and wins >= 0.9; RANDOM wins 0.3-0.7; BEST loses <= 2; near-distinct
>= 0.7; turn-mattered >= 0.5; no card > 0.90 or < 0.05; skill spread >= 2; GREEDY sd >= 2.

| try | overrides (on the new rules, start_hp 20, 5 waves x 3, hit 2) | seeds/beam | greedy lost / sd | best lost | spread | random win | note |
|---|---|---|---|---|---|---|---|
| t0 | none (full block + limited turn) | 60/0 | 0.03 / 0.26 | - | - | 0.95 | far too easy |
| a1 | wave_size=4 | 40/0 | 2.30 / 1.65 | - | - | 0.35 | |
| a2 | wave_size=4, drone_hit=3 | 40/0 | 3.45 / 2.47 | - | - | 0.00 | random dies: more HP |
| a3 | wave_size=3, drone_hit=3 | 40/0 | 0.00 / 0.00 | - | - | 0.38 | |
| a4 | wave_size=4, layout one shield | 40/0 | 8.75 / 0.97 | - | - | 0.03 | too hard |
| b1 | wave_size=4, hit 3, start_hp=30 | 40/0 | 3.45 / 2.47 | - | - | 0.35 | |
| b2 | same, start_hp=40 | 40/0 | 3.45 / 2.47 | - | - | 0.95 | |
| b3 | wave_size=4, wave_count=6 | 40/0 | 2.60 / 1.74 | - | - | 0.05 | |
| b4 | b1 + drone_hp=5 | 40/0 | 7.35 / 2.32 | - | - | 0.15 | |
| c1 | b1 | 60/4 | 3.20 / 2.44 | 1.35 | 1.85 | 0.33 | spread just short |
| c2 | b4 | 60/4 | 7.35 / 2.35 | 5.35 | 2.00 | 0.15 | best far over 2 |
| c3 | b1 + wave_count=6 | 60/4 | 3.95 / 2.65 | 2.05 | 1.90 | 0.03 | |
| d1 | b1 + hand_size=3 | 60/4 | 4.40 / 2.29 | 2.85 | 1.55 | 0.33 | |
| d2 | hit 3, size 4, hp 40, 6 waves | 60/4 | 3.95 / 2.65 | 2.05 | 1.90 | 0.58 | |
| d3 | b1 + steps -2..2 | 60/4 | 3.85 / 2.06 | 2.00 | 1.85 | 0.32 | |
| e1 | d2 + steps -2..2 | 60/4 | 4.65 / 2.35 | 2.55 | 2.10 | 0.58 | |
| e2 | wave_size=5, hit 2, hp 30 | 60/4 | 8.27 / 1.53 | 7.33 | 0.93 | 0.70 | too hard for BEST |
| e3 | hit 3, size 4, hp 40, 7 waves | 60/4 | 5.30 / 2.41 | 2.05 | 3.25 | 0.28 | random just short |
| **F** | **hit 3, size 4, 7 waves, start_hp 44 (shipped)** | **200/6** | **5.25 / 2.63** | **1.95** | **3.30** | **0.38** | **all targets met** |

Shipped, 200 seeds beam 6: GREEDY win 1.00 lost 5.25 (sd 2.63); BEST win 1.00 lost 1.95; BASELINE win 0.325 lost 42.5 (of
44); RANDOM win 0.38; skill spread 3.30; 2+ near-distinct 0.700 (forced 0.30); turn-mattered 0.645 (BEST's line ends with a
different tower position on 64 % of turns); turn-needed 0.584; play rate (cards played / drawn, BEST) zap 0.45, shove 0.45,
brace 0.60 (no flag); BEST beats BASELINE by 2+ in 100 % of fights. Near-distinct sits on the 0.7 line (shards 0.673 /
0.698 / 0.725 / 0.705).

## PROTO1e (2026-11-03): drones stay until killed
Rules change (flags in `proto_config.tres`): `persist_drones` (an INNER drone hits every END TURN and stays until killed),
`one_per_inner` (an OUTER drone waits while its INNER sector is held). New solver measures: **paid** = share of turns where
BEST pays for an extra tower step; **kill-mattered** = share of turns where BEST's line kills an INNER drone that a no-kill
line would leave AND that changes the next turn's HP lost. Targets: GREEDY wins >= 0.85 and loses 6-15; RANDOM wins
0.2-0.6; BEST loses <= 4; spread >= 3; GREEDY sd >= 2; near-distinct >= 0.7; turn-mattered >= 0.5; no card > 0.80 or <
0.10; paid >= 0.10; kill-mattered >= 0.4.

Tries (small samples, beam 0 or 3-6; the screen was done with 2-24 seeds per try, so read the columns as direction, not
as measurements; try names are the scratch file names in D:/rc_tmp/proto1e):

| try | overrides on the then-current rules | seeds/beam | greedy win / lost | best lost | random win | paid | kill-mattered | turn-mattered |
|---|---|---|---|---|---|---|---|---|
| a1 | gun_damage=2, wave_size=3 | 24/0 | 1.00 / 0.0 | 0.0 | 0.96 | 0.00 | 0.00 | 0.00 |
| a2 | gun_damage=2, wave_size=3, hand_size=3 | 24/0 | 1.00 / 0.1 | 0.0 | 0.92 | 0.00 | 0.00 | 0.00 |
| a3 | gun_damage=2, wave_size=3, energy_per_turn=3 | 24/0 | 1.00 / 0.0 | 0.0 | 1.00 | 0.00 | 0.00 | 0.00 |
| b1 | gun_damage=2, wave_size=4 | 24/0 | 1.00 / 1.5 | 0.0 | 0.38 | 0.00 | 0.00 | 0.00 |
| b2 | gun_damage=1, wave_size=3 | 24/0 | 1.00 / 9.2 | 0.0 | 0.00 | 0.00 | 0.00 | 0.00 |
| b3 | gun_damage=2, wave_size=4, hand_size=3 | 24/0 | 1.00 / 4.6 | 0.0 | 0.33 | 0.00 | 0.00 | 0.00 |
| c1 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8 | 24/0 | 1.00 / 6.5 | 0.0 | 0.08 | 0.00 | 0.00 | 0.00 |
| c2 | gun_damage=2, wave_size=4, hand_size=3, drone_hit=4 | 24/0 | 1.00 / 6.2 | 0.0 | 0.00 | 0.00 | 0.00 | 0.00 |
| c3 | gun_damage=1, drone_hp=3, wave_size=3 | 24/0 | 1.00 / 0.0 | 0.0 | 0.33 | 0.00 | 0.00 | 0.00 |
| d1 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8, start_hp=56 | 24/0 | 1.00 / 6.5 | 0.0 | 0.54 | 0.00 | 0.00 | 0.00 |
| d2 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8, start_hp=64 | 24/0 | 1.00 / 6.5 | 0.0 | 0.88 | 0.00 | 0.00 | 0.00 |
| d3 | gun_damage=2, wave_size=4, hand_size=4, energy_per_turn=3, wave_count=8 | 24/0 | 1.00 / 0.0 | 0.0 | 0.54 | 0.00 | 0.00 | 0.00 |
| e0 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8, start_hp=56 | 12/6 | 1.00 / 5.8 | 0.5 | 0.58 | 0.00 | 0.00 | 0.70 |
| e1 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8, start_hp=56 | 12/6 | 1.00 / 5.8 | 0.5 | 0.58 | 0.00 | 0.00 | 0.64 |
| e2 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8, start_hp=56 | 12/6 | 1.00 / 5.8 | 0.5 | 0.58 | 0.05 | 0.01 | 0.64 |
| f1 | gun_damage=2, wave_size=5, hand_size=3, wave_count=6, start_hp=56 | 12/3 | 1.00 / 8.5 | 4.5 | 0.67 | 0.03 | 0.09 | 0.66 |
| f2 | gun_damage=2, wave_size=5, hand_size=4, energy_per_turn=3, wave_count=6, start_hp=56 | 12/3 | 1.00 / 0.0 | 0.0 | 1.00 | 0.05 | 0.00 | 0.72 |
| f3 | gun_damage=2, wave_size=4, hand_size=3, drone_hit=4, wave_count=8, start_hp=70 | 12/3 | 1.00 / 7.7 | 3.3 | 0.42 | 0.06 | 0.06 | 0.64 |
| g1 | gun_damage=2, wave_size=5, hand_size=3, wave_count=6, start_hp=56, deck.zap=4, deck.shove=1 | 12/3 | 1.00 / 12.2 | 8.0 | 0.50 | 0.03 | 0.18 | 0.63 |
| g2 | gun_damage=2, wave_size=5, hand_size=3, wave_count=6, start_hp=56, drone_hp=5, deck.zap=4, deck.shove=1 | 12/3 | 0.75 / 50.2 | 44.4 | 0.00 | 0.02 | 0.45 | 0.48 |
| g3 | gun_damage=2, wave_size=6, hand_size=3, wave_count=5, start_hp=56, deck.zap=4, deck.shove=1 | 12/3 | 1.00 / 15.0 | 14.0 | 0.25 | 0.03 | 0.25 | 0.64 |
| h1 | gun_damage=2, wave_size=5, hand_size=3, wave_count=6, start_hp=56, card_costs.shove=2 | 12/3 | 1.00 / 19.2 | 11.8 | 0.17 | 0.04 | 0.19 | 0.59 |
| h2 | gun_damage=2, wave_size=5, hand_size=3, wave_count=6, start_hp=56, shove_bump_damage=1 | 12/3 | 1.00 / 18.8 | 13.5 | 0.08 | 0.01 | 0.23 | 0.50 |
| h3 | gun_damage=2, wave_size=4, hand_size=3, wave_count=8, start_hp=56, card_costs.shove=2 | 12/3 | 1.00 / 15.0 | 9.0 | 0.00 | 0.07 | 0.15 | 0.56 |
| h4 | gun_damage=2, wave_size=5, hand_size=3, wave_count=5, start_hp=56, card_costs.shove=2 | 12/3 | 1.00 / 15.5 | 9.0 | 0.50 | 0.08 | 0.18 | 0.59 |
| i1 | gun_damage=2, wave_size=5, hand_size=3, wave_count=5, start_hp=56, card_costs.shove=2, drone_hit=2 | 12/3 | 1.00 / 10.3 | 6.0 | 1.00 | 0.08 | 0.18 | 0.59 |
| i2 | gun_damage=2, wave_size=5, hand_size=3, wave_count=5, start_hp=56, card_costs.shove=2, deck.zap=3, deck.shove=1, deck.brace=3 | 12/3 | 1.00 / 12.5 | 6.2 | 0.50 | 0.08 | 0.09 | 0.55 |

Shipped (F, 48 seeds, beam 6, merged from 4 shards): hand 3, energy 2, 5 waves of 5, start HP 56, gun 2, drone HP 4, hit 3,
deck Zap 3 / Shove 1 / Brace 3, Shove cost 2, other costs 1.

| measure | F | target | met |
|---|---|---|---|
| GREEDY win / lost / sd | 1.00 / 12.5 / 3.43 | >= 0.85, 6-15, >= 2 | yes |
| RANDOM win | 0.604 | 0.2-0.6 | on the line |
| BEST lost | 6.81 | <= 4 | NO |
| skill spread | 5.69 | >= 3 | yes |
| near-distinct | 0.841 | >= 0.7 | yes |
| turn-mattered | 0.554 | >= 0.5 | yes |
| play rate Zap / Shove / Brace | 0.79 / 0.345 / 0.467 | 0.10-0.80 | yes (Zap just under) |
| paid (extra tower step) | 0.053 | >= 0.10 | NO |
| kill-mattered | 0.132 | >= 0.4 | NO |

Reading: persistence works as pressure (GREEDY loses 12.5 against BEST 6.8, a wide skill gap, RANDOM near coin-flip), but
the two new "depth" measures miss: BEST rarely pays for a second tower step (the 2-energy budget goes to Zap and Brace) and
a kill rarely changes next turn's loss because the ring refills from the waiting queue. Not chased (night rule: playable
beats targets); the designer's hands-on playtest decides.
