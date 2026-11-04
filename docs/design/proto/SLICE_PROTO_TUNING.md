# Slice prototype P2: solver tuning log (PROTO2, 2026-11-03)

Rules: `docs/design/proto/SLICE_PROTO.md`. Numbers: `tools/proto_slice/proto_slice_config.tres`. Solver:
`godot --headless --path . -s res://tools/proto_slice/proto_slice_solver.gd -- --seeds=200 --beam=6 --out=<file.json> [--set=key=value ...] [--first=N]`
(`--set` overrides a copy of the config: plain keys, `deck.<kind>=n`, `cost.<kind>=n`, `hp.<kind>=n`,
`drone_steps=-1,0,1`, `drone_consumed=0|1`; `--first=N` runs seeds 1000+N.. so one set can be split over processes;
`--trace=<seed>` prints BEST's whole fight for one seed).

## Policies and measures
- **BEST:** beam search over whole turns with the draws known (a ceiling, not a human). **GREEDY:** this turn's best
  line only (HP lost this END TURN, then threat left; a careful human with no plan). **RANDOM:** random legal installs
  (a random card into a random socket) until the energy runs out (a beginner clicking around).
- **Ranking (beam and GREEDY only; BEST's final pick is exact HP lost):** HP lost + 0.5 x breach per drone HP still
  alive - 0.2 per slice HP standing in a socket a drone is coming at (from row c on; rows a-b credited every slice).
- **HP is out of the solver's reach:** every policy plays with unbounded HP and a win is judged against the start HP
  afterwards, so one run gives the win rate at every start HP (`start_hp_for`: the least start HP at which RANDOM wins
  0.60 / 0.85 of fights). HP changes nothing in a fight but its end, so this is exact.
- **Lines:** every install order and socket, deduped by end state. **2+ near-distinct:** share of BEST's turns with two
  or more lines within 1 HP of the best that end clearly differently (other drones alive or other slices standing).
- **Play rate:** cards played / cards drawn, per kind, in BEST's lines (target 0.2-0.8).
- **Short of defends:** at the start of a turn, the hits this END TURN would put on EMPTY sockets (with nothing
  installed, after the standing guns fire) outnumber the SHIELD cards the hand can afford (target >= 0.25 of turns).

## Targets (brief) and the result (200 seeds, beam 6, the shipped config)

| measure | target | result |
|---|---|---|
| GREEDY win | >= 0.95 | **1.00** (HP lost 4.46) |
| RANDOM win | 0.60-0.85 | **0.71** (HP lost 31.6 of 36; 0.60 at 34 HP, 0.85 at 37 HP) |
| BEST HP lost | about 0-3 | **2.06** (max 9) |
| BEST beats GREEDY | >= 2 HP on average | **2.40** (by 2+ in 0.61 of fights) |
| 2+ near-distinct | >= 0.6 | **0.92** (forced 0.08) |
| play rate GUN / SHIELD | 0.2-0.8 each | **0.56 / 0.77** (share of plays 0.42 / 0.58) |
| short of defends | >= 0.25 of turns | **0.34** of BEST's turns, 0.42 of GREEDY's |
| fight length | 6-8 turns | **7** |

Shipped: start_hp 36, hand 3, energy 2, deck 4 GUN + 4 SHIELD, cost 1 each, GUN 1 HP, SHIELD 2 HP, gun damage 1,
drone 2 HP, hit 1, empty socket costs 3, drones consumed, 6 waves of 4, straight steps.

## Tries (in order)
Rows a-f override the iteration-0 base (start_hp 20, hand 4, energy 2, 4+4 deck, drone 2 HP / hit 1, breach 2, 6 waves of
3, consumed, straight). Rows g override the shipped config. "-" = not measured (beam 0 is a fast GREEDY / RANDOM
screen). Rows a-b capped HP at 20, so their RANDOM loss reads 20 and RANDOM's start HP is unknown ("?").

| try | overrides | seeds/beam | turns | BEST win / HP lost | GREEDY HP lost | BEST beats GREEDY | RANDOM HP lost | RANDOM 0.60-0.85 at HP | 2+ near-distinct | play rate gun / shield | short of defends best / greedy |
|---|---|---|---|---|---|---|---|---|---|---|---|
| s0 | iteration 0 | 40/4 | 7.0 | 1.00 / 0.00 | 0.00 | 0.00 | 13.0 | ? | 1.00 | 0.49 / 0.49 | 0.01 / 0.03 |
| a_0 | wave_size=4 | 60/0 | 7.0 | - | 1.50 | - | 19.0 | ?-? | - | - | - / 0.19 |
| a_1 | wave_size=4, drone_hp=3 | 60/0 | 7.0 | - | 4.73 | - | 19.7 | ?-? | - | - | - / 0.40 |
| a_2 | drone_consumed=0 | 60/0 | 7.6 | - | 19.93 | - | 20.0 | ?-? | - | - | - / 0.56 |
| a_3 | wave_size=4, drone_consumed=0 | 60/0 | 5.1 | - | 20.00 | - | 20.0 | ?-? | - | - | - / 0.63 |
| a_4 | drone_hp=3 | 60/0 | 7.0 | - | 0.37 | - | 14.9 | ?-? | - | - | - / 0.13 |
| a_5 | wave_size=4, breach_cost=3 | 60/0 | 7.0 | - | 2.40 | - | 19.9 | ?-? | - | - | - / 0.19 |
| a_6 | drone_hit=2 | 60/0 | 7.0 | - | 0.73 | - | 16.6 | ?-? | - | - | - / 0.12 |
| a_7 | energy_per_turn=1, hand_size=3 | 60/0 | 7.0 | - | 11.67 | - | 19.3 | ?-? | - | - | - / 0.69 |
| b_0 | wave_size=4 | 40/4 | 7.0 | 1.00 / 0.70 | 1.60 | 0.90 | 19.3 | ?-? | 0.99 | 0.37 / 0.63 | 0.15 / 0.20 |
| b_1 | wave_size=4, drone_hp=3 | 40/4 | 7.0 | 1.00 / 3.30 | 4.90 | 1.60 | 19.9 | ?-? | 0.99 | 0.31 / 0.69 | 0.34 / 0.39 |
| b_2 | wave_size=2, drone_consumed=0 | 40/4 | 14.5 | 0.90 / 0.55 | 3.50 | 2.95 | 20.0 | ?-? | 1.00 | 0.27 / 0.48 | 0.01 / 0.07 |
| b_3 | wave_size=4, energy_per_turn=3 | 40/4 | 7.0 | 1.00 / 0.00 | 0.00 | 0.00 | 14.7 | ?-? | 1.00 | 0.60 / 0.80 | 0.01 / 0.04 |
| c_0 | wave_size=4, drone_hp=3 | 40/4 | 7.0 | 1.00 / 3.30 | 4.80 | 1.50 | 23.6 | 25-29 | 0.99 | 0.31 / 0.69 | 0.34 / 0.41 |
| c_1 | wave_size=4, drone_hp=3, hand_size=5 | 40/4 | 7.0 | 1.00 / 2.95 | 4.35 | 1.40 | 23.3 | 25-29 | 1.00 | 0.22 / 0.57 | 0.25 / 0.31 |
| c_2 | wave_size=4, drone_hp=3, drone_steps=-1,0,1 | 40/4 | 7.0 | 1.00 / 3.10 | 4.70 | 1.60 | 23.5 | 25-29 | 0.98 | 0.30 / 0.70 | 0.32 / 0.41 |
| c_3 | wave_size=4, drone_hp=3, breach_cost=3 | 40/4 | 7.0 | 1.00 / 5.25 | 7.20 | 1.95 | 35.5 | 37-43 | 0.99 | 0.31 / 0.69 | 0.33 / 0.41 |
| d_0 | wave_size=5 | 60/0 | 7.0 | - | 9.80 | - | 29.9 | 31-35 | - | - | - / 0.62 |
| d_1 | wave_size=5, energy_per_turn=3 | 60/0 | 7.0 | - | 0.40 | - | 21.9 | 23-27 | - | - | - / 0.21 |
| d_2 | wave_size=4, wave_count=7 | 60/0 | 8.0 | - | 1.77 | - | 24.4 | 27-29 | - | - | - / 0.20 |
| d_3 | wave_size=4, hand_size=3 | 60/0 | 7.0 | - | 3.17 | - | 20.3 | 23-25 | - | - | - / 0.44 |
| d_4 | wave_size=4, drone_steps=-1,0,1 | 60/0 | 7.0 | - | 3.17 | - | 21.9 | 23-27 | - | - | - / 0.29 |
| d_5 | wave_size=4, deck.gun=3, deck.shield=5 | 60/0 | 7.0 | - | 1.27 | - | 20.5 | 23-25 | - | - | - / 0.12 |
| d_6 | wave_size=4, deck.gun=5, deck.shield=3 | 60/0 | 7.0 | - | 2.57 | - | 21.3 | 23-27 | - | - | - / 0.41 |
| d_7 | drone_consumed=0, wave_size=2, wave_count=4 | 60/0 | 9.1 | - | 0.60 | - | 133.1 | 149-187 | - | - | - / 0.04 |
| d_8 | drone_consumed=0, wave_size=3, wave_count=4, energy_per_turn=3 | 60/0 | 23.6 | - | 12.13 | - | 168.5 | 177-211 | - | - | - / 0.11 |
| d_9 | drone_consumed=0, wave_size=2, wave_count=5, energy_per_turn=3 | 60/0 | 11.0 | - | 1.23 | - | 112.9 | 117-159 | - | - | - / 0.04 |
| e_0 | wave_size=5 | 40/4 | 7.0 | 1.00 / 8.90 | 9.95 | 1.05 | 30.6 | 31-37 | 0.99 | 0.30 / 0.70 | 0.59 / 0.62 |
| e_1 | wave_size=4, hand_size=3 | 40/4 | 7.0 | 1.00 / 2.00 | 3.30 | 1.30 | 20.8 | 23-25 | 0.92 | 0.59 / 0.74 | 0.38 / 0.47 |
| e_2 | wave_size=4, drone_steps=-1,0,1 | 40/4 | 7.0 | 1.00 / 1.45 | 3.00 | 1.55 | 21.9 | 23-27 | 0.98 | 0.39 / 0.61 | 0.18 / 0.26 |
| e_3 | wave_size=4, deck.gun=5, deck.shield=3 | 40/4 | 7.0 | 1.00 / 1.75 | 2.75 | 1.00 | 21.6 | 23-25 | 0.95 | 0.37 / 0.71 | 0.39 / 0.43 |
| f_0 | wave_size=4, drone_steps=-1,0,1, breach_cost=3 | 40/4 | 7.0 | 1.00 / 2.17 | 4.58 | 2.40 | 32.9 | 34-40 | 0.98 | 0.39 / 0.61 | 0.19 / 0.27 |
| f_1 | wave_size=4, drone_steps=-1,0,1, hand_size=3, breach_cost=3 | 40/4 | 7.0 | 1.00 / 3.68 | 5.85 | 2.17 | 33.2 | 37-40 | 0.93 | 0.57 / 0.76 | 0.41 / 0.45 |
| **f_2** | **wave_size=4, hand_size=3, breach_cost=3** | 40/4 | 7.0 | 1.00 / 2.85 | 5.03 | 2.17 | 31.2 | 34-37 | 0.93 | 0.58 / 0.75 | 0.40 / 0.47 |
| f_3 | wave_size=4, drone_steps=-1,0,1, hand_size=3 | 40/4 | 7.0 | 1.00 / 2.35 | 3.90 | 1.55 | 22.1 | 25-27 | 0.93 | 0.55 / 0.78 | 0.39 / 0.45 |
| **F1** | **f_2 + start_hp 36 (shipped)** | 200/6 | 7.0 | 1.00 / 2.06 | 4.46 | 2.40 | 31.6 | 34-37 | 0.92 | 0.56 / 0.77 | 0.34 / 0.42 |
| g_0 | shipped + drone_consumed=0 | 200/0 | 30 (cap) | - | 865.7 | - | 1115.3 | 1153-1219 | - | - | - / 0.95 |
| g_1 | shipped + drone_consumed=0, turn_limit=10 | 200/0 | 10.0 | - | 253.5 | - | 336.9 | 343-367 | - | - | - / 0.85 |
| g_2 | shipped + drone_steps=-1,0,1 | 200/0 | 7.0 | - | 6.08 | - | 33.1 | 37-40 | - | - | - / 0.49 |

## What the tries say
- **Drones consumed vs staying (a_2, a_3, b_2, d_7-d_9, g_0, g_1):** staying drones pile up (four a wave against two
  installs a turn), and a drone in front of a shield can never be shot, so every policy loses at the shipped numbers;
  with fewer drones GREEDY wins 0.38-0.90 but fights run 9-24 turns and RANDOM never wins. Consumed is kept: guns kill
  what they meet early, shields buy two hits, and the fight is always waves + 1 turns.
- **drone_hp 3 (a_1, b_1, c_*):** a GUN can hit a drone at most twice (OUTER, then INNER), so a 3 HP drone always
  reaches the tower: guns stop killing and become 1-HP shields that chip. Rejected (guns must matter); drone_hp stays 2.
- **Pressure** came from wave_size 4 (a 2 HP drone needs a gun placed a turn early, or a slice to soak it) and a hand
  of 3 (with energy 2 the hand is often short of shields: short of defends 0.10 -> 0.40). **breach_cost 3** made the
  planning gap read in HP (1.3 -> 2.2) without changing who wins; **start_hp 36** then puts RANDOM at 0.71.
- **Sideways steps (c_2, e_2, f_0, f_1, g_2)** help the planning gap a little but cut the short-of-defends share at hand
  4 and are harder to read (P1 testers); straight steps are kept.
- More energy (b_3, d_1) makes every policy perfect; more cards in hand (c_1) or more waves (d_2) change little.

## No-words read (24 boards, every word hidden, Batch, $0.51)
Asked per board: (a) gun damage each drone takes, (b) what each INNER hit does (destroyed first / absorbed / breaks the
slice / HP cost), (c) what each socket holds after END TURN, (d) HP lost this END TURN (`proto_slice_quiz.py`).

| model | a gun damage | b hit | c sockets after | d HP lost | all |
|---|---|---|---|---|---|
| haiku | 100 % (192/192) | 100 % (96/96) | 94 % (135/144) | 100 % (24/24) | 98 % |
| sonnet | 100 % (192/192) | 100 % (96/96) | 100 % (144/144) | 100 % (24/24) | 100 % |

The quiz ran on the capture before the last polish (straight-step chevron moved further from the drone letter, empty
sockets without radial dashes); the truth files are identical.
