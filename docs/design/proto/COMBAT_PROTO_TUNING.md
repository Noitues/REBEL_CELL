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
