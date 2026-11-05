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

## PROTO2f (2026-11-04): the whole card pool, intermix studies, a hand floor
Designer rulings on PROTO2e's questions: keep lifetime 1; HARDEN at 0 energy is my call; REPEL does no damage, it only
delays (as built; the card now says so); add all the card concepts and study deck mixes; DECOY is always the best play,
nerf or remove it; add one buff to fight 1, which stays the easy first fight. Two fresh testers on 638b8fd1 (5/10)
added: HARDEN never played in 28 turns; buff-only hands cost whole turns and hand luck swung one fight 55 vs 25 HP lost
with the same play (one of three fights lost to single-slice hands); the gun's shot at an INNER drone was not drawn;
energy left wanted as a number; REPEL read like a block; AMP's words ran off the card. Asked: guarantee slice cards in
a hand.

New config (`proto_slice_config.gd`): **`min_slice_cards`** (hand floor: drawing the turn's hand, a buff drawn while the
hand already holds hand_size - N buffs goes to the discard and the next card is drawn; bounded by the cards in deck and
discard; a DRAW's cards are not floored; 0 = off). Fights `hard_guns`, `hard_shields`, `hard_tempo` (FIGHTS). Fixed:
a MIRROR copy under lever HOLD sent a card to the discard when it left (a card was made); a copy now holds none.

Measures as PROTO2e, plus **gap** (GREEDY's mean HP lost minus BEST's), **last 3** (non-trivial share over each fight's
last three turns), **spread** (standard deviation of HP lost over the seeds, BEST / GREEDY: the hand-luck swing), and a
card is **dominant** when BEST plays it on 0.95+ of the turns it holds it, **dead** at 0.15 or less. Rates above 1 come
from cards a DRAW drew mid-turn. 20 seeds, beam 3, sharded (two shards a set); the everything decks 12 seeds (zero-cost
cards multiply the lines: DECOY at 0 energy took 2557 s for 10 seeds and its second shard hit the timeout).

### Card calls (one card at a time on the PROTO2e deck of 18: 4 GUN 4 SHIELD 2 REPEL 2 AMP 2 EXTEND 2 HARDEN 2 CHARGE)
| try | deck / change | seeds/beam | HP window | HP | win best / greedy / random | lost best / greedy / random | gap | non-trivial / last 3 | dead hand / no slice card | buff turns / buff over slice | spread best / greedy (sd) | play rate per card (BEST) | dominant (>= 0.95) | dead (<= 0.15) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| e0 | PROTO2e deck 18 (base) | 20/3 | 51-60 | 55 | 0.95/0.80/0.00 | 41.0/45.0/140.0 | 4.0 | 0.93 / 0.85 | 0.00 / 0.00 | 0.64 / 0.16 | 7.0/11.3 | amp:0.62 charge:0.48 extend:0.52 gun:0.93 harden:0.21 repel:0.74 shield:0.88 | - | - | 10.8 |
| e_h0 | + HARDEN 0 energy | 20/3 | 51-60 | 55 | 0.95/0.75/0.00 | 41.0/46.0/133.5 | 5.0 | 0.89 / 0.73 | 0.00 / 0.01 | 0.69 / 0.15 | 9.2/11.2 | amp:0.59 charge:0.38 extend:0.54 gun:0.95 harden:0.54 repel:0.77 shield:0.86 | gun | - | 10.6 |
| e_mir | +2 MIRROR | 20/3 | 61-70 | 65 | 0.95/0.65/0.00 | 44.0/54.8/145.8 | 10.8 | 0.97 / 0.93 | 0.00 / 0.00 | 0.72 / 0.20 | 10.4/12.5 | amp:0.56 charge:0.47 extend:0.42 gun:0.96 harden:0.38 mirror:0.64 repel:0.63 shield:0.89 | gun | - | 10.2 |
| e_swp1 | +2 SWEEP (1 energy) | 20/3 | 31-35 | 33 | 1.00/0.80/0.00 | 19.2/24.5/126.8 | 5.2 | 0.90 / 0.70 | 0.00 / 0.00 | 0.62 / 0.19 | 7.3/7.9 | amp:0.67 charge:0.51 extend:0.53 gun:0.90 harden:0.30 repel:0.57 shield:0.79 sweep:0.92 | - | - | 10.8 |
| e_swp2 | +2 SWEEP (2 energy) | 20/3 | 46-50 | 48 | 0.95/0.80/0.00 | 30.2/40.0/144.2 | 9.8 | 0.95 / 0.87 | 0.00 / 0.01 | 0.58 / 0.22 | 8.4/8.1 | amp:0.62 charge:0.66 extend:0.36 gun:0.88 harden:0.23 repel:0.55 shield:0.74 sweep:0.78 | - | - | 10.2 |
| e_draw2 | +2 DRAW (draw 2, 1 energy) | 20/3 | none | 51 | 0.80/0.70/0.00 | 44.8/49.5/150.8 | 4.8 | 0.92 / 0.80 | 0.00 / 0.01 | 0.68 / 0.14 | 9.7/8.9 | amp:0.52 charge:0.76 draw:0.59 extend:0.58 gun:1.06 harden:0.25 repel:0.71 shield:0.89 | gun | - | 11.2 |
| e_draw1z | +2 DRAW (draw 1, 0 energy) | 20/3 | none | 51 | 0.65/0.60/0.00 | 43.5/45.5/143.5 | 2.0 | 0.91 / 0.82 | 0.00 / 0.02 | 0.79 / 0.16 | 11.7/12.0 | amp:0.63 charge:0.56 draw:0.64 extend:0.68 gun:1.00 harden:0.47 repel:0.78 shield:0.93 | gun | - | 11.7 |
| e_dec0 | +2 DECOY (0 energy; 10 seeds, a shard timed out) | 10/3 | 36-40 | 38 | 1.00/0.60/0.00 | 27.0/33.5/133.5 | 6.5 | 0.94 / 0.87 | 0.00 / 0.00 | 0.70 / 0.16 | 6.0/7.8 | amp:0.71 charge:0.33 decoy:0.94 extend:0.62 gun:0.93 harden:0.37 repel:0.69 shield:0.90 | - | - | 10.4 |
| e_dec1c | +2 DECOY (1 energy) | 20/3 | none | 51 | 0.85/0.75/0.00 | 40.0/44.0/138.8 | 4.0 | 0.93 / 0.80 | 0.00 / 0.01 | 0.64 / 0.17 | 10.4/11.4 | amp:0.69 charge:0.54 decoy:0.75 extend:0.45 gun:0.94 harden:0.24 repel:0.63 shield:0.87 | - | - | 10.8 |
| e_dec0cap | +1 DECOY (0 energy, cap 1) | 20/3 | 51-55 | 53 | 1.00/0.85/0.00 | 39.5/45.2/139.0 | 5.8 | 0.91 / 0.80 | 0.00 / 0.00 | 0.63 / 0.17 | 7.2/8.7 | amp:0.59 charge:0.31 decoy:0.88 extend:0.60 gun:0.94 harden:0.28 repel:0.71 shield:0.88 | - | - | 10.6 |
| e_h0_dec0cap | HARDEN 0 + 1 DECOY (0 energy) | 20/3 | 51-55 | 53 | 0.95/0.80/0.00 | 37.2/44.2/140.8 | 7.0 | 0.88 / 0.72 | 0.00 / 0.00 | 0.69 / 0.17 | 10.4/11.2 | amp:0.63 charge:0.23 decoy:0.95 extend:0.63 gun:0.93 harden:0.59 repel:0.75 shield:0.88 | decoy | - | 11.1 |
| e_h0_nochg | HARDEN 0, no CHARGE | 20/3 | none | 41 | 0.65/0.65/0.00 | 40.8/40.2/143.8 | -0.5 | 0.86 / 0.67 | 0.00 / 0.00 | 0.62 / 0.34 | 7.1/8.3 | amp:0.32 extend:0.48 gun:0.87 harden:0.60 repel:0.58 shield:0.77 | - | - | 12.1 |
| e_floor2 | hand floor 2 slice cards | 20/3 | 46-50 | 48 | 0.95/0.75/0.00 | 37.8/40.5/137.0 | 2.8 | 0.92 / 0.80 | 0.00 / 0.00 | 0.65 / 0.16 | 7.3/8.9 | amp:0.68 charge:0.54 extend:0.49 gun:0.91 harden:0.25 repel:0.77 shield:0.88 | - | - | 10.6 |
| e_floor3 | hand floor 3 slice cards | 20/3 | 41-45 | 43 | 1.00/0.70/0.00 | 28.8/37.0/138.5 | 8.2 | 0.97 / 0.90 | 0.00 / 0.00 | 0.53 / 0.19 | 5.7/7.6 | amp:0.48 charge:0.72 extend:0.41 gun:0.94 harden:0.18 repel:0.79 shield:0.88 | - | - | 10.9 |

- **HARDEN at 0 energy (shipped):** played 0.21 -> 0.54 of the times held (0.59-0.66 in the shipped decks); BEST loses
  the same, GREEDY a little more, the gap widens (4.0 -> 5.0). At 1 energy it competes with a slice for the energy and
  a slice wins (+1 HP for one END TURN rarely matters at lifetime 1), so it was dead in hand; at 0 it costs a draw only,
  like CHARGE. Without CHARGE (e_h0_nochg) the gap vanishes (-0.5): CHARGE stays.
- **SWEEP at 2 energy (shipped):** at 1 energy it is played 0.92, halves the loss (41 -> 19) and makes the fight easy;
  at 2 it is played 0.78 (0.80 shipped), BEST loses 30 and the gap is the widest of the slices (9.8): two lanes chipped
  for most of a turn's energy is a real trade against two plain slices.
- **DECOY: nerfed to 1 energy and left out of the shipped decks.** Free (2 in the deck) it is played 0.94 and takes 14 HP
  off the loss: always right. A cap of 1 free DECOY is still played 0.88 (0.95 with HARDEN at 0: dominant). At 1 energy
  it is played 0.75 and changes nothing (40.0 / 44.0 vs 41.0 / 45.0): a 1 HP SHIELD, rarely worse at lifetime 1, so a
  filler. It stays in the pool at 1 energy (live in the everything decks, 0.84-0.91, where SHIELDs are few).
- **DRAW: draw 1 for 0 energy is the pool's variant; not shipped.** Draw 2 for 1 energy is played 0.59 but BEST loses
  more than without it (44.8 vs 41.0); draw 1 for 0 is played 0.64, BEST 43.5, gap only 2.0. Both are dilution at
  lifetime 1: a card now beats two later. The hand floor answers buff-only hands better (below).
- **MIRROR (shipped, 1 in the deck):** played 0.64, the widest gap of any single card (10.8, GREEDY 0.65): where to copy
  is a plan, not a reflex.
- **Hand floor (shipped, 2):** with 2 slice cards in every hand the BEST / GREEDY spread drops 7.0 / 11.3 -> 7.3 / 8.9
  and no hand is buff-only (0.00); floor 3 (at most 2 buffs) lowers the loss most (28.8) and widens the gap (8.2), but
  buffs are played on fewer turns (0.53 vs 0.64). Floor 2 keeps the buffs and kills the worst hands.

### Intermix studies (all with HARDEN 0 and SWEEP 2)
| try | deck / change | seeds/beam | HP window | HP | win best / greedy / random | lost best / greedy / random | gap | non-trivial / last 3 | dead hand / no slice card | buff turns / buff over slice | spread best / greedy (sd) | play rate per card (BEST) | dominant (>= 0.95) | dead (<= 0.15) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| m70 | 20 cards, 14 slices : 6 buffs | 20/3 | 36-40 | 38 | 0.95/0.75/0.00 | 26.5/31.5/137.0 | 5.0 | 0.95 / 0.90 | 0.00 / 0.00 | 0.49 / 0.31 | 6.1/6.9 | amp:0.33 charge:0.71 extend:0.36 gun:0.82 harden:0.57 mirror:0.70 repel:0.44 shield:0.63 sweep:0.65 | - | - | 10.3 |
| m50 | 20 cards, 10 : 10 | 20/3 | none | 51 | 0.80/0.70/0.00 | 40.0/46.2/145.0 | 6.2 | 0.96 / 0.92 | 0.00 / 0.00 | 0.83 / 0.29 | 15.5/9.6 | amp:0.59 charge:0.37 extend:0.50 gun:0.90 harden:0.58 mirror:0.69 repel:0.59 shield:0.75 sweep:0.83 | - | - | 10.6 |
| m30 | 20 cards, 6 : 14 | 20/3 | none | 76 | 0.90/0.70/0.00 | 61.2/64.8/151.0 | 3.5 | 0.84 / 0.80 | 0.02 / 0.11 | 0.85 / 0.14 | 12.4/15.0 | amp:0.63 charge:0.27 extend:0.52 gun:0.93 harden:0.50 mirror:0.71 repel:0.73 shield:0.85 sweep:0.94 | - | - | 9.6 |
| s12 | 12 cards (7 : 5) | 20/3 | none | 41 | 0.90/0.90/0.00 | 32.0/37.2/134.2 | 5.2 | 0.95 / 0.87 | 0.00 / 0.00 | 0.75 / 0.20 | 6.8/6.6 | amp:0.50 charge:0.58 extend:0.50 gun:0.94 harden:0.60 mirror:0.78 repel:0.63 shield:0.83 | - | - | 10.4 |
| s30 | 30 cards (17 : 13) | 20/3 | none | 41 | 0.80/0.75/0.00 | 36.8/39.0/138.8 | 2.2 | 0.93 / 0.77 | 0.00 / 0.01 | 0.73 / 0.32 | 8.7/8.9 | amp:0.46 charge:0.56 extend:0.40 gun:0.91 harden:0.66 mirror:0.64 repel:0.57 shield:0.72 sweep:0.70 | - | - | 10.7 |
| t_guns | theme guns: 6 GUN 3 SHIELD 3 AMP 3 MIRROR 2 CHARGE | 20/3 | 41-45 | 43 | 0.95/0.75/0.00 | 31.5/37.2/137.0 | 5.8 | 0.99 / 1.00 | 0.00 / 0.01 | 0.73 / 0.10 | 7.1/6.8 | amp:0.49 charge:0.70 gun:0.94 mirror:0.57 shield:0.82 | - | - | 9.0 |
| t_shields | theme shields: 6 SHIELD 3 GUN 3 HARDEN 3 EXTEND 1 CHARGE 1 REPEL | 20/3 | none | 46 | 0.85/0.70/0.00 | 36.2/41.2/131.2 | 5.0 | 0.92 / 0.80 | 0.01 / 0.01 | 0.68 / 0.22 | 8.3/10.2 | charge:0.32 extend:0.52 gun:0.91 harden:0.66 repel:0.52 shield:0.83 | - | - | 10.3 |
| t_tempo | theme tempo: 4 REPEL 3 SWEEP 3 GUN 3 SHIELD 2 CHARGE 2 EXTEND | 20/3 | 31-35 | 33 | 1.00/0.80/0.00 | 20.5/25.2/139.2 | 4.8 | 0.81 / 0.52 | 0.00 / 0.00 | 0.53 / 0.30 | 6.7/7.5 | charge:0.66 extend:0.48 gun:0.78 repel:0.54 shield:0.76 sweep:0.59 | - | - | 15.1 |
| c1 | ship candidate: PROTO2e deck +1 SWEEP +1 MIRROR (20) | 20/3 | 46-55 | 50 | 0.95/0.65/0.00 | 33.5/42.5/141.5 | 9.0 | 0.97 / 0.92 | 0.00 / 0.01 | 0.76 / 0.25 | 11.3/11.1 | amp:0.64 charge:0.44 extend:0.44 gun:0.94 harden:0.59 mirror:0.76 repel:0.60 shield:0.72 sweep:0.85 | - | - | 10.2 |
| m30_f2 | m30 + hand floor 2 | 20/3 | 46-50 | 48 | 0.95/0.85/0.00 | 31.5/35.2/134.8 | 3.8 | 0.95 / 0.90 | 0.00 / 0.00 | 0.88 / 0.24 | 9.5/11.7 | amp:0.65 charge:0.45 extend:0.40 gun:0.89 harden:0.60 mirror:0.64 repel:0.72 shield:0.85 sweep:0.92 | - | - | 10.1 |
| c1_f2 | c1 + hand floor 2 | 20/3 | 41-50 | 45 | 0.95/0.65/0.00 | 30.8/41.5/140.0 | 10.8 | 0.97 / 0.92 | 0.00 / 0.00 | 0.71 / 0.24 | 8.4/7.9 | amp:0.58 charge:0.43 extend:0.38 gun:0.95 harden:0.61 mirror:0.79 repel:0.63 shield:0.74 sweep:0.85 | gun | - | 10.2 |

| try | deck / change | seeds/beam | HP window | HP | win best / greedy / random | lost best / greedy / random | gap | non-trivial / last 3 | dead hand / no slice card | buff turns / buff over slice | spread best / greedy (sd) | play rate per card (BEST) | dominant (>= 0.95) | dead (<= 0.15) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| all1 | everything, 1 of each (11) | 12/3 | none | 36 | 0.92/0.75/0.00 | 27.1/33.3/151.2 | 6.3 | 0.84 / 0.58 | 0.00 / 0.01 | 0.87 / 0.27 | 8.0/8.5 | amp:0.69 charge:0.72 decoy:0.84 draw:0.72 extend:0.56 gun:0.98 harden:0.62 mirror:0.72 repel:0.72 shield:0.90 sweep:0.91 | gun | - | 12.1 |
| all2 | everything, 2 of each (22) | 12/3 | 56-60 | 58 | 1.00/0.83/0.00 | 37.9/46.2/153.8 | 8.3 | 0.90 / 0.81 | 0.00 / 0.02 | 0.87 / 0.28 | 9.2/11.6 | amp:0.63 charge:0.49 decoy:0.91 draw:0.70 extend:0.42 gun:0.94 harden:0.66 mirror:0.69 repel:0.61 shield:0.83 sweep:0.99 | sweep | - | 10.5 |
| all2_f3 | all2 + hand floor 3 | 12/3 | none | 36 | 1.00/0.58/0.00 | 24.2/36.7/137.1 | 12.5 | 0.89 / 0.75 | 0.00 / 0.00 | 0.77 / 0.49 | 6.7/9.0 | amp:0.52 charge:0.82 decoy:0.68 draw:0.61 extend:0.46 gun:0.83 harden:0.59 mirror:0.49 repel:0.63 shield:0.81 sweep:0.72 | - | - | 13.8 |

- **Slices : buffs at 20 cards.** 70/30 is the easiest (26.5) but buffs drop to 0.49 of turns and AMP / EXTEND to
  0.33-0.36; 50/50 plays a buff on 0.83 of turns; 30/70 starves (61.2, a hand with no slice card on 0.11 of turns, the
  only dead hands of the round, 0.02). The hand floor rescues the buff-heavy deck: m30 with floor 2 loses 31.5.
- **Deck size.** 12 cards keeps the plan (gap 5.2, buff over slice 0.20); 30 cards dilutes it (gap 2.2, buff over slice
  0.32): with more cards each draw matters less and greedy play catches up.
- **Everything.** One of each (11 cards) is live on every card (0.56-0.98) but loses its plan at the end (last 3 turns
  0.58); two of each (22): SWEEP becomes dominant (0.99) because only 2 GUNs shoot, gap 8.3. With floor 3 the gap is
  the widest measured (12.5) and nothing is dominant, but fights run 13.8 turns.
- **Themes: BEST's line changes shape.** Share of BEST's plays: guns deck GUN 0.45, AMP 0.12, MIRROR 0.13 (every turn is
  "where do the guns and their copies go", non-trivial 0.99, last 3 1.00); shields deck SHIELD 0.41, HARDEN 0.16, EXTEND
  0.13 (blocks held over two turns); tempo deck REPEL 0.20, SWEEP 0.16, fights 15 turns instead of 10-11 (pushed drones
  come back) and the tail is a cleanup (last 3 non-trivial 0.48-0.52). Fight 2's own deck (c1) mixes all of it: every
  card 0.44-0.94, none dominant, gap 9.0.
- **No card is dead** in any study (lowest: CHARGE 0.23 with a free DECOY, AMP 0.32 with no CHARGE). GUN sits at
  0.90-0.98 in most decks: under lifetime 1 a GUN in hand is nearly always worth placing; it is the basic slice, as
  SHIELD is (0.63-0.93), so they are counted as the base, not as dominant buffs.

### Shipped (start HP is the lever, tuned per deck; window = GREEDY 0.6-0.85, RANDOM <= 0.2, BEST >= 0.95)
| try | deck / change | seeds/beam | HP window | HP | win best / greedy / random | lost best / greedy / random | gap | non-trivial / last 3 | dead hand / no slice card | buff turns / buff over slice | spread best / greedy (sd) | play rate per card (BEST) | dominant (>= 0.95) | dead (<= 0.15) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ship | SHIPPED fight 2 (c1 + floor 2) | 40/4 | none | 41 | 0.93/0.75/0.00 | 30.1/37.2/138.2 | 7.1 | 0.95 / 0.86 | 0.00 / 0.00 | 0.75 / 0.28 | 9.3/9.9 | amp:0.58 charge:0.43 extend:0.45 gun:0.93 harden:0.59 mirror:0.73 repel:0.61 shield:0.75 sweep:0.80 | - | - | 10.7 |
| t_guns_f2 | SHIPPED hard_guns (+ floor 2) | 20/3 | none | 31 | 0.75/0.70/0.00 | 28.0/30.5/140.0 | 2.5 | 1.00 / 1.00 | 0.00 / 0.00 | 0.74 / 0.12 | 8.6/7.4 | amp:0.50 charge:0.78 gun:0.94 mirror:0.62 shield:0.82 | - | - | 9.0 |
| t_shields_f2 | SHIPPED hard_shields (+ floor 2) | 20/3 | 46-50 | 48 | 0.95/0.85/0.00 | 34.0/37.2/127.8 | 3.2 | 0.92 / 0.82 | 0.00 / 0.00 | 0.67 / 0.20 | 7.2/6.8 | charge:0.28 extend:0.51 gun:0.94 harden:0.66 repel:0.57 shield:0.82 | - | - | 10.3 |
| t_tempo_f2 | SHIPPED hard_tempo (+ floor 2) | 20/3 | 31-35 | 33 | 1.00/0.85/0.00 | 20.0/24.5/139.0 | 4.5 | 0.81 / 0.48 | 0.00 / 0.00 | 0.51 / 0.29 | 6.3/6.7 | charge:0.67 extend:0.46 gun:0.77 repel:0.53 shield:0.74 sweep:0.61 | - | - | 15.1 |

- **Fight 2 (`hard`), deck 20** = the PROTO2e deck + 1 SWEEP + 1 MIRROR, HARDEN 0, SWEEP 2, hand floor 2; **HP 45**
  (BEST 0.93, GREEDY 0.75, RANDOM 0.00 at 45, 40 seeds beam 4; the window is empty only because BEST's two worst seeds
  lose 45-50). Every card is live (0.43-0.93), none dominant, a buff on 0.75 of turns, no dead or buff-only hands.
- **`hard_guns` HP 43:** BEST and GREEDY both 0.90; the gap is small (2.5): a guns deck reads simply and plays close to
  greedy (non-trivial 1.00 though: the choice is real every turn, the careful one-turn answer is usually right).
- **`hard_shields` HP 48:** window 46-50; BEST 0.95, GREEDY 0.85; HARDEN 0.66, EXTEND 0.51.
- **`hard_tempo` HP 33:** window 31-35; BEST 1.00, GREEDY 0.85; 15 turns; REPEL 0.53, SWEEP 0.61.

### Fight 1: one buff (40 seeds, beam 3; 72 HP, deck 4 GUN 4 SHIELD + the buff)
| try | buff | win best / greedy / random at 72 | lost best / greedy / random | its play rate (BEST) |
|---|---|---|---|---|
| f1_base | none (PROTO2e) | 1.00 / 1.00 / 0.78 | 0.5 / 2.6 / 60.6 | - |
| f1_amp | 1 AMP (1 energy) | 1.00 / 1.00 / 0.57 | 3.4 / 5.0 / 70.0 | 0.67 |
| f1_amp2 | 2 AMP | 1.00 / 1.00 / 0.47 | 2.2 / 3.4 / 75.1 | 0.51 |
| f1_harden | 1 HARDEN (1 energy) | 1.00 / 1.00 / 0.82 | 0.6 / 2.8 / 61.4 | 0.19 |
| **f1_harden0** | **1 HARDEN (0 energy), shipped** | **1.00 / 1.00 / 0.93** | **0.4 / 1.9 / 45.6** | **0.70** |
| f1_charge | 1 CHARGE | 1.00 / 1.00 / 0.95 | 0.0 / 0.4 / 53.5 | 0.42 |

Shipped: **one HARDEN at 0 energy** (200 seeds, beam 0: GREEDY 1.00 losing 1.9, RANDOM 0.94 losing 47.3; was 2.50 /
63.5). The simplest buff to read (no pick, a green ring, +1 HP on each slice) and the one fight 2 ships at 0 energy, so
the new operator meets "a buff costs a draw" with no energy trade. AMP at 2 energy a turn costs a beginner a slice
(RANDOM 0.57); CHARGE is not a slice buff.

### No-words read, fight 2 (24 boards, every word hidden, Batch, `proto_slice_quiz.py --pool`, $1.18 of the $1.5 cap)
The PROTO2e questions plus (k) which sockets get a MIRROR copy; the prompt adds SWEEP and MIRROR. The boards now show a
MIRROR on 4 and a SWEEP on 7 (SWEEP's shots are graded in (a)); a socket shooting both rings (the INNER shot now drawn) on 14.

| model | a gun damage | b hit | c sockets after | d HP lost | e next ring | f heavy | g expires | h AMP area | i EXTEND area | j HARDEN | k MIRROR to | all |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| haiku | 94 % (133/142) | 85 % (60/71) | 98 % (141/144) | 83 % (20/24) | 96 % | 83 % | 42 % (10/24) | 96 % | 92 % | 92 % | 88 % (21/24) | 90 % |
| sonnet | 92 % (131/142) | 92 % (65/71) | 92 % (132/144) | 92 % (22/24) | 83 % | 96 % | 58 % (14/24) | 100 % | 88 % | 92 % | 96 % (23/24) | 91 % |
| sonnet, 22 answered | 100 % | 100 % | 100 % | 100 % | 82 % | 100 % | 64 % | 100 % | 86 % | 100 % | 95 % | 97 % |

Sonnet ran out of its reply budget (8000 tokens) on two boards, 14 and 20, both SWEEP boards with a REPEL push and two
rings shot in one sector; haiku's misses gather on the same two (26 and 24 of its misses). On the 22 boards it answered,
sonnet read every gun and SWEEP shot, every hit and every socket. MIRROR reads (88 / 95 %). The weak item is still (g),
the expiry list (42 / 58 %): with lifetime 1 a destroyed slice is also called "expiring" (as in PROTO2e).

## PROTO2g (2026-11-04): deck picker, DECOY / DRAW redo, a consistency move instead of the hand floor
Designer: "make each themed deck an option to choose so we can test each theme in fight 2. Make Decoy an absorb ALL
damage a turn then disappear [...] If we want [DRAW], just make it a 0 cost draw 2 cards. I don't like the enforcement
of at least 2 slice cards per turn. Is there another approach [...] Maybe a single card mulligan or something?" Two
fresh testers on e7c058ff fight 2 (fA, fB) lost 3 of 6 fights at 45 HP, each loss on a lethal dead hand after about
10 HP a turn on turns 2-4; both said 45 HP is too tight for a human.

New config: `decoy_absorbs_all`, `consistency` ("swap" / "redraw" / "keep"), `swap_cost`, `swaps_per_turn`,
`redraws_per_fight`, `keep_cards`, `opening_guns`; `min_slice_cards` stays as a lever, 0 on every deck. Rules: a swap,
a redraw and a DRAW can't be undone (a draw is seen); a reshuffle sorts the discard first (the order cards were played
in no longer changes later draws, so two lines with the same END TURN have the same future: less solver noise).

Solver (`proto_slice_solver.gd`): lines are searched in a canonical order (slices and CHARGE / DRAW first, board buffs
last and only where a slice stands, no second slice in a socket filled this line): the same END TURN ends, 2.5x
faster. BEST may start a turn with the move and sees what it draws (a ceiling, like the rest of BEST); GREEDY does not:
it makes a swap or redraw only when its mean one-turn score over four shuffles of the cards it can't see beats making
none (by 0.3 HP for a swap, 3 HP for the once-a-fight redraw), and keeps the card whose next turn scores best over three
sampled hands. So **GREEDY's numbers are the human-like read of the move**; BEST's overstate a draw move. New measures:
move use (BEST / GREEDY), no slice card dealt / none installed, lines per turn (plays only / with the move: the
decision load), spread = sd of HP lost over the seeds (hand luck).

**One core** (designer 2026-11-04, after two PC crashes from the solver's caches; fixed on this branch, 4b816cd1): every
study below ran one solver at a time through `tools/run_solver.py`, on seeds 1000-1009 (10 seeds): beam 3 for the
consistency table, beam 2 for the card table, beam 0 (GREEDY / RANDOM only) with 6 seeds for HP. Small samples:
differences under ~3 HP are noise.

### Deck consistency (main deck, no hand floor, 10 seeds beam 3)
| try | change | seeds/beam | win best / greedy / random at 45 | lost best / greedy / random | gap | spread best / greedy (sd) | no slice dealt / none installed | move used best / greedy | lines per turn (plays / with move) | buff turns | play rate (BEST) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| n0 | no move, no floor | 10/3 | 1.00/0.80/0.00 | 31.5/39.0/137.0 | 7.5 | 5.9/7.0 | 0.00 / 0.00 | 0.00 / 0.00 | 382 / 382 | 0.72 | amp:0.66 charge:0.36 extend:0.40 gun:0.94 harden:0.52 mirror:0.72 repel:0.61 shield:0.76 sweep:0.76 | 10.1 |
| f2 | hand floor 2 (PROTO2f, for reference) | 10/3 | 1.00/1.00/0.00 | 28.0/35.5/135.5 | 7.5 | 4.6/4.7 | 0.00 / 0.00 | 0.00 / 0.00 | 436 / 436 | 0.80 | amp:0.54 charge:0.44 extend:0.51 gun:0.89 harden:0.67 mirror:0.68 repel:0.67 shield:0.78 sweep:0.70 | 10.5 |
| **a** | **swap: free, once a turn (shipped)** | 10/3 | 1.00/1.00/0.00 | 20.5/24.5/137.0 | 4.0 | 8.2/5.7 | 0.00 / 0.00 | 0.77 / 0.69 | 414 / 1529 | 0.83 | amp:0.57 charge:0.87 extend:0.54 gun:1.07 harden:0.70 mirror:0.79 repel:0.60 shield:0.82 sweep:0.78 | 11.4 |
| b | redraw the hand, once a fight | 10/3 | 0.90/0.70/0.00 | 33.5/35.5/137.0 | 2.0 | 8.1/7.9 | 0.00 / 0.00 | 0.10 / 0.11 | 457 / 545 | 0.82 | amp:0.53 charge:0.53 extend:0.49 gun:0.96 harden:0.67 mirror:0.83 repel:0.50 shield:0.73 sweep:0.91 | 10.2 |
| c | keep 1 card for next turn | 10/3 | 0.90/0.90/0.00 | 26.5/35.5/137.0 | 9.0 | 9.5/5.7 | 0.01 / 0.01 | 0.50 / 0.34 | 400 / 1088 | 0.84 | amp:0.70 charge:0.43 extend:0.51 gun:0.90 harden:0.67 mirror:0.73 repel:0.63 shield:0.81 sweep:0.83 | 10.0 |
| d | 1-energy cycle, no limit (solver: one a turn) | 10/3 | 1.00/0.70/0.00 | 30.0/37.0/137.0 | 7.0 | 7.4/12.3 | 0.01 / 0.00 | 0.39 / 0.29 | 374 / 800 | 0.80 | amp:0.48 charge:0.90 extend:0.49 gun:0.90 harden:0.55 mirror:0.79 repel:0.58 shield:0.74 sweep:0.70 | 11.7 |
| e | hand 6, no move (my extra: the plain lever) | 10/3 | 1.00/1.00/0.00 | 18.5/21.0/136.5 | 2.5 | 7.8/8.0 | 0.01 / 0.02 | 0.00 / 0.00 | 864 / 864 | 0.77 | amp:0.51 charge:0.76 extend:0.37 gun:0.87 harden:0.54 mirror:0.67 repel:0.54 shield:0.70 sweep:0.79 | 11.5 |

- **Swap (a, shipped):** the only move that cuts both the loss and the hand luck for a careful player: GREEDY 39.0 ->
  24.5 HP lost, spread 7.0 -> 5.7, and it stays a choice (GREEDY swaps on 0.69 of turns without seeing the deck; BEST,
  which sees the draw, on 0.77). The cost is decision load: a turn has about 3.7x the distinct lines (414 -> 1529) and
  the BEST-GREEDY gap narrows (7.5 -> 4.0: the swap rescues the careful one-turn player more than the planner).
- **Redraw once a fight (b):** used on 0.1 of turns; GREEDY 35.5, spread 7.9: it saves one bad hand, not hand luck.
- **Keep 1 (c):** GREEDY 35.5, spread 5.7 (as low as the swap), the widest gap (9.0: what to keep is a plan), used on
  0.34-0.50 of turns. A good second choice if the swap feels like too much help.
- **1-energy cycle (d):** a slice's energy for a redraw of one card rarely pays (GREEDY 37.0) and widens GREEDY's spread
  (12.3). Worse than no move for a careful player's luck.
- **Hand 6 (e, my extra, a plain lever):** the strongest cut (GREEDY 21.0) but no decision, the gap collapses (2.5) and
  lines double (864): a lever, not a mechanic.
- No hand on these seeds was dealt without a slice card (the opening GUN and 11 slice cards of 20); the floor's job is
  done by the swap when it happens. All of a-e keep RANDOM at 0 wins.

### DECOY and DRAW (main deck + the shipped swap, 10 seeds beam 2)
| try | change | seeds/beam | win best / greedy / random at 45 | lost best / greedy / random | gap | spread best / greedy (sd) | no slice dealt / none installed | move used best / greedy | lines per turn (plays / with move) | buff turns | play rate (BEST) | turns |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a2 | main deck + swap (the base) | 10/2 | 1.00/1.00/0.00 | 20.0/24.5/137.0 | 4.5 | 8.7/5.7 | 0.00 / 0.00 | 0.70 / 0.69 | 383 / 1423 | 0.82 | amp:0.56 charge:0.83 extend:0.59 gun:1.06 harden:0.57 mirror:0.78 repel:0.55 shield:0.80 sweep:0.96 | 11.2 |
| dec1 | +2 DECOY (1 energy, absorbs all) | 10/2 | 1.00/1.00/0.00 | 21.0/27.0/130.5 | 6.0 | 5.4/4.6 | 0.00 / 0.00 | 0.82 / 0.71 | 484 / 1808 | 0.73 | amp:0.57 charge:0.91 decoy:0.88 extend:0.45 gun:1.03 harden:0.33 mirror:1.05 repel:0.53 shield:0.81 sweep:0.80 | 11.3 |
| dec2 | +2 DECOY (2 energy) | 10/2 | 1.00/1.00/0.00 | 25.5/32.0/136.5 | 6.5 | 6.1/5.6 | 0.00 / 0.00 | 0.81 / 0.72 | 375 / 1328 | 0.76 | amp:0.59 charge:1.00 decoy:0.38 extend:0.43 gun:1.01 harden:0.53 mirror:0.80 repel:0.58 shield:0.84 sweep:0.96 | 11.0 |
| draw | +2 DRAW (0 energy, draw 2) | 10/2 | 1.00/1.00/0.00 | 15.5/20.5/140.0 | 5.0 | 4.7/10.8 | 0.02 / 0.00 | 0.82 / 0.67 | 615 / 2612 | 0.91 | amp:0.65 charge:1.13 draw:1.16 extend:0.52 gun:1.14 harden:0.63 mirror:1.00 repel:0.83 shield:0.84 sweep:1.20 | 12.3 |
| harden2 | HARDEN +2 HP (tester: never changed an outcome) | 10/2 | 1.00/1.00/0.00 | 21.0/23.5/137.0 | 2.5 | 7.3/5.5 | 0.00 / 0.00 | 0.71 / 0.69 | 390 / 1471 | 0.81 | amp:0.60 charge:0.74 extend:0.61 gun:1.06 harden:0.55 mirror:0.70 repel:0.67 shield:0.78 sweep:0.84 | 11.7 |

- **DECOY at 1 energy (pool):** absorbing every hit makes it live (played 0.88 of the times held, not dominant), but the
  loss does not drop (BEST 21.0 vs 20.0, GREEDY 27.0 vs 24.5) and the gap widens a little (6.0): it trades a SHIELD's
  second turn for one big stack. **At 2 energy** it is played 0.38 and the deck loses more (BEST 25.5): dilution. So 1
  energy; it is in no shipped deck (it would replace a SHIELD and change little; the designer may want it in one).
- **DRAW 0 energy, draw 2 (pool, not shipped):** played whenever held (1.16 per copy held: it draws more DRAWs) and a
  quarter off BEST's loss (15.5 vs 20.0): dominant, and GREEDY's spread doubles (10.8, a DRAW chain or not).
- **HARDEN +2 HP (tester: HARDEN never changed an outcome):** no change (played 0.55 vs 0.57, same loss). HARDEN stays
  +1 at 0 energy; it is a small free plug, as the tester said.

### Decks and HP (beam 0, 20 seeds; GREEDY is the careful-human stand-in)
| deck | GREEDY HP lost (sorted, seeds 1000-1005) | RANDOM lost | GREEDY swap use | GREEDY wins at the old HP | **new HP** | GREEDY wins at new HP |
|---|---|---|---|---|---|---|
| main | 15 20 20 25 25 30 (and 26 fights with the 10-seed runs: 0.73 at 26-30, 0.92 at 31-34) | 110-150 | 0.64 | 1.00 at 45 | **32** | 0.92 (26 fights) |
| shields | 30 35 35 35 40 50 | 120-170 | 0.49 | 0.83 at 48 | **42** | 0.83 |
| tempo | 5 15 20 20 25 30 | 120-150 | 0.60 | 1.00 at 33 | **30** | 0.83 |
| guns | not run (the study was cut to three decks) | | | | **30** (judgment) | |

- With the swap, 45 HP made the main deck a free win for GREEDY (1.00); the testers' complaint was about the old
  fight without it (GREEDY 0.75 at 45, the testers lost 3 of 6 with lethal dead hands). Aim: GREEDY 0.75-0.85.
- Losses come in steps of 5 (an empty socket), so the window often falls between two HPs. **Main 32** takes the upper
  step (GREEDY 0.92 on 26 fights; 30 would be 0.73): the testers play worse than GREEDY and felt the HP tight.
  **Shields 42** (0.83; it loses more than main even with the swap), **tempo 30** (0.83). **Guns 30** is a judgment
  (two under main, as in PROTO2f), not measured. All four are provisional (6-26 fights).

### No-words read, main deck (16 boards, every word hidden, Batch, `proto_slice_quiz.py --g`, $0.76 of the $1.0 cap)
The PROTO2f questions plus (l) which sockets hold a DECOY and (m) whether the swap was used this turn. Boards 1, 4, 7,
10, 13 hold a DECOY in front of an INNER drone; the even boards have the swap used.

| model | a gun damage | b hit | c sockets after | d HP lost | e next ring | f heavy | g expires | h AMP area | i EXTEND area | j HARDEN | k MIRROR to | l DECOY | m swap used | all |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| haiku | 85 % (82/96) | 92 % (45/49) | 97 % (93/96) | 88 % (14/16) | 94 % | 88 % | 62 % (10/16) | 94 % | 88 % | 100 % | 100 % | 100 % (16/16) | 94 % (15/16) | 91 % |
| sonnet | 91 % (87/96) | 98 % (48/49) | 100 % (96/96) | 94 % (15/16) | 88 % | 94 % | 62 % (10/16) | 100 % | 94 % | 94 % | 94 % | 100 % (16/16) | 100 % (16/16) | 94 % |

DECOY reads perfectly (both 100 %, and every hit on it graded "absorbed" in (b)); the swap's dot reads 94 / 100 %.
The weak item is still (g), the expiry list (62 / 62 %), as in PROTO2e-f.

## PROTO4 item D (2026-11-05): DECOY into a shipped deck
Designer 2026-11-05: "Yes add decoy" (DECOY, 1 energy, absorbs every hit on its socket this END TURN, then goes).
A small study, GREEDY only (beam 0: a careful human with the shipped swap), 6 seeds (1000-1005), one run at a time
through `tools/run_solver.py` (60 s a seed, 1.01 GB peak). Losses step by 5 (an empty socket costs 5).

| deck | change | GREEDY lost | GREEDY losses (sorted) | GREEDY win at the deck's HP | RANDOM lost |
|---|---|---|---|---|---|
| shields (HP 42) | none (base) | 37.5 | 30, 35, 35, 35, 40, 50 | 0.83 | 136.7 |
| **shields** | **+1 DECOY (shipped)** | **32.5** | 15, 25, 30, 40, 40, 45 | **0.83** | 127.5 |
| shields | +2 DECOY | 36.7 | 25, 30, 40, 40, 40, 45 | 0.83 | 125.8 |
| main (HP 32) | none (base) | 22.5 | 15, 20, 20, 25, 25, 30 | 1.00 | 136.7 |
| main | +1 DECOY | 25.8 | 10, 20, 25, 30, 35, 35 | 0.67 | 131.7 |

- **Shipped: 1 DECOY in the shields deck (18 cards), HP 42 kept.** It fits the block-and-hold theme, takes 5 HP off a
  careful player's mean loss and keeps the win rate (0.83); a second copy dilutes the deck (36.7). In main it dilutes
  (one fewer GUN / SHIELD draw on average: 25.8, wins 0.67), so main stays as it was. The spread widens with the DECOY
  (a well-timed one saves a stack of hits; a badly timed one is a wasted card). 6 seeds: a provisional call.
