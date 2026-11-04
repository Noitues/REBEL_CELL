# Slice prototype P2: solver tuning log (PROTO2, 2026-11-03)

Rules: `docs/design/proto/SLICE_PROTO.md`. Numbers: `tools/proto_slice/fight_easy.tres` (fight 1; was proto_slice_config.tres) and `fight_hard.tres` (fight 2, PROTO2d). Solver (`--fight=easy|hard`, default easy):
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

## Targets (brief) and the result (200 seeds, beam 6, the PROTO2 config; superseded by PROTO2b at the end)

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

## PROTO2b (2026-11-03 night): give the GUN a job

Testers (4/10, 3/10): the GUN was "a worse shield" and every turn was "a card on each red -3". Brief targets (200 seeds,
the PROTO2 easy-fight targets kept): GREEDY wins >= 0.95; RANDOM 0.6-0.85; BEST beats GREEDY by >= 2 HP; GUN and SHIELD
each 0.3-0.7 of installs; **gun-invest**: BEST installs a GUN on a socket no INNER drone faces this turn on >= 0.3 of
turns; **plug-vs-invest**: on >= 0.3 of turns BEST's line and GREEDY's line (on BEST's board) differ in how many
installs plug a socket an INNER drone faces and how many invest a GUN elsewhere (in brackets: also counting a SHIELD
placed ahead on a socket no INNER drone faces).

New config flags: `gun_fires_all` (L1), `lane_count` / `lane_shift_every` / `lane_shift` (L3: each wave draws its
sectors from the lanes; every `lane_shift_every` waves `lane_shift` lanes swap for sectors outside them; a wave larger
than the lanes doubles drones up on lanes). New solver measures: `share_turns_gun_invest_best`,
`share_turns_plug_invest_differs` (+ `_pre_`), `guns_standing_by_turn_best` (the guns-everywhere watch).

### Shipped (200 seeds, beam 6)

| measure | target | result |
|---|---|---|
| GREEDY win | >= 0.95 | **1.00** (HP lost 2.50) |
| RANDOM win | 0.60-0.85 | **0.67** at 72 HP (0.58 at 70, 0.80 at 76) |
| BEST beats GREEDY | >= 2 HP | **2.48** (BEST loses 0.03, max 5) |
| GUN / SHIELD share of installs | 0.3-0.7 each | **0.60 / 0.40** |
| gun-invest | >= 0.3 of turns | **0.48** |
| plug-vs-invest differs | >= 0.3 of turns | **0.31** (0.37 with pre-placed shields) |
| guns standing at turn 3 / 6 (BEST) | not "everywhere by turn 3" | 1.8 / 4.6 (of 6 sockets) |
| fight length | - | 9 turns |

Shipped: start_hp 72, hand 4, energy 2, deck 4 GUN + 4 SHIELD at 1 energy, GUN 1 HP, SHIELD 2 HP, gun damage 1,
`gun_fires_all` true, drone 2 HP, hit 1, empty socket costs 5, drones consumed, 8 waves of 4, lanes 4 shifting 1 per
wave, straight steps.

### Tries (L1 = gun_fires_all; lanes / every / shift = lane_count / lane_shift_every / lane_shift)

| try | overrides | seeds/beam | GREEDY win / lost | RANDOM lost (0.60-0.85 at HP) | BEST lost | BEST beats GREEDY | GUN share | gun-invest | plug-vs-invest differs (with pre-shield) | guns standing t3 / t6 | short of defends |
|---|---|---|---|---|---|---|---|---|---|---|---|
| s_base | PROTO2 shipped | 60/4 | 1.00 / 4.80 | 30.4 (34-37) | 2.55 | 2.25 | 0.42 | 0.30 | 0.10 | 1.6 / 1.1 | 0.38 |
| L1 | L1 | 60/4 | 1.00 / 2.30 | 27.8 (31-34) | 0.55 | 1.75 | 0.56 | 0.41 | 0.19 | 1.5 / 3.6 | 0.20 |
| L2 | gun_damage=2 drone_hp=3 | 60/4 | 1.00 / 4.80 | 30.4 (34-37) | 2.55 | 2.25 | 0.42 | 0.30 | 0.10 | 1.6 / 1.1 | 0.38 |
| L1L2 | L1 gun_damage=2 drone_hp=3 | 60/4 | 1.00 / 2.30 | 27.8 (31-34) | 0.60 | 1.70 | 0.57 | 0.41 | 0.21 | 1.5 / 3.7 | 0.20 |
| L3a | lanes=3 every=2 | 60/4 | 1.00 / 0.00 | 24.7 (28-31) | 0.00 | 0.00 | 0.39 | 0.45 | 0.29 | 1.3 / 0.9 | 0.06 |
| L3b | lanes=4 every=2 | 60/4 | 1.00 / 3.80 | 34.0 (37-43) | 2.70 | 1.10 | 0.42 | 0.32 | 0.04 | 1.5 / 0.4 | 0.38 |
| L1L3a | L1 lanes=3 every=2 | 60/4 | 1.00 / 0.05 | 22.4 (25-31) | 0.00 | 0.05 | 0.58 | 0.49 | 0.34 | 1.4 / 3.9 | 0.06 |
| L1L3b | L1 lanes=4 every=2 | 60/4 | 1.00 / 0.60 | 29.9 (34-40) | 0.10 | 0.50 | 0.63 | 0.39 | 0.26 | 1.5 / 4.3 | 0.14 |
| L1L3c | L1 lanes=4 every=1 | 60/4 | 1.00 / 1.65 | 28.9 (31-37) | 0.15 | 1.50 | 0.59 | 0.39 | 0.25 | 1.5 / 3.8 | 0.17 |
| L1L3d | L1 lanes=3 every=1 | 60/4 | 1.00 / 0.00 | 19.4 (22-25) | 0.00 | 0.00 | 0.56 | 0.69 | 0.36 | 2.1 / 4.3 | 0.03 |
| L1w5 | L1 wave_size=5 | 60/4 | 1.00 / 7.95 | 39.6 (43-49) | 5.55 | 2.40 | 0.59 | 0.26 | 0.14 | 1.5 / 3.5 | 0.42 |
| L1st | L1 drone_steps=-1,0,1 | 60/4 | 1.00 / 5.05 | 32.2 (34-40) | 1.55 | 3.50 | 0.56 | 0.27 | 0.16 | 1.3 / 2.9 | 0.29 |
| h_a | L1 lanes=4 every=1 wave_count=7 | 60/4 | 1.00 / 1.50 | 34.5 (37-43) | 0.10 | 1.40 | 0.59 | 0.44 | 0.28 | 1.5 / 4.0 | 0.17 |
| h_b | L1 lanes=4 every=1 wave_size=5 | 60/4 | 1.00 / 3.60 | 41.4 (46-52) | 1.55 | 2.05 | 0.56 | 0.34 | 0.18 | 1.4 / 3.6 | 0.27 |
| h_c | L1 lanes=3 every=1 wave_size=4 | 60/4 | 1.00 / 0.30 | 32.7 (37-40) | 0.00 | 0.30 | 0.57 | 0.70 | 0.33 | 2.2 / 4.4 | 0.03 |
| h_d | L1 lanes=3 every=2 wave_size=5 | 60/4 | 1.00 / 1.30 | 47.0 (52-61) | 0.60 | 0.70 | 0.58 | 0.56 | 0.31 | 1.9 / 3.8 | 0.08 |
| h_e | L1 lanes=4 every=2 wave_size=5 | 60/4 | 1.00 / 1.35 | 45.4 (49-55) | 0.65 | 0.70 | 0.61 | 0.39 | 0.21 | 1.5 / 4.1 | 0.17 |
| h_f | L1 wave_count=8 | 60/4 | 1.00 / 2.30 | 37.5 (40-46) | 0.55 | 1.75 | 0.57 | 0.45 | 0.25 | 1.5 / 3.8 | 0.14 |
| h_g | L1 lanes=4 every=1 shift=2 | 60/4 | 1.00 / 3.25 | 27.4 (31-34) | 0.95 | 2.30 | 0.51 | 0.40 | 0.22 | 1.5 / 3.6 | 0.20 |
| h_h | L1 lanes=4 every=1 shift=2 wave_size=5 | 60/4 | 1.00 / 6.05 | 39.5 (43-49) | 3.15 | 2.90 | 0.51 | 0.34 | 0.14 | 1.5 / 3.2 | 0.34 |
| h_i | L1 lanes=5 every=1 wave_size=5 | 60/4 | 1.00 / 8.50 | 39.9 (43-49) | 5.45 | 3.05 | 0.58 | 0.26 | 0.14 | 1.5 / 3.5 | 0.39 |
| h_j | L1 lanes=4 every=1 wave_size=6 | 60/4 | 1.00 / 7.60 | 54.2 (61-67) | 3.70 | 3.90 | 0.54 | 0.37 | 0.17 | 1.5 / 3.7 | 0.30 |
| h_k | L1 lanes=3 every=1 wave_size=5 | 60/4 | 1.00 / 1.40 | 45.0 (49-55) | 0.10 | 1.30 | 0.55 | 0.72 | 0.30 | 2.3 / 4.3 | 0.03 |
| h_l | L1 lanes=4 every=1 shift=2 wave_size=6 | 60/4 | 1.00 / 11.45 | 52.5 (55-64) | 6.15 | 5.30 | 0.48 | 0.35 | 0.20 | 1.6 / 3.3 | 0.38 |
| i_a | L1 lanes=4 every=1 shift=2 breach_cost=2 | 60/4 | 1.00 / 2.17 | 18.3 (21-23) | 0.53 | 1.63 | 0.51 | 0.41 | 0.20 | 1.5 / 3.5 | 0.20 |
| i_b | L1 lanes=4 every=1 shift=2 hand_size=4 | 60/4 | 1.00 / 2.90 | 28.2 (31-34) | 0.70 | 2.20 | 0.57 | 0.46 | 0.24 | 1.8 / 4.3 | 0.10 |
| i_c | L1 lanes=4 every=1 shift=2 wave_size=5 breach_cost=2 | 60/4 | 1.00 / 4.03 | 26.4 (29-33) | 2.03 | 2.00 | 0.51 | 0.34 | 0.14 | 1.5 / 3.2 | 0.34 |
| i_d | L1 lanes=4 every=1 wave_size=5 breach_cost=2 | 60/4 | 1.00 / 2.40 | 27.6 (31-35) | 1.07 | 1.33 | 0.56 | 0.35 | 0.18 | 1.4 / 3.6 | 0.27 |
| i_e | L1 lanes=4 every=1 wave_size=5 hand_size=4 | 60/4 | 1.00 / 2.30 | 40.9 (46-52) | 0.55 | 1.75 | 0.61 | 0.39 | 0.23 | 1.7 / 4.3 | 0.08 |
| i_f | L1 lanes=4 every=2 shift=2 wave_size=5 | 60/4 | 1.00 / 2.65 | 40.9 (46-49) | 1.00 | 1.65 | 0.58 | 0.39 | 0.18 | 1.5 / 4.1 | 0.20 |
| i_g | L1 lanes=4 every=1 shift=2 wave_size=6 energy_per_turn=3 | 60/4 | 1.00 / 0.60 | 37.0 (40-49) | 0.25 | 0.35 | 0.52 | 0.70 | 0.38 | 2.5 / 5.0 | 0.08 |
| i_h | L1 breach_cost=2 wave_size=5 | 60/4 | 1.00 / 5.30 | 26.4 (29-33) | 3.63 | 1.67 | 0.59 | 0.26 | 0.15 | 1.5 / 3.6 | 0.37 |
| i_i | L1 lanes=4 every=1 shift=2 wave_size=5 hand_size=4 | 60/4 | 1.00 / 4.55 | 39.1 (43-46) | 2.05 | 2.50 | 0.53 | 0.37 | 0.18 | 1.7 / 3.8 | 0.17 |
| i_j | L1 lanes=4 every=1 shift=2 deck.gun=5 deck.shield=3 | 60/4 | 1.00 / 3.10 | 26.7 (28-34) | 1.05 | 2.05 | 0.63 | 0.46 | 0.24 | 1.8 / 4.1 | 0.29 |
| i_k | L1 lanes=4 every=1 shift=2 wave_size=5 deck.gun=5 deck.shield=3 | 60/4 | 1.00 / 5.55 | 38.5 (40-49) | 3.00 | 2.55 | 0.63 | 0.37 | 0.17 | 1.8 / 3.9 | 0.42 |
| i_l | L1 lanes=3 every=1 shift=2 wave_size=4 | 60/4 | 1.00 / 0.70 | 29.9 (34-40) | 0.15 | 0.55 | 0.55 | 0.68 | 0.28 | 2.4 / 4.6 | 0.04 |
| j_a | L1 lanes=4 every=1 shift=2 | 60/4 | 1.00 / 3.25 | 27.4 (31-34) | 0.95 | 2.30 | 0.51 | 0.40 | 0.22 (0.23) | 1.5 / 3.6 | 0.20 |
| j_b | L1 lanes=4 every=1 shift=2 hand_size=4 deck.gun=5 deck.shield=3 | 60/4 | 1.00 / 2.95 | 28.1 (31-34) | 0.85 | 2.10 | 0.65 | 0.48 | 0.21 (0.23) | 1.9 / 4.6 | 0.19 |
| j_c | L1 lanes=4 every=1 shift=2 wave_count=7 | 60/4 | 1.00 / 3.30 | 32.2 (34-40) | 1.10 | 2.20 | 0.55 | 0.43 | 0.22 (0.23) | 1.5 / 3.7 | 0.21 |
| j_d | L1 lanes=4 every=1 shift=2 hand_size=4 wave_count=7 | 60/4 | 1.00 / 3.05 | 30.6 (34-40) | 1.00 | 2.05 | 0.58 | 0.51 | 0.25 (0.26) | 1.8 / 4.2 | 0.11 |
| j_e | L1 lanes=5 every=1 shift=2 wave_size=5 | 60/4 | 1.00 / 7.40 | 39.5 (40-49) | 4.40 | 3.00 | 0.53 | 0.36 | 0.14 (0.16) | 1.3 / 3.5 | 0.31 |
| j_f | L1 lanes=4 every=1 shift=3 | 60/4 | 1.00 / 2.40 | 27.9 (31-37) | 0.80 | 1.60 | 0.50 | 0.52 | 0.18 (0.20) | 1.4 / 3.5 | 0.21 |
| j_h | L1 lanes=4 every=1 shift=2 breach_cost=4 | 60/4 | 1.00 / 4.33 | 36.5 (41-45) | 1.33 | 3.00 | 0.52 | 0.43 | 0.24 (0.25) | 1.5 / 3.6 | 0.20 |
| j_i | L1 lanes=4 every=1 shift=2 hand_size=4 breach_cost=4 | 60/4 | 1.00 / 3.87 | 37.6 (41-45) | 0.93 | 2.93 | 0.57 | 0.45 | 0.20 (0.21) | 1.8 / 4.2 | 0.10 |
| j_j | L1 lanes=5 every=1 shift=2 wave_size=4 | 60/4 | 1.00 / 2.75 | 26.4 (28-34) | 0.60 | 2.15 | 0.54 | 0.42 | 0.19 (0.20) | 1.5 / 3.7 | 0.19 |
| j_k | L1 lanes=4 every=1 shift=2 hand_size=4 deck.gun=6 deck.shield=4 | 60/4 | 1.00 / 2.85 | 27.6 (31-34) | 1.10 | 1.75 | 0.65 | 0.47 | 0.21 (0.22) | 1.9 / 4.7 | 0.20 |
| j_l | L1 lanes=4 every=1 shift=2 hand_size=5 | 60/4 | 1.00 / 2.85 | 26.8 (31-34) | 0.70 | 2.15 | 0.59 | 0.48 | 0.27 (0.28) | 1.9 / 4.7 | 0.06 |
| j_m | L1 lanes=4 every=1 shift=1 hand_size=4 | 60/4 | 1.00 / 1.35 | 30.3 (31-37) | 0.00 | 1.35 | 0.63 | 0.43 | 0.29 (0.33) | 1.8 / 4.6 | 0.06 |
| k_a | L1 lanes=4 every=1 shift=1 hand_size=4 breach_cost=4 | 60/4 | 1.00 / 1.80 | 40.4 (41-49) | 0.00 | 1.80 | 0.63 | 0.44 | 0.27 (0.33) | 1.8 / 4.7 | 0.06 |
| k_b | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=7 | 60/4 | 1.00 / 1.25 | 33.0 (37-43) | 0.05 | 1.20 | 0.60 | 0.43 | 0.29 (0.35) | 1.8 / 4.5 | 0.07 |
| k_c | L1 lanes=4 every=1 shift=1 hand_size=4 breach_cost=4 wave_count=7 | 60/4 | 1.00 / 1.67 | 44.0 (49-57) | 0.07 | 1.60 | 0.62 | 0.44 | 0.29 (0.35) | 1.8 / 4.6 | 0.07 |
| k_d | L1 lanes=4 every=1 shift=1 hand_size=4 wave_size=5 | 60/4 | 1.00 / 2.30 | 40.9 (46-52) | 0.55 | 1.75 | 0.61 | 0.39 | 0.23 (0.28) | 1.7 / 4.3 | 0.08 |
| k_e | L1 lanes=4 every=1 shift=1 hand_size=5 breach_cost=4 | 60/4 | 1.00 / 1.80 | 38.9 (41-49) | 0.00 | 1.80 | 0.67 | 0.42 | 0.27 (0.31) | 1.9 / 4.9 | 0.02 |
| k_f | L1 lanes=4 every=1 shift=1 hand_size=4 breach_cost=5 | 60/4 | 1.00 / 2.25 | 50.5 (51-61) | 0.00 | 2.25 | 0.65 | 0.43 | 0.28 (0.33) | 1.8 / 4.7 | 0.07 |
| k_g | L1 lanes=4 every=1 shift=1 hand_size=4 wave_size=5 breach_cost=4 | 60/4 | 1.00 / 3.07 | 54.5 (61-69) | 0.80 | 2.27 | 0.61 | 0.40 | 0.22 (0.27) | 1.7 / 4.3 | 0.08 |
| k_h | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=8 | 60/4 | 1.00 / 1.40 | 37.1 (40-49) | 0.05 | 1.35 | 0.62 | 0.47 | 0.31 (0.36) | 1.8 / 4.8 | 0.04 |
| k_i | L1 lanes=4 every=1 shift=1 breach_cost=4 | 60/4 | 1.00 / 2.20 | 38.5 (41-49) | 0.20 | 2.00 | 0.57 | 0.39 | 0.25 (0.29) | 1.5 / 3.8 | 0.17 |
| k_j | L1 lanes=4 every=1 shift=1 hand_size=4 deck.gun=5 deck.shield=5 breach_cost=4 | 60/4 | 1.00 / 1.80 | 39.3 (41-49) | 0.13 | 1.67 | 0.64 | 0.40 | 0.28 (0.30) | 1.7 / 4.3 | 0.09 |
| m_a | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=8 breach_cost=4 | 60/4 | 1.00 / 1.87 | 49.5 (53-65) | 0.13 | 1.73 | 0.62 | 0.48 | 0.32 (0.37) | 1.8 / 4.7 | 0.04 |
| m_b | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=8 breach_cost=5 | 60/4 | 1.00 / 2.33 | 61.9 (66-81) | 0.17 | 2.17 | 0.62 | 0.48 | 0.30 (0.36) | 1.8 / 4.8 | 0.04 |
| m_c | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=7 breach_cost=5 | 60/4 | 1.00 / 2.08 | 55.0 (61-71) | 0.08 | 2.00 | 0.62 | 0.43 | 0.28 (0.34) | 1.8 / 4.4 | 0.07 |
| m_d | L1 lanes=4 every=1 shift=1 wave_count=8 breach_cost=4 | 60/4 | 1.00 / 1.80 | 50.0 (57-65) | 0.27 | 1.53 | 0.58 | 0.46 | 0.31 (0.36) | 1.6 / 4.1 | 0.13 |
| m_e | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=8 breach_cost=4 deck.gun=5 deck.shield=5 | 60/4 | 1.00 / 1.67 | 49.9 (53-65) | 0.13 | 1.53 | 0.62 | 0.47 | 0.28 (0.35) | 1.8 / 4.6 | 0.06 |
| F_mb | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=8 breach_cost=5 | 200/6 | 1.00 / 2.50 | 63.5 (71-81) | 0.03 | 2.48 | 0.60 | 0.48 | 0.31 (0.37) | 1.8 / 4.6 | 0.05 |
| F_ma | L1 lanes=4 every=1 shift=1 hand_size=4 wave_count=8 breach_cost=4 | 200/6 | 1.00 / 2.00 | 50.8 (57-65) | 0.00 | 2.00 | 0.60 | 0.48 | 0.30 (0.36) | 1.8 / 4.6 | 0.05 |
| F_kf | L1 lanes=4 every=1 shift=1 hand_size=4 breach_cost=5 | 200/6 | 1.00 / 2.68 | 50.4 (51-61) | 0.08 | 2.60 | 0.63 | 0.43 | 0.27 (0.31) | 1.8 / 4.5 | 0.07 |
| F_base | PROTO2 shipped | 200/6 | 1.00 / 4.46 | 31.6 (34-37) | 2.06 | 2.40 | 0.42 | 0.33 | 0.10 (0.11) | 1.5 / 1.2 | 0.34 |
| SHIP | **PROTO2b shipped** | 200/6 | 1.00 / 2.50 | 63.5 (71-81) | 0.03 | 2.48 | 0.60 | 0.48 | 0.31 (0.37) | 1.8 / 4.6 | 0.05 |

### What the tries say
- **L2 is a no-op:** gun damage 2 vs drone HP 3 kills in the same two shots as 1 vs 2 (OUTER, then INNER); every number
  matched to the digit (L2 = s_base, L1L2 = L1). Dropped.
- **L1 alone** makes guns pay (invest 0.41, GUN share 0.56) but the fight gets easier and GREEDY, which plugs first and
  invests with spare energy, gets close to BEST (gap 1.75, differs 0.19).
- **Lanes alone:** 3 lanes solve the fight (RANDOM wins 0.95 at 36 HP), 4 lanes change little. With L1, 3 lanes push
  invest to 0.5-0.7 and differs to 0.30-0.36 but BEST and GREEDY both lose ~0 (no gap: guns everywhere by turn 4).
- **The trade and the gap pull against each other:** more pressure (waves of 5-6, doubled lanes) raises the gap but
  makes BEST plug too (differs 0.14-0.20); less pressure raises differs and kills the gap. Lanes that shift **one**
  sector a wave (a placed gun keeps paying for several waves) plus a **hand of 4** (a gun and a shield to choose from
  more often) gave differs ~0.3 at low gap; **8 waves** and an empty socket costing **5** then put the gap over 2 HP
  without changing who wins (breach cost scales the gap, not the choices). F_mb = shipped; F_ma (breach 4) sits at the
  edge (gap 2.00, differs 0.30).
- **Watch:** BEST holds 4-5 guns from turn 6; each wave still opens one new lane that needs a plug or a gun placed a turn
  ahead, so the fight is not solved by turn 3, but late turns are quieter than early ones.

### No-words read (24 boards, every word hidden, Batch)
Same four questions as PROTO2 plus (e): which drones carry the "next" ring. The prompt says a GUN shoots every drone in
its sector and that a slice's dots are its HP after this END TURN. Haiku only: the tool's cost estimate for Sonnet
($1.00 before any spend) would break the brief's $1 cap.

| run | model | a gun damage | b hit | c sockets after | d HP lost | e next ring | all | cost |
|---|---|---|---|---|---|---|---|---|
| qh (red hollow dot for HP the hit takes) | haiku | 100 % | 89 % (85/96) | 83 % (120/144) | 100 % | 96 % (23/24) | 92 % | $0.225 |
| **qh2 (shipped: dots = HP after END TURN, square gun hub)** | haiku | 97 % (186/192) | 100 % (96/96) | 94 % (136/144) | 100 % | 100 % (24/24) | **97 %** | $0.245 |

qh's misses were almost all one reading: a full SHIELD taking a hit (one white dot + one red hollow dot) read as
"breaks", and a slice with a red cross read as standing. Showing the dots as HP after END TURN fixed every hit answer.
Left in qh2: haiku counts a GUN's HP as 2-5 on six boards (it counts the barrel and hub as dots) and twice reads a
damaged SHIELD as 2.

## PROTO2d (2026-11-04): fight 2, and the player-side levers

Designer: "design a more complex fight to run through the slice design. Then consider design levers such as having a
round limit lifetime to each placed turret." Fight 1 (`fight_easy.tres`) is unchanged (the same waves and numbers:
GREEDY 2.50 / RANDOM 63.5 at beam 0, 200 seeds, digit for digit). Fight 2 is `fight_hard.tres`.

New config (both fights): `drone_types` {kind: {hp, hit}} + `wave_mix` {kind: count per wave} + `mix_first_wave` (other
drone kinds; a fight without a mix rolls its waves exactly as before), `slice_life` {gun, shield} (LIFE: END TURNs a
slice lasts, 0 = forever; expiry after the hits), `replace_allowed` (false = LOCK: cards only into empty sockets),
`slice_holds_card` (HOLD: a slice keeps its card out of the deck until it leaves). Solver: `--fight=`, `--set=life.gun=N`,
`mix.heavy=N`, `type.heavy=hp,hit`, the two flags. New measures: **nontrivial** (share of BEST's turns where playing cards
beats doing nothing by 1+ and at most half the lines are within 1 of the best; and the same over each fight's **last 3**
turns), **short of cover** (at turn start, with nothing installed, the sockets whose hit costs HP or breaks the slice there
outnumber the cards the hand can afford; "short-any" counts only empty-socket hits, "short-shield" compares with the
SHIELDs in hand), and the **HP window** (start HPs at which GREEDY wins 0.60-0.85, RANDOM <= 0.20 and BEST >= 0.95; HP is
out of the solver's reach so one run gives every start HP). Sweeps ran sharded (50 seeds a process).

### Shipped fight 2 (200 seeds, beam 6)
Waves of 5 on 4 lanes (one lane doubled), one heavy drone (3 HP) per wave from wave 2, LIFE 3 on both slices, HP 38;
everything else as fight 1.

| measure (brief target) | result |
|---|---|
| GREEDY win (0.6-0.85) | **0.71** at 38 HP (window 36-40); loses 30.5 on average |
| RANDOM win (<= 0.2) | **0.00** (loses 108.7) |
| BEST win (>= 0.95) | **0.99** (loses 16.0) |
| BEST beats GREEDY (>= 5 HP) | **14.5** |
| plug-vs-invest differs (>= 0.4) | **0.04** (miss, see below) |
| short of defends (>= 0.4) | **0.30** empty-socket hits > cards; **0.42** > SHIELDs in hand; **0.67** short of cover |
| non-trivial choice (>= 0.7, incl. last 3) | **1.00**, last 3 turns **1.00** (fight 1: 0.76 / 0.40) |
| GUN / SHIELD share (0.3-0.7 each) | **0.58 / 0.42** |
| guns standing turn 3 / 6 (BEST) | 1.8 / 1.2 (fight 1: 1.8 / 4.6) |

### Lever comparison (40 seeds, beam 4; HP window as defined above, "none" = no start HP meets all three)
B1 = fight 2 without LIFE (wave_size 5, heavy 1 from wave 2). E = fight 1. Fight 1 at its own 72 HP: every lever row
keeps GREEDY at 1.00; RANDOM 0.78 (base), 0.60 (LIFE 3), 0.60 (LIFE 4), 0.65 (LIFE gun 4 only), 0.20 (LIFE 2),
0.82 (COST), 0.72 (HOLD), 1.00 (LOCK). Rows a_ predate the short-of-cover measure ("-").

| try | overrides | seeds/beam | HP window | HP | win best / greedy / random | lost best/greedy/random | gap | differs | short-any (short-shield) | GUN share | nontrivial / last 3 | invest | guns t3 / t6 | short-cover |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a_br1 | type.brute=2,2 mix.brute=1 mix_first_wave=1 | 40/4 | none | 6 | 1.00 / 0.88 / 0.00 | 0/3.00/81.62 | 2.88 | 0.30 | 0.00 (0.07) | 0.59 | 0.74 / 0.41 | 0.43 | 1.7 / 4.5 | - |
| a_easy |  | 40/4 | none | 1 | 0.97 / 0.55 / 0.00 | 0/2.62/60.62 | 2.50 | 0.29 | 0.00 (0.04) | 0.62 | 0.76 / 0.40 | 0.47 | 1.8 / 4.7 | - |
| a_hv1 | type.heavy=3,1 mix.heavy=1 mix_first_wave=1 | 40/4 | none | 6 | 0.90 / 0.80 / 0.00 | 2/5.00/71.00 | 3.50 | 0.15 | 0.03 (0.10) | 0.68 | 0.96 / 0.91 | 0.36 | 1.7 / 3.2 | - |
| a_hv2 | type.heavy=3,1 mix.heavy=2 mix_first_wave=1 | 40/4 | 21-25 | 23 | 1.00 / 0.80 / 0.00 | 6/16.38/73.88 | 10.38 | 0.05 | 0.12 (0.25) | 0.64 | 0.99 / 0.98 | 0.23 | 1.7 / 1.9 | - |
| a_sh2 | lane_shift=2 wave_size=5 | 40/4 | 6-10 | 8 | 0.97 / 0.60 / 0.00 | 3/7.12/91.50 | 3.88 | 0.24 | 0.06 (0.12) | 0.57 | 0.84 / 0.54 | 0.46 | 1.8 / 3.8 | - |
| a_w5 | wave_size=5 | 40/4 | none | 6 | 0.97 / 0.88 / 0.00 | 1/3.75/95.00 | 3.00 | 0.29 | 0.02 (0.07) | 0.60 | 0.78 / 0.43 | 0.42 | 1.8 / 4.5 | - |
| a_w5hv1 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 | 40/4 | 11-15 | 13 | 0.95 / 0.78 / 0.00 | 3/7.00/99.00 | 4.00 | 0.16 | 0.06 (0.14) | 0.64 | 0.96 / 0.89 | 0.35 | 1.8 / 2.8 | - |
| a_w6 | wave_size=6 | 40/4 | none | 6 | 0.90 / 0.80 / 0.00 | 2/5.25/124.25 | 3.50 | 0.27 | 0.03 (0.09) | 0.54 | 0.77 / 0.39 | 0.44 | 1.9 / 4.2 | - |
| b_B0_L2 | life.gun=2 life.shield=2 wave_size=5 | 40/4 | 51-55 | 53 | 1.00 / 0.78 / 0.00 | 33/48.12/118.62 | 15.38 | 0.02 | 0.59 (0.64) | 0.52 | 1.00 / 1.00 | 0.12 | 0.0 / 1.1 | 0.71 |
| b_B0_L3 | life.gun=3 life.shield=3 wave_size=5 | 40/4 | 21-30 | 25 | 0.95 / 0.68 / 0.00 | 11/18.88/107.38 | 7.62 | 0.04 | 0.23 (0.34) | 0.65 | 1.00 / 0.99 | 0.22 | 1.8 / 1.7 | 0.40 |
| b_B1 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 | 40/4 | 11-15 | 13 | 0.95 / 0.78 / 0.00 | 3/7.00/99.00 | 4.00 | 0.16 | 0.06 (0.14) | 0.64 | 0.96 / 0.89 | 0.35 | 1.8 / 2.8 | 0.32 |
| b_B1_COST | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 cost.gun=2 energy_per_turn=3 | 40/4 | 16-25 | 20 | 1.00 / 0.62 / 0.00 | 4/14.00/98.38 | 10.25 | 0.13 | 0.07 (0.20) | 0.36 | 0.99 / 0.97 | 0.25 | 1.0 / 1.7 | 0.45 |
| b_B1_E2 | wave_size=6 lane_count=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 | 40/4 | 36-40 | 38 | 0.95 / 0.85 / 0.00 | 20/26.12/128.38 | 6.50 | 0.07 | 0.38 (0.45) | 0.62 | 0.99 / 0.97 | 0.19 | 1.8 / 2.8 | 0.69 |
| b_B1_HOLD | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 slice_holds_card=1 | 40/4 | 11-15 | 13 | 0.95 / 0.80 / 0.00 | 4/7.25/99.00 | 3.62 | 0.15 | 0.07 (0.11) | 0.55 | 0.97 / 0.95 | 0.25 | 1.8 / 2.5 | 0.39 |
| b_B1_L2 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=2 life.shield=2 | 40/4 | 51-55 | 53 | 1.00 / 0.60 / 0.00 | 36/50.62/118.75 | 14.62 | 0.02 | 0.66 (0.72) | 0.54 | 1.00 / 1.00 | 0.12 | 0.0 / 0.8 | 0.76 |
| b_B1_L3 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=3 life.shield=3 | 40/4 | 36-40 | 38 | 0.97 / 0.72 / 0.00 | 18/29.75/108.00 | 12.00 | 0.04 | 0.33 (0.45) | 0.59 | 1.00 / 1.00 | 0.16 | 1.8 / 1.2 | 0.69 |
| b_B1_L4 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=4 life.shield=4 | 40/4 | 26-30 | 28 | 0.97 / 0.72 / 0.00 | 10/17.62/103.62 | 8.12 | 0.06 | 0.17 (0.31) | 0.64 | 0.99 / 0.97 | 0.25 | 1.8 / 2.2 | 0.53 |
| b_B1_LOCK | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 replace_allowed=0 | 40/4 | 11-15 | 13 | 0.95 / 0.75 / 0.03 | 3/7.88/38.00 | 5.00 | 0.05 | 0.04 (0.15) | 0.68 | 0.86 / 0.62 | 0.31 | 1.8 / 3.0 | 0.36 |
| b_B1_Lg2s3 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=2 life.shield=3 | 40/4 | 51-55 | 53 | 1.00 / 0.80 / 0.00 | 33/47.62/114.00 | 14.88 | 0.03 | 0.61 (0.68) | 0.52 | 1.00 / 1.00 | 0.14 | 0.0 / 0.7 | 0.76 |
| b_B1_Lg3 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=3 | 40/4 | 36-40 | 38 | 0.97 / 0.75 / 0.00 | 15/28.75/105.75 | 13.88 | 0.03 | 0.28 (0.42) | 0.57 | 1.00 / 1.00 | 0.16 | 1.8 / 1.3 | 0.67 |
| b_E_COST | cost.gun=2 energy_per_turn=3 | 40/4 | none | 1 | 0.97 / 0.50 / 0.00 | 0/2.62/62.25 | 2.50 | 0.32 | 0.00 (0.05) | 0.46 | 0.83 / 0.61 | 0.44 | 1.0 / 3.3 | 0.09 |
| b_E_HOLD | slice_holds_card=1 | 40/4 | none | 1 | 1.00 / 0.57 / 0.00 | 0/2.38/63.88 | 2.38 | 0.30 | 0.00 (0.03) | 0.48 | 0.69 / 0.38 | 0.30 | 1.8 / 3.5 | 0.03 |
| b_E_L2 | life.gun=2 life.shield=2 | 40/4 | 41-45 | 43 | 1.00 / 0.82 / 0.00 | 21/38.38/82.00 | 17.50 | 0.00 | 0.43 (0.53) | 0.55 | 1.00 / 1.00 | 0.11 | 0.0 / 1.4 | 0.63 |
| b_E_L3 | life.gun=3 life.shield=3 | 40/4 | 11-20 | 15 | 0.95 / 0.65 / 0.00 | 5/11.75/72.88 | 7.12 | 0.06 | 0.09 (0.21) | 0.70 | 0.99 / 0.97 | 0.26 | 1.8 / 2.1 | 0.28 |
| b_E_L4 | life.gun=4 life.shield=4 | 40/4 | 6-10 | 8 | 0.97 / 0.78 / 0.00 | 1/5.12/67.12 | 4.38 | 0.21 | 0.02 (0.08) | 0.76 | 0.93 / 0.82 | 0.42 | 1.8 / 3.6 | 0.05 |
| b_E_LOCK | replace_allowed=0 | 40/4 | none | 6 | 1.00 / 0.90 / 0.23 | 0/2.88/13.50 | 2.88 | 0.06 | 0.00 (0.05) | 0.83 | 0.62 / 0.12 | 0.25 | 1.8 / 4.6 | 0.04 |
| c_1 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=4 | 40/4 | 26-30 | 28 | 0.97 / 0.72 / 0.00 | 8/17.62/102.75 | 9.38 | 0.05 | 0.15 (0.28) | 0.64 | 0.99 / 0.98 | 0.24 | 1.8 / 2.2 | 0.52 |
| c_2 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=4 life.shield=4 lane_shift_every=2 | 40/4 | 16-20 | 18 | 0.97 / 0.78 / 0.00 | 2/12.62/106.50 | 10.12 | 0.14 | 0.05 (0.16) | 0.76 | 0.98 / 0.98 | 0.26 | 1.8 / 2.9 | 0.33 |
| c_3 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 lane_shift_every=2 | 40/4 | 1-15 | 8 | 0.97 / 0.78 / 0.00 | 0/4.50/101.00 | 4.12 | 0.17 | 0.01 (0.06) | 0.72 | 0.94 / 0.89 | 0.39 | 1.8 / 3.5 | 0.14 |
| c_4 | wave_size=6 lane_shift_every=2 | 40/4 | none | 1 | 0.93 / 0.82 / 0.00 | 0/2.00/129.88 | 1.62 | 0.29 | 0.01 (0.06) | 0.60 | 0.70 / 0.35 | 0.44 | 1.9 / 4.4 | 0.03 |
| c_5 | wave_size=6 lane_shift_every=2 life.gun=4 life.shield=4 | 40/4 | none | 11 | 0.90 / 0.70 / 0.00 | 3/10.25/138.50 | 7.38 | 0.19 | 0.05 (0.13) | 0.71 | 0.88 / 0.77 | 0.30 | 1.9 / 3.6 | 0.07 |
| c_6 | wave_size=6 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=4 life.shield=4 energy_per_turn=3 hand_size=5 | 40/4 | none | 1 | 1.00 / 1.00 / 0.00 | 0/0.00/103.00 | 0.00 | 0.46 | 0.00 (0.02) | 0.74 | 0.95 / 0.89 | 0.76 | 3.5 / 3.9 | 0.00 |
| c_7 | wave_size=5 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=4 life.shield=4 cost.gun=2 energy_per_turn=3 | 40/4 | 26-35 | 30 | 0.97 / 0.70 / 0.00 | 12/22.12/101.38 | 10.50 | 0.09 | 0.21 (0.34) | 0.36 | 1.00 / 1.00 | 0.19 | 1.0 / 1.1 | 0.57 |
| c_8 | life.gun=4 | 40/4 | 6-10 | 8 | 1.00 / 0.78 / 0.00 | 0/5.12/66.38 | 4.88 | 0.17 | 0.01 (0.08) | 0.79 | 0.91 / 0.76 | 0.45 | 1.8 / 3.6 | 0.04 |
| d_1 | wave_size=7 type.heavy=3,1 mix.heavy=1 mix_first_wave=1 life.gun=4 life.shield=4 energy_per_turn=3 hand_size=5 | 40/4 | none | 1 | 1.00 / 0.97 / 0.00 | 0/0.12/127.00 | 0.12 | 0.52 | 0.00 (0.01) | 0.72 | 0.95 / 0.93 | 0.75 | 3.9 / 3.7 | 0.00 |
| d_2 | wave_size=7 type.heavy=3,1 mix.heavy=2 mix_first_wave=1 life.gun=4 life.shield=4 energy_per_turn=3 hand_size=5 | 40/4 | 1-5 | 3 | 0.97 / 0.80 / 0.00 | 0/1.25/133.25 | 1.12 | 0.40 | 0.00 (0.03) | 0.68 | 0.97 / 0.99 | 0.69 | 4.0 / 3.0 | 0.07 |
| d_3 | wave_size=6 type.heavy=3,1 mix.heavy=2 mix_first_wave=1 life.gun=4 life.shield=4 energy_per_turn=3 hand_size=5 | 40/4 | none | 1 | 0.97 / 0.93 / 0.00 | 0/0.88/107.75 | 0.75 | 0.31 | 0.00 (0.07) | 0.70 | 0.99 / 1.00 | 0.67 | 3.6 / 3.0 | 0.07 |
| d_4 | wave_size=6 type.heavy=3,1 mix.heavy=2 mix_first_wave=1 life.gun=3 life.shield=3 energy_per_turn=3 hand_size=5 | 40/4 | none | 1 | 1.00 / 0.88 / 0.00 | 0/1.00/110.88 | 1.00 | 0.26 | 0.00 (0.06) | 0.72 | 0.98 / 0.98 | 0.66 | 3.7 / 2.5 | 0.11 |
| **F2 (shipped)** | fight_hard.tres | 200/6 | 36-40 | 38 | 0.99 / 0.71 / 0.00 | 16/30.50/108.67 | 14.50 | 0.04 | 0.30 (0.42) | 0.58 | 1.00 / 1.00 | 0.18 | 1.8 / 1.2 | 0.67 |

### What the tries say
- **Fight 2's enemy side.** Waves of 5-6 alone change little (GREEDY still wins 0.8-0.9 at 6 HP; a gun shoots both
  drones of a doubled lane). The **heavy drone** is the kind that matters: a gun can't kill it before it hits, so it
  breaks guns and needs a shield or a slice to spend; BEST faces a non-trivial choice on 0.96 of turns (a_hv1). A drone
  that hits for 2 (a_br1, "brute") barely changes anything (a gun kills it on OUTER) and is not used. Two heavies a wave
  (a_hv2) is the biggest planning gap without LIFE (10.4), but the plug-vs-invest trade falls to 0.05.
- **LIFE (the designer's lever) is the one that ends the idle late turns** on both fights: last-3 non-trivial 0.40 ->
  0.97-1.00, guns no longer pile up (turn 6: 4.6 -> 1.2-2.2), the planning gap grows (fight 2: 4.0 -> 8.1 / 12.0 / 14.6
  at N = 4 / 3 / 2) and short-of-defends rises (short-any 0.06 -> 0.17 / 0.33 / 0.66). N = 2 drowns the player (BEST
  loses 36 on fight 2; RANDOM wins 0.20 on fight 1 at 72 HP); **N = 3 is shipped on fight 2**; N = 4 is the gentler
  option. GUN and SHIELD differing (gun 3 / shield forever; gun 2 / shield 3) measured as the gun's N on both.
- **COST (gun 2 / shield 1, energy 3):** gap 10.3 and every turn non-trivial on fight 2, but GUN share drops to 0.36 and
  two prices are one more thing to read; the close second. On fight 1 it changes nothing (gap 2.5).
- **HOLD (a slice keeps its card):** no change on either fight (a deck of 8 never runs thin with 6 sockets).
- **LOCK (no replacing):** helps RANDOM most (fight 1 RANDOM wins 1.00: a beginner can no longer break a good board) and
  makes late turns idler (last 3: 0.12 on fight 1, 0.62 on fight 2). Rejected.
- **Energy 3 / hand 5 with more drones (d_1-d_4):** the plug-vs-invest measure finally rises (0.26-0.52) but no start
  HP separates GREEDY from BEST (gap 0-1): with 3 energy every hit can be covered. Rejected (and 10x slower to solve).
- **Plug-vs-invest differs stays far under 0.4 on every pressured config (0.02-0.17).** It needs slack: it reaches
  0.46-0.52 only at energy 3, where there is no gap. With 2 energy against 5 drones and a heavy, BEST and GREEDY plug
  the same number of hits; they differ in which socket and which slice (BEST beats GREEDY by 14.5 HP), not in the
  plug-vs-invest count. Not met; flagged for the designer.
- **Fight 1 with LIFE:** LIFE 3 or 4 keeps fight 1's measures (GREEDY 1.00, RANDOM 0.60 at 72 HP, 40 seeds, at the
  edge of 0.60-0.85) and ends its idle late turns (last 3: 0.40 -> 0.97 / 0.82). Not shipped on fight 1: the brief keeps
  fight 1 exactly as is, and RANDOM sits at the bottom edge; one config line (`slice_life`) if the designer wants it.

### No-words read, fight 2 (24 boards, every word hidden, Batch, `proto_slice_quiz.py --fight2`, $1.05 of the $1.5 cap)
The five PROTO2b questions plus (f) which drones are heavy and (g) which sockets' slices expire at this END TURN; the
prompt describes the heavy plate and the lifetime squares. Shots taken at HP 28 (before the 200-seed run set 38; HP is
not asked).

| model | a gun damage | b hit | c sockets after | d HP lost | e next ring | f heavy | g expires | all |
|---|---|---|---|---|---|---|---|---|
| haiku | 100 % | 88 % (63/72) | 73 % (105/144) | 67 % (16/24) | 71 % (17/24) | 92 % (22/24) | 62 % (15/24) | 84 % |
| sonnet | 100 % | 99 % (71/72) | 97 % (139/144) | 100 % | 88 % (21/24) | 100 % | 83 % (20/24) | 97 % |

The expiry mark is the weakest read (62 / 83 %), and it drags "sockets after" for haiku (an expiring slice is empty
after END TURN). Worst boards: shots 23, 01, 20. No second run: one more would break the cap.

## PROTO2e (2026-11-04): lifetime 1, buff cards, and new cards
Designer: "Lets drop lifetime to 1 (just the turn they are placed). Add another card that doubles the effect of slices in
a two wide slice (so 1/3rd). Add another card that adds 1 lifetime to half the tower (3 adjacent slices, or half pie).
Add another card that gives +1 HP to all slices. [...] Keep the slice types simple and basic, then have other cards that
buff them or alter them." Fight 1 is unchanged (no buffs in its deck: GREEDY 2.50 / RANDOM 63.5 at beam 0, 200 seeds,
digit for digit). Fight 2 (`fight_hard.tres`) keeps PROTO2d's enemy side.

New config (`proto_slice_config.gd`): `buff_area` {kind: N} (N adjacent sockets clockwise from the one picked; 0 = every
socket; -1 = no board target), `amp_mult` / `amp_plus`, `extend_life`, `harden_hp`, `charge_energy`, `draw_cards`; the
candidate slices take `slice_hp` / `slice_life` / `card_costs` like GUN and SHIELD. Solver: `--set=area.<kind>=N`, any
`deck.<kind>=n` (0 removes it). New measures: **dead hand** (at turn start no slice card the hand can afford and no buff
that can act: no slice stands and no CHARGE / DRAW), **no slice card** (the first half alone), **buff played** (share of
BEST's turns with a buff in its line), **buff over slice** (BEST plays a buff while a slice card it held stays unplayed),
and the play rate of every card (played / drawn; a DRAW's extra cards make rates above 1 possible).

Timing (the brief's default, kept): a buff acts at END TURN, first, on what stands in its sockets then, so the order of a
turn's cards never matters; AMP / HARDEN last this END TURN; EXTEND's lifetime stays with the slice. No other reading
was tried: this one has no order trap and every buff shows its result on the board before END TURN.

### Shipped fight 2 (200 seeds, beam 6, 4590 s on 5 processes)
Lifetime 1 on every slice; deck 18 = 4 GUN, 4 SHIELD, 2 REPEL, 2 AMP (x2, 2 sockets), 2 EXTEND (+1, 3 sockets),
2 HARDEN (+1 HP, all), 2 CHARGE (0 energy, +1 energy); hand 5, energy 3, HP 58 (the window's middle); waves of 5 on 4
lanes, a heavy from wave 2, 8 waves, empty socket 5.

| measure (brief guide) | result |
|---|---|
| BEST win (about 0.95+) | **0.95** at 58 HP (loses 38.0, max 70) |
| GREEDY win (clearly worse) | **0.80** at 58 HP (loses 47.6); BEST beats GREEDY by **9.6 HP**, by 2+ in 0.79 of fights |
| RANDOM win (rarely) | **0.00** (loses 141.9) |
| HP window (GREEDY 0.6-0.85, RANDOM <= 0.2, BEST >= 0.95) | 56-60 |
| BEST plays a buff (a good share, not every turn) | **0.67** of turns; a buff over a slice it held **0.18** |
| play rate per card (none always / never) | GUN 0.91, SHIELD 0.84, REPEL 0.72, EXTEND 0.58, AMP 0.56, CHARGE 0.55, HARDEN 0.33 |
| share of BEST's plays | GUN 0.29, SHIELD 0.27, REPEL 0.12, EXTEND 0.10, AMP 0.09, CHARGE 0.09, HARDEN 0.05 |
| dead hand (rare, not zero) | **0.001** (0.005 with no slice card) |
| non-trivial choice / last 3 turns | 0.91 / 0.79 |
| 2+ near-distinct lines | 0.63 |
| short of cover | 0.20 (short of shields 0.69) |
| fight length | 11.1 turns (REPEL holds drones back; 9 without it) |

### Lever comparison (20 seeds, beam 3; HP window as PROTO2d; "none" = no start HP meets all three)
Bases: rows a_ on the first PROTO2e try (lifetime 1, energy 2, hand 4, deck 4 GUN 4 SHIELD 1 AMP 1 EXTEND 1 HARDEN);
rows b_ and c_ list every override from that base; rows d_ on base B (= b2_base: energy 3, hand 5, 2 of each buff).
| try | overrides (on top of the round's base) | seeds/beam | HP window | HP | win best / greedy / random | lost best / greedy / random | non-trivial | dead hand | no slice card | buff played | buff over slice | short of cover | play rate per card (BEST) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a0 | (base) | 20/3 | none | 81 | 0.95/0.95/0.00 | 77.8/78.8/153.5 | 0.98 | 0.00 | 0.00 | 0.09 | 0.08 | 0.89 | amp:0.12 extend:0.10 gun:0.77 harden:0.05 shield:0.51 | 9.0 |
| a_e3 | energy_per_turn=3 | 20/3 | none | 46 | 0.95/0.95/0.00 | 41.0/43.2/138.0 | 0.98 | 0.00 | 0.00 | 0.31 | 0.06 | 0.68 | amp:0.49 extend:0.33 gun:0.94 harden:0.07 shield:0.83 | 9.0 |
| a_e3h5 | energy_per_turn=3 hand_size=5 | 20/3 | none | 36 | 0.70/0.55/0.00 | 35.5/37.5/132.5 | 0.99 | 0.00 | 0.00 | 0.21 | 0.14 | 0.73 | amp:0.32 extend:0.13 gun:0.90 harden:0.03 shield:0.62 | 9.0 |
| a_w4 | wave_size=4 | 20/3 | none | 76 | 0.65/0.65/0.00 | 76.8/76.8/121.8 | 0.99 | 0.00 | 0.00 | 0.12 | 0.10 | 0.89 | amp:0.16 extend:0.14 gun:0.89 harden:0.03 shield:0.38 | 9.0 |
| a_w4e3 | wave_size=4 energy_per_turn=3 | 20/3 | none | 41 | 0.70/0.70/0.00 | 37.5/38.8/101.2 | 0.94 | 0.00 | 0.00 | 0.33 | 0.11 | 0.65 | amp:0.53 extend:0.47 gun:0.96 harden:0.08 shield:0.80 | 9.0 |
| a_e3h5_nob | energy_per_turn=3 hand_size=5 deck.amp=0 deck.extend=0 deck.harden=0 | 20/3 | none | 41 | 1.00/1.00/0.00 | 40.0/40.0/125.5 | 1.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.89 | gun:0.83 shield:0.36 | 9.0 |
| a_e3h5_b2 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 | 20/3 | 46-50 | 48 | 1.00/0.80/0.00 | 37.2/42.2/139.8 | 0.99 | 0.00 | 0.00 | 0.43 | 0.17 | 0.59 | amp:0.42 extend:0.24 gun:0.92 harden:0.03 shield:0.81 | 9.0 |
| a_e3h5_l2 | energy_per_turn=3 hand_size=5 life.gun=2 life.shield=2 | 20/3 | none | 6 | 0.95/0.55/0.00 | 1.8/5.5/100.2 | 0.99 | 0.00 | 0.00 | 0.46 | 0.39 | 0.06 | amp:0.77 extend:0.13 gun:0.86 harden:0.12 shield:0.53 | 9.0 |
| a_e3_nohv | energy_per_turn=3 mix.heavy=0 | 20/3 | none | 41 | 0.65/0.60/0.00 | 40.5/41.2/131.8 | 0.99 | 0.00 | 0.00 | 0.32 | 0.10 | 0.68 | amp:0.47 extend:0.38 gun:0.97 harden:0.10 shield:0.84 | 9.0 |
| a_e3h5_s3 | energy_per_turn=3 hand_size=5 hp.shield=3 | 20/3 | none | 36 | 0.75/0.55/0.00 | 35.0/37.2/131.8 | 1.00 | 0.00 | 0.00 | 0.22 | 0.16 | 0.70 | amp:0.31 extend:0.17 gun:0.91 harden:0.01 shield:0.61 | 9.0 |
| b1_h4 | energy_per_turn=3 deck.amp=2 deck.extend=2 | 20/3 | 56-60 | 58 | 0.95/0.85/0.00 | 43.8/48.0/140.5 | 0.98 | 0.01 | 0.01 | 0.57 | 0.11 | 0.51 | amp:0.61 extend:0.41 gun:0.95 harden:0.19 shield:0.87 | 9.0 |
| b2_base | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 | 20/3 | 46-50 | 48 | 1.00/0.80/0.00 | 37.2/42.2/139.8 | 0.99 | 0.00 | 0.00 | 0.43 | 0.17 | 0.59 | amp:0.42 extend:0.24 gun:0.92 harden:0.03 shield:0.81 | 9.0 |
| b3_ext2 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 extend_life=2 | 20/3 | 41-50 | 45 | 0.95/0.60/0.00 | 33.8/40.5/137.8 | 0.99 | 0.00 | 0.00 | 0.43 | 0.18 | 0.54 | amp:0.45 extend:0.24 gun:0.93 harden:0.03 shield:0.79 | 9.0 |
| b4_hard2 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 harden_hp=2 | 20/3 | 46-50 | 48 | 1.00/0.80/0.00 | 37.2/42.0/139.8 | 0.99 | 0.00 | 0.00 | 0.42 | 0.16 | 0.59 | amp:0.42 extend:0.24 gun:0.92 harden:0.02 shield:0.81 | 9.0 |
| b5_hard0 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 cost.harden=0 | 20/3 | none | 41 | 0.85/0.70/0.00 | 35.2/39.0/133.8 | 0.99 | 0.00 | 0.00 | 0.66 | 0.20 | 0.22 | amp:0.42 extend:0.28 gun:0.93 harden:0.66 shield:0.77 | 9.0 |
| b6_ampp1 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 amp_mult=1 amp_plus=1 | 20/3 | 46-50 | 48 | 1.00/0.80/0.00 | 37.5/42.2/139.8 | 0.99 | 0.00 | 0.00 | 0.43 | 0.16 | 0.61 | amp:0.41 extend:0.24 gun:0.92 harden:0.04 shield:0.80 | 9.0 |
| b7_hardhalf | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 area.harden=3 | 20/3 | 46-50 | 48 | 1.00/0.80/0.00 | 37.5/42.2/145.5 | 0.99 | 0.00 | 0.00 | 0.44 | 0.18 | 0.61 | amp:0.42 extend:0.23 gun:0.90 harden:0.05 shield:0.82 | 9.0 |
| b8_g3s3 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.gun=3 deck.shield=3 | 20/3 | none | 46 | 0.85/0.70/0.00 | 38.2/44.8/144.2 | 0.97 | 0.01 | 0.01 | 0.60 | 0.11 | 0.45 | amp:0.47 extend:0.33 gun:0.94 harden:0.07 shield:0.83 | 9.0 |
| b9_w4 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 wave_size=4 | 20/3 | none | 41 | 0.75/0.70/0.00 | 37.5/38.2/106.5 | 0.95 | 0.00 | 0.00 | 0.50 | 0.13 | 0.54 | amp:0.43 extend:0.31 gun:0.96 harden:0.07 shield:0.75 | 9.0 |
| b10_hv2 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 mix.heavy=2 | 20/3 | 46-55 | 50 | 1.00/0.80/0.00 | 38.5/44.0/140.5 | 0.99 | 0.00 | 0.00 | 0.38 | 0.16 | 0.64 | amp:0.40 extend:0.21 gun:0.95 harden:0.03 shield:0.79 | 9.0 |
| c_hc0 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 cost.harden=0 deck.harden=1 | 20/3 | none | 41 | 0.90/0.85/0.00 | 35.2/37.2/139.8 | 0.99 | 0.00 | 0.00 | 0.43 | 0.17 | 0.38 | amp:0.28 extend:0.23 gun:0.92 harden:0.54 shield:0.75 | 9.0 |
| c_hv32 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 type.heavy=3,2 | 20/3 | none | 46 | 0.80/0.60/0.00 | 43.2/45.2/164.8 | 0.99 | 0.00 | 0.00 | 0.43 | 0.17 | 0.66 | amp:0.40 extend:0.25 gun:0.94 harden:0.05 shield:0.79 | 9.0 |
| c_w6 | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 wave_size=6 | 20/3 | none | 51 | 0.90/0.75/0.00 | 42.8/49.0/168.5 | 0.98 | 0.00 | 0.00 | 0.49 | 0.20 | 0.56 | amp:0.50 extend:0.19 gun:0.91 harden:0.12 shield:0.76 | 9.0 |
| c_sweep | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.sweep=2 | 20/3 | 26-30 | 28 | 0.95/0.85/0.00 | 14.8/19.5/131.0 | 0.99 | 0.01 | 0.01 | 0.43 | 0.26 | 0.37 | amp:0.53 extend:0.23 gun:0.84 harden:0.04 shield:0.63 sweep:1.00 | 9.0 |
| c_repel | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.repel=2 | 20/3 | none | 46 | 0.90/0.75/0.00 | 39.5/43.5/149.8 | 0.90 | 0.00 | 0.00 | 0.49 | 0.28 | 0.43 | amp:0.42 extend:0.38 gun:0.86 harden:0.09 repel:0.54 shield:0.75 | 11.9 |
| c_decoy | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.decoy=2 | 20/3 | 31-35 | 33 | 1.00/0.80/0.00 | 24.8/28.5/130.8 | 0.97 | 0.00 | 0.00 | 0.64 | 0.19 | 0.22 | amp:0.62 decoy:0.96 extend:0.41 gun:0.93 harden:0.19 shield:0.79 | 9.0 |
| c_mirror | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.mirror=2 | 20/3 | none | 46 | 0.80/0.80/0.00 | 40.8/42.8/147.2 | 0.96 | 0.01 | 0.01 | 0.69 | 0.23 | 0.63 | amp:0.44 extend:0.32 gun:0.92 harden:0.03 mirror:0.60 shield:0.77 | 9.0 |
| c_charge | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.charge=2 | 20/3 | none | 46 | 0.75/0.60/0.00 | 40.2/42.5/130.5 | 0.96 | 0.00 | 0.01 | 0.73 | 0.08 | 0.18 | amp:0.68 charge:0.66 extend:0.59 gun:0.97 harden:0.34 shield:0.89 | 9.0 |
| c_draw | energy_per_turn=3 hand_size=5 deck.amp=2 deck.extend=2 deck.harden=2 deck.draw=2 | 20/3 | 56-60 | 58 | 1.00/0.85/0.00 | 46.2/50.8/145.5 | 0.98 | 0.00 | 0.01 | 0.58 | 0.10 | 0.59 | amp:0.40 draw:0.29 extend:0.22 gun:1.06 harden:0.07 shield:0.80 | 9.0 |
| d1_chg_rep | deck.charge=2 deck.repel=2 | 20/3 | 51-60 | 55 | 0.95/0.80/0.00 | 41.0/45.0/140.0 | 0.93 | 0.00 | 0.00 | 0.64 | 0.16 | 0.23 | amp:0.62 charge:0.48 extend:0.52 gun:0.93 harden:0.21 repel:0.74 shield:0.88 | 10.8 |
| d2_chg_swp2 | deck.charge=2 deck.sweep=2 cost.sweep=2 | 20/3 | 41-50 | 45 | 1.00/0.85/0.00 | 25.5/31.5/134.0 | 0.99 | 0.00 | 0.00 | 0.67 | 0.24 | 0.23 | amp:0.62 charge:0.68 extend:0.42 gun:0.85 harden:0.23 shield:0.70 sweep:0.75 | 9.0 |
| d3_rep_h0 | deck.repel=2 cost.harden=0 | 20/3 | none | 41 | 0.65/0.65/0.00 | 40.8/40.2/143.8 | 0.86 | 0.00 | 0.00 | 0.62 | 0.34 | 0.18 | amp:0.32 extend:0.48 gun:0.87 harden:0.60 repel:0.58 shield:0.77 | 12.1 |
| d4_mir_h0 | deck.mirror=2 cost.harden=0 | 20/3 | none | 41 | 0.65/0.70/0.00 | 39.5/39.5/137.2 | 0.96 | 0.01 | 0.01 | 0.79 | 0.27 | 0.26 | amp:0.33 extend:0.34 gun:0.94 harden:0.63 mirror:0.72 shield:0.73 | 9.0 |
| d5_swp2 | deck.sweep=2 cost.sweep=2 | 20/3 | 41-45 | 43 | 0.95/0.85/0.00 | 32.0/35.5/138.8 | 0.99 | 0.01 | 0.01 | 0.33 | 0.21 | 0.54 | amp:0.39 extend:0.14 gun:0.80 harden:0.04 shield:0.59 sweep:0.71 | 9.0 |
| d6_chg1_rep_ext2 | deck.charge=1 deck.repel=2 extend_life=2 | 20/3 | none | 41 | 0.85/0.70/0.00 | 32.2/39.0/139.0 | 0.80 | 0.00 | 0.00 | 0.58 | 0.24 | 0.26 | amp:0.47 charge:0.57 extend:0.49 gun:0.90 harden:0.21 repel:0.66 shield:0.80 | 12.2 |
| d7_chg_mir | deck.charge=2 deck.mirror=2 | 20/3 | none | 51 | 0.85/0.75/0.00 | 42.2/47.5/137.5 | 0.95 | 0.01 | 0.03 | 0.77 | 0.12 | 0.26 | amp:0.59 charge:0.55 extend:0.55 gun:0.94 harden:0.29 mirror:0.66 shield:0.87 | 9.0 |
| d8_chg_rep_w6 | deck.charge=2 deck.repel=2 wave_size=6 | 20/3 | 71-75 | 73 | 0.95/0.85/0.00 | 50.8/57.8/178.2 | 0.95 | 0.00 | 0.01 | 0.73 | 0.18 | 0.23 | amp:0.68 charge:0.61 extend:0.50 gun:0.91 harden:0.41 repel:0.64 shield:0.90 | 10.4 |

### What the tries say
- **Lifetime 1 is harsh and myopic.** At energy 2 / hand 4 BEST loses 78 HP and equals GREEDY (a0): with every slice
  gone after one END TURN, a turn barely sets up the next. Energy 3 halves the loss; hand 5 lets the hand hold both kinds.
  Lifetime 2 (a_e3h5_l2) is the old easy game (BEST loses 1.8). What carries value across turns now is EXTEND, a gun's
  chip on OUTER drones, REPEL's delay and the deck cycle, so those are the planning levers.
- **More buffs widen the gap** (no buffs: gap 0, a_e3h5_nob; 1 each: 2.0; 2 each: 5.0; 2 each + CHARGE + REPEL: 4.0 at
  beam 3, 9.6 at beam 6). The buffs are where a plan beats a careful one-turn player.
- **HARDEN at 1 energy is almost never played** (0.02-0.05 in every b_ row, +2 HP or half the tower changed nothing):
  with lifetime 1 a slice rarely takes more hits than its HP, so +1 HP is worth less than one more slice. Two fixes
  work: HARDEN at 0 energy (0.54-0.66, but then the fight is easier and the gap shrinks to 2-4) or **CHARGE in the deck
  (0.33 shipped)**, which pays the energy for the buffs.
- **AMP x2 = AMP +1** here (b6: base 1 damage / 2 HP make x2 and +1 differ only on a SHIELD, 4 vs 3 hits, rarely
  reached). **EXTEND +2** (b3) widens the gap (GREEDY 0.60) and lowers the loss; +1 is kept as the designer's card.
- **Deck counts:** 3+3 slices with 2 of each buff (b8) makes the turn shorter of slices (no window); 4+4 is kept.
  Wave 4 (b9) or no heavy (a_e3_nohv) removes the pressure; heavies hitting for 2 (c_hv32) mostly add loss.

### New cards (step 3): candidates, solver-checked on base B (c_ rows) and with CHARGE (d_ rows)
Each is ONE rule that reads on the board. "Dominant" = BEST plays it nearly every time it is drawn.

| rank | card | family | rule | BEST play rate | lost best / greedy (base B 37.2 / 42.2) | dominant? | what it changes |
|---|---|---|---|---|---|---|---|
| 1 | **REPEL** (shipped) | slice, 1 energy, 1 HP | pushes the INNER drones of its sector back to OUTER; they skip one step in | 0.54 (0.72 shipped) | 39.5 / 43.5 | no | a double stack no longer needs a SHIELD: push both back and answer them next turn with an AMP'd GUN; fights run 11-12 turns |
| 2 | **CHARGE** (shipped) | buff, 0 energy | +1 energy now | 0.66 (0.55 shipped) | 40.2 / 42.5 | no | turns a hand slot into energy: the buffs get played (HARDEN 0.03 -> 0.34, EXTEND 0.24 -> 0.59) |
| 3 | MIRROR | buff, 1 energy | at END TURN a copy of a slice stands in the opposite socket | 0.60 | 40.8 / 42.8 | no | one card covers two opposite lanes; small gap (2.0) |
| 4 | SWEEP at 2 energy | slice, 1 HP | shoots every drone in the two sectors beside it (not its own) | 0.71 | 32.0 / 35.5 | no | breaks "GUN only on a 1 HP drone": two lanes chipped for one slice; easier |
| 5 | HARDEN at 0 energy | buff (lever) | as HARDEN | 0.54-0.66 | 35.2 / 37.2 | no | makes HARDEN live without CHARGE; easier, gap 2 |
| 6 | DRAW | buff, 1 energy | draw 2 now | 0.29 | 46.2 / 50.8 | no | mostly dilution at lifetime 1 (a card now beats two cards later) |
| 7 | DECOY | slice, 0 energy, 1 HP | a free plug | 0.96 | 24.8 / 28.5 | **yes** | always right: a free block; not shipped |
| 8 | SWEEP at 1 energy | slice, 1 HP | as above | **1.00** | 14.8 / 19.5 | **yes** | always right and halves the loss; not shipped |

Every candidate is in the rules, the solver, the tests (`test_proto_slice_buffs.gd`: preview == resolve with each in the
deck) and the view (SWEEP two barrels, REPEL chevron and push arrow, DECOY thin plate, MIRROR dashed arrow and faint
copy, DRAW / CHARGE card art); `deck_counts` puts any of them in a fight.

### No-words read, fight 2 (24 boards, every word hidden, Batch, `proto_slice_quiz.py --buffs`, $0.98 of the $1.5 cap)
The PROTO2d questions plus (h) which sockets an AMP covers, (i) which an EXTEND covers, (j) is HARDEN played; the
prompt describes the bands and marks, REPEL and lifetime 1; (b) accepts "pushed". 14 of the 24 boards show a buff (AMP,
EXTEND, HARDEN in turn, with slices in its area; 2 of the 16 buff boards had none to play). Shots taken at HP 55 (HP is not asked).

| model | a gun damage | b hit | c sockets after | d HP lost | e next ring | f heavy | g expires | h AMP area | i EXTEND area | j HARDEN | all |
|---|---|---|---|---|---|---|---|---|---|---|---|
| haiku | 95 % (131/138) | 91 % (62/68) | 97 % (140/144) | 42 % (10/24) | 100 % | 100 % | 58 % (14/24) | 92 % (22/24) | 96 % (23/24) | 100 % | 92 % |
| sonnet | 100 % (138/138) | 100 % (68/68) | 99 % (143/144) | 92 % (22/24) | 100 % | 96 % | 71 % (17/24) | 100 % | 100 % | 100 % | 98 % |

The buffs read: areas 92-100 %, HARDEN 100 %, AMP's double shot in (a) 95-100 %, EXTEND's kept slice in (c) 97-99 %.
The weak items are not the buffs: (g) misses are mostly a slice the hit destroys, which the models also call "expires"
(graded as "goes at this END TURN", expired or destroyed: haiku 75 %, sonnet 88 %); twice haiku called an EXTENDed
slice expiring. (d) haiku adds the many -5 badges wrong (42 %; sonnet 92 %): lifetime 1 means more empty sockets a turn.
Worst boards: shots 10, 18, 22.