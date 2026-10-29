# Combat concepts: scoreboard

A fresh Opus critic scores each round. No critic sees earlier reviews or scores. The rubric is the raid loop's,
unchanged so scores compare (1-10 per axis; 7 = "a good shipped game does this about this well"):
1. **W** — what / why / when.
2. **P** — outcome predictability.
3. **N** — no-words test (scrambled frames, `--scramble`).
4. **D** — decision depth.
5. **C** — consequences felt.

Also **S** (spectacle), **V** (visuals vs AAA) and **Fit**. Full reviews are in `_reviews/`. Frames and third-party
references stay out of the repo, in `D:/rc_tmp/combat_critic/` (`base/`, `base_scr/`, `story/`, `refs/`).

Designer scope (DECISIONS 2026-10-26 "Combat critic loop: design levers opened"): wheel geometry, layers, layout
and resolution order are levers. Random-then-known (checkpoints at random events), simultaneous numeric resolution
and preview = resolve stay.

## Calibration (`_reviews/COMBAT_CALIBRATION.md`, fresh critic, Steam store screenshots)

| Game | W | P | N | D | C | /50 | S | V | Fit |
|---|---|---|---|---|---|---|---|---|---|
| Into the Breach | 10 | 10 | 7 | 9 | 8 | 44 | 5 | 6 | 10 |
| Balatro | 8 | 8 | 8 | 8 | 10 | 42 | 9 | 7 | 10 |
| Slay the Spire | 8 | 8 | 7 | 8 | 7 | 38 | 6 | 6 | 9 |
| Inscryption | 7 | 8 | 7 | 7 | 8 | 37 | 7 | 8 | 10 |
| Slice & Dice | 8 | 8 | 7 | 8 | 6 | 37 | 4 | 5 | 9 |
| Wildfrost | 8 | 7 | 7 | 8 | 7 | 37 | 6 | 7 | 9 |
| Dicey Dungeons | 8 | 9 | 6 | 6 | 6 | 35 | 5 | 7 | 8 |
| Monster Train | 6 | 6 | 6 | 8 | 7 | 33 | 7 | 7 | 8 |
| **REBEL_CELL (main a3cd3000)** | 6 | 8 | 6 | 6 | 5 | **31** | 4 | 6 | 7 |
| Luck be a Landlord | 5 | 4 | 6 | 5 | 7 | 27 | 6 | 4 | 9 |

The reference median is 37/50.

## Round B0: baseline (main a3cd3000; review_pack combat screens + storyboard; `_reviews/REVIEW_B0.md`)

| Build | W | P | N | D | C | Total | S | V | Fit |
|---|---|---|---|---|---|---|---|---|---|
| Main | 6 | 6 | 6 | 4 | 5 | **27** | 5 | 7 | 7 |

Both critics agree on where the points go: D is capped by the rules, and C by missing impact.
- **D:** with full preview and spin cards that reach most ticks, the best line is found by scanning. Turn 1 deals
  five rotation cards. Good and Perfect both pay 1.0×. Three identical SHIM slices tie many landings.
- **C / S:** no hit pop on the target. The aftermath is one small "LAST TURN" line. The boss has 1638 HP against
  hits of 6-24.
- **W:** the resolve order (defense, offense, statuses) is never shown.
- **P:** the preview matches the result wherever it was checked (12 − 3 = 9, 6 PERFECT ×2 = 12, 12 − 5 = 7). But
  slice values disagree with the outcome when the multiplier isn't drawn (inner ring ×2, Perfect retrigger, WEAK).

### P1 (B0 critic, checked where marked)
- **Checked:** the legend says "a CORRUPTED slice bites RAM" (`scripts/ui/kit/combat_legend.gd:62`). The bite was
  retired (DECISIONS Q36/Q37, N9). The −2 at SEND IT comes from the Billing Daemon drain, which nothing on screen
  names.
- **Checked, doc drift:** GDD 2.9 still gives CORRUPTED as 3 self-damage and −1 RAM. The codex and DECISIONS say
  RAM costs double. The designer decides how the GDD is updated.
- Slice value vs result with no multiplier shown (start, after, ring_busy, boss_p2).
- combat_resolving: the PERF and WEAK tags are drawn on top of each other. combat_refused: the RAM header runs
  together, and the toast covers chips. boss_p2: a stray "6" is fused onto the HP readout.
- The RAM split between card cost and drain is not shown (−2 THIS PLAY vs chip RAM −1).
- The boss phase change between p2 and p3 can't be seen.
- **Calibration critic:** the hover card covers our own chips. The breakdown for last turn sits beside this turn's
  preview. NULL reads "1/0". The clutter-frame chip row runs off the right edge.

### Rule barriers (B0) to measure in the census
| # | Barrier | Lever | Measure |
|---|---|---|---|
| B1 | Full preview + wide reach → scan for the best line | less reach; an order that matters | share of turns with one dominant line; Pareto lines per turn |
| B2 | Good = Perfect = 1.0× | tiers 1.5 / 1.0 / 0.5 | how often the best line changes |
| B3 | Respin + block expiry erase position | keep the player rotation; respin the enemy only | 2-turn line value over greedy; win rate on / off |
| B4 | Identical SHIM slices tie landings | distinct slice values | distinct outcomes reachable per turn |
| B5 | Fixed, hidden simultaneous order | visible, changeable order | how often the best line flips under another order |
| B6 | T4 boss 1638 HP vs 6-24 hits | HP / output scale | turns-to-kill per tier with the expected deck |

Other levers both critics raised: Slice & Dice lock-and-reroll; at least one non-rotation card in the opening hand;
Into the Breach-style stage badges; a Balatro-style per-side breakdown strip with a count-up at resolve.

## Overnight run 2026-10-26/27 (designer mandate: full freedom on this branch; main untouched)

### Census (tools/combat_lab, real content, Solace breaker T1-4, seeds 3000..3009, depth-3 exhaustive turn search)
| Variant | real_choice % | outcomes/turn | best−2nd | bot win % | bot HP lost |
|---|---|---|---|---|---|
| base | 19.1 | 73 | 9.0 | 77.8 | 23.8 |
| tiers_15 (Perfect 1.5×) | 24.9 | 74 | 13.3 | 83.8 | 19.4 |
| distinct_values (SHIM 4/6/8) | 23.4 | 80 | 12.3 | 77.0 | 23.7 |
| keep_rotation | 23.1 | 71 | 8.7 | 77.0 | 24.4 |
| low_reach | 18.4 | 65 | 14.8 | 70.0 | 29.9 |
| order_visible_swap | 15.0 | 73 | 13.2 | 79.0 | 22.3 |
| deck_mix (2 Jolt → Firewall, Static Shock) | 22.4 | 80 | 10.8 | 80.0 | 20.4 |
| rp1 (tiers_15 + distinct) | 27.5 | 79 | 15.3 | 83.2 | 19.8 |
| rp1_deck | 31.6 | 86 | 14.2 | 84.5 | 16.8 |
| **rp1_deck_hp125 (chosen: RP1)** | **31.5** | — | 12.8 | 82.0 | 19.0 |

Heuristic lookahead-2 vs greedy on base: 89.8 % vs 77.8 % wins. Ties: 70 % same slot and tier (equivalent paths),
16 % enemy-side only, 8 % equal slices on different slots. Enemy HP barely moves the win rate (losses come from spikes).

### Round R1 (P1 fixes + order badges, hit pops, turn ledger, aftermath, LETHAL; `_reviews/REVIEW_R1.md`)
| Build | W | P | N | D | C | Total | S | V | Fit |
|---|---|---|---|---|---|---|---|---|---|
| 24b15366 | 6 | 7 | 5 | 4 | 5 | **27** | 6 | 6 | 7 |

Presentation alone moved P and S up a point but brought new number contradictions (lethal "12 − 3 = 1" clamp; ×2 ring
factor read as a tier factor; block under three names; RESIST in the damage row; RAM preview vs result). D stays 4:
the critic names the same rule barriers as B0 (flat precision, full respin, one-turn block, spin-only verbs, boss economy).

### RP1 (rules, merged 175dc00f) and P1b (numbers and words, ee79977d)
RP1: player Perfect 1.5×, equal slices spread −2/0/+2 (Breaker SHIM 4/6/8), 2 Jolt → Firewall + Static Shock in
rotation-heavy decks, enemy HP ×1.25. Real-rules census: real_choice 31.7 % (was 19.1), bot win 82 %.

### Round R2 (RP1 + P1b; `_reviews/REVIEW_R2.md`)
| Build | W | P | N | D | C | Total | S | V | Fit |
|---|---|---|---|---|---|---|---|---|---|
| ee79977d | 6 | 6 | 5 | 5 | 6 | **28** | 5 | 6 | 8 |

D 4 → 5, C 5 → 6. P1s now: RAM regen derived as a remainder (wrong), three RAM numbers in one frame, overkill REPEAT
tag vs chip, enemy slices print base values but land ×2.2, aim line covers the preview, result card covers wheels.
Critic's D barrier: perfect information + exact preview = one forced line; asks for plan-ahead (momentum, 2-turn
commitments).

### Census round 2 (carry-over levers, on RP1)
| Variant | real_choice % | decided_before_act % | bot win % | HP lost |
|---|---|---|---|---|
| rp1_deck_hp125 | 31.0 | 1.3 | 82.0 | 18.9 |
| block carry 50 % / 100 % | 31.3 / 31.8 | 1.3 | 82.2 / 83.0 | 18.7 / 18.2 |
| enemy drift ±3 (no respin) | 28.8 | 1.7 | 83.1 | 17.1 |
| **player keeps rotation (RP2)** | **43.0** | 8.6 | 84.1 | 18.1 |

RP2 real rules (984e2719): real_choice 40.2 %, bot win 81.5 %. Merge with P1b pending (combined test failures).

### Designer idea (2026-10-27 morning)
"StS is a puzzle each turn too; it needs planning ahead and has draw randomness. Our enemies aren't scary enough to
plan ahead for, and the respin makes planning hard. Consider enemies that move predictably, with our spinner the
random one." Census round 3 tests it (inverse variants, scarier enemies, a two-turn planning metric).

## Divergence round D1 (designer 2026-10-27: 6 spinner + 6 hacking concepts, low-fi, no S/V; `D1_CONCEPTS.md`)
Python sim + flat frames per concept in `D:/rc_tmp/combat_concepts/<id>/`; two fresh critics, each also scoring the current game.

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| **S4 Charge and Release** | 8 | 7 | 6 | 7 | 8 | **36** | 7 | 7 |
| **H2 Packet Lanes** | 8 | 7 | 5 | 7 | 7 | **34** | 7 | 4 |
| H5 Signal Routing | 7 | 7 | 5 | 6 | 7 | 32 | 9 | 8 |
| H1 Subnet Grid | 8 | 7 | 6 | 5 | 6 | 32 | 6 | 3 |
| S6 Build the Wheel | 8 | 6 | 4 | 6 | 7 | 31 | 6 | 6 |
| H3 Exploit Chain | 7 | 8 | 5 | 5 | 5 | 30 | 6 | 4 |
| S1 Telegraph Orbit | 8 | 7 | 5 | 4 | 5 | 29 | 7 | 5 |
| S3 One Shared Wheel | 5 | 6 | 4 | 7 | 7 | 29 | 7 | 9 |
| current game (anchor, S critic / H critic) | 6 / 5 | 8 / 7 | 5 / 5 | 5 / 5 | 5 / 5 | 29 / 27 | 8 / 7 | 7 / 8 |
| S5 Gear Train | 6 | 5 | 4 | 6 | 6 | 27 | 5 | 8 |
| H6 Bit Register | 7 | 9 | 3 | 4 | 4 | 27 | 8 | 9 |
| H4 Trace Race | 7 | 7 | 5 | 3 | 4 | 26 | 8 | 6 |
| S2 Three Reels | 7 | 4 | 6 | 5 | 3 | 25 | 4 | 3 |

Round D2 (`D2_CONCEPTS.md`): S4+, Loaded Slots (S4×S6), H2+, Contested Bus (H5×H2 + Trace/Shove).

## Round D2 (`D2_CONCEPTS.md`; fresh critic; `_reviews/REVIEW_D2.md`)
| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| **D2_C H2+ Packet Lanes** | 8 | 8 | 6 | 8 | 6 | **36** | 8 | 5 |
| D2_D Contested Bus | 7 | 6 | 4 | 7 | 8 | 32 | 9 | 8 |
| D2_A S4+ Charge and Release | 7 | 7 | 5 | 6 | 7 | 32 | 6 | 7 |
| D2_B Loaded Slots (preview bug, census missing) | 7 | 4 | 5 | 6? | 7 | 29 | 6 | 7 |
| current game (anchor) | 5 | 8 | 5 | 6 | 5 | 29 | 7 | 6 |

Sim: C real_choice 41 %, lookahead +13 over greedy, planning pays on 50 % of turns; D 59 % / +27 / 20 % (capped
search); A 21 % / +34 / 38 %. Critic's pick: **Hybrid 1 — C's lanes with D's dual-use gates and Trace → Heat**;
alternative Hybrid 2 — C's lanes fired by A's charge wheel (keeps the spinner identity).

## Round D3 (`D3_CONCEPTS.md`: both D2 hybrids + the designer's code-base tower; fresh critic; `_reviews/REVIEW_D3.md`)
| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| D3_A Lanes + Gates + Trace | 7 | 7 | 5 | 7 | 7 | **33** | 7 | 5 |
| D3_C Clockwork Tower | 7 | 7 | 6 | 5 | 7 | 32 | 7 | 7 |
| D3_D Spinning Tower | 6 | 7 | 6 | 6 | 7 | 32 | 7 | 7 |
| D3_E Shifting Waves | 6 | 6 | 4 | 8 | 5 | 29 | 7 | 8 |
| D3_B Lanes fired by the charge wheel | 6 | 6 | 5 | 6 | 4 | 27 | 6 | 6 |
| current game (anchor) | 6 | 7 | 4 | 5 | 5 | 27 | 7 | 6 |

Best per round: D1 36 (S4), D2 36 (Packet Lanes), D3 33. Two rounds without a 2-point gain: stop rule reached, ask
the designer. The anchor (current game) has scored 29, 27, 29, 27 across four fresh critics: critic noise is about ±2.
Critic's pick: **H1 — C's clockwork code-base tower + D's Lock + A's Trace → Heat**, first rule change: unhandled
packets grow each turn (printed), so waiting costs and planning two turns ahead pays.

## Round D4 (`D4_CONCEPTS.md`; one fresh critic, head to head with Packet Lanes; `_reviews/REVIEW_D4.md`)
| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| **D4_H1 Code-base Tower** | 8 | 8 | 5 | 7 | 8 | **36** | 8 | 7 |
| D2_C Packet Lanes (reference, rescored) | 8 | 8 | 6 | 7 | 5 | 34 | 7 | 4 |
| D4_E2 Shifting Waves (2nd pass) | 6 | 7 | 3 | 6 | 7 | 29 | 7 | 8 |
| current game (anchor) | 6 | 7 | 6 | 5 | 4 | 28 | 7 | 7 |

Same critic: H1 beats Packet Lanes by 2 and the current game by 8. Integration ranking: 1) H1 (ideally + Packet Lanes'
collisions and per-port incoming sums), 2) Packet Lanes as the fallback. E2 not recommended yet (4 near-dead cards,
fails no-words, short fights). Riskiest in-game proof for H1: a naive player can predict next turn's facing (clockwork
step vs Lock) against packets 2-3 turns out; and Ghost must be winnable.

## D4s: Shifting Waves, spinner-only view (designer 2026-10-27: no grid restating the wheel)
One fresh critic, same rules, two presentations (`_reviews/REVIEW_D4S.md`).

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| E2-SPIN (spinner only) | 5 | 6 | 5 | 5 | 6 | 27 | 7 | 7 |
| E2-GRID (+ ARRIVES AS grid) | 6 | 7 | 5 | 6 | 6 | 30 | 7 | 7 |
| H1 Code-base Tower (reference) | 7 | 7 | 6 | 7 | 7 | 34 | 7 | 6 |

Spinner view loses: T+2 / T+3 arrivals, per-unit hit value, the Adjuster's strike strip. Fixes named: hit number on
every unit, ring-tag hover shows that ring's landing on the rim, Adjuster's next strikes on the outer rim, rim label
overlap, legend for the firewall wedge and ring arcs. Rules: Pull / Scramble reach rings 2-3; Adjuster strike for 12 %.

## D4s2: spinner-only view after the 5 D4s fixes (fresh critic, `_reviews/REVIEW_D4S2.md`)

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| E2-SPIN v2 | 5 | 5 | 4 | 6 | 6 | 26 | 6 | 7 |
| E2-GRID | 6 | 7 | 5 | 6 | 6 | 30 | 5 | 7 |
| H1 (reference) | 7 | 7 | 6 | 7 | 7 | 34 | 7 | 6 |

Flat within critic noise (27 -> 26). Builder bug found: the unit badge drew the current hit, not the arrival hit
(legend said "on arrival"). Next view fixes: badge = arrival hit + turns-to-land; four-lane rim (T0..T3) without a
hold; per-ring rotation chevrons; collision pass; Adjuster orbit; icons on the result bars.
Rules: Pull drags the Adjuster in; Twist replaces Scramble; shields absorb 1.5 per HP; Firewall burns 2 units.


## PL1: art-pass Blender reference plates, all three concepts (designer 2026-10-27: visuals via plates, not Godot)
Plates by art-pass (`D:/rc_tmp/combat_critic/plates/`, PLATES.md); one fresh critic with Steam reference shots
(`_reviews/REVIEW_PL1.md`). S = screen read of the plate, reported apart from /50.

| Entry | W | P | N | D | C | /50 | S | Fit | Novelty | ceiling |
|---|---|---|---|---|---|---|---|---|---|---|
| tower (D4_H1) | 7 | 7 | 6 | 6 | 7 | 33 | 7 | 8 | 7 | ~39 |
| lanes (D2_C) | 8 | 6 | 7 | 7 | 4 | 32 | 8 | 5 | 4 | ~36 |
| waves (D4_E2, spinner) | 5 | 6 | 4 | 5 | 6 | 26 | 4 | 8 | 8 | ~32 |

Verdict: build the Code-base Tower (readable board + campaign carry + wheel identity). Lanes: nothing carries (C 4);
low-fi f3 and the plate's event log miss the Reroute collision and Payload kill (Dealt 52 vs 16 listed). Waves: four
rotating rings need a 13-line legend (N 4, S 4). Tower ceiling ~39 is the only one above Slay the Spire's 38.
Tower next: arrow + result chip from each landing packet into its slice; 2x port numbers, fanned stacks, icon hit lists;
readable packet HP and shield wear. Rules: reward 2-turn plans (Lock 2 turns, or a printed varying step); a broken
slice loses its ability until repaired at camp.


## PL2: Code-base Tower plates v2 (art-pass: landing arrows + chips, declutter, readable HP), fresh critic (`_reviews/REVIEW_PL2.md`)

| Entry | W | P | N | D | C | /50 | S | Fit | Novelty | ceiling |
|---|---|---|---|---|---|---|---|---|---|---|
| tower v2 (D4_H1 rules) | 7 | 7 | 5 | 6 | 6 | 31 | 7 | 7 | 7 | ~37 (~38 with its 2 rules asks) |

Flat within critic noise (PL1 33). Incoming side now reads at Into-the-Breach level; the decide screen shows nothing of
what the player deals (ghost burst beams / turret target asked for). Rules asks: varied card costs (0/1/2), player-chosen
turret target.

## Designer 2026-10-28
Lanes dropped ("reads as plants vs zombies; looking for something innovative"). Designer favors Shifting Waves and picked
**3 rings + all rings rotate together** (sim variant D4_E4). Playable Python prototypes (`play.py`) replace further critic
rounds as the main test: D4_H1 done, D4_E2 (with `--rules <folder>` for E3 / E4) in progress.


## Sim rounds 2026-10-28 (no critic; census only; playable in `play.py`)
| Variant | change | greedy | look-2 | 2-turn share | real choice | HP taken / turn | fights |
|---|---|---|---|---|---|---|---|
| Waves E3 (D4_E3) | Pull on Adjuster, Twist, shields 1.5, Firewall 2 units | 52 | 74 | 32 | 39 | 15 % | 5.4 |
| **Waves E4 (D4_E4)** | **3 rings, one shared printed rotation (designer pick)** | 64 | 82 | n/a | 43 | 13 % | 5.0 |
| Tower H2 (D4_H2) | printed +1/+2 clockwork step (P+2 0.33), Adjuster 111, Ghost 76, broken-slice carry price | 63 | 84 | 37 | 35 | n/a | 6.3 |
E3 census was stopped by the designer after ~6 h (prototype replaces it). H2: Lock 2 turns tried and dropped (two-turn
share 32 %); a break happens in 100 % of fights (2.7 per fight), so the +3 rebuild fee is the norm, not an event.
Play: `D4_E2/play.py --rules e2|e3|<folder>` (Waves, E4 view auto), `D4_H1/play.py`, `D4_H2/play.py` (Tower).


## PL3: Shifting Waves E4 plates (art-pass, 3 rings, one shared rotation), fresh critic (`_reviews/REVIEW_PL3.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E4 (D4_E4 rules) | 7 | 7 | 5 | 7 | 6 | 32 | 8 | 40 | 5 | 7 | 39 (~41 with rules asks) | 47 |

Up from PL1 waves 26 (ceiling 32 -> 39): the shared rotation fixed predictability. The blind landing test went 13 of 13
(p1 and prototype seed 7). It is now the highest /60 and the highest ceiling on the board. Biggest flaw: the 3-turn
forecast rarely pays off (fights last 4.5 to 5 turns, and a shot that doesn't kill changes nothing it lands). Rules asks:
(1) damage taken lowers what a unit lands; (2) longer fights (6 to 8 turns), and a shield that blocks survives at 1 HP.
Plate asks: sector spokes and all rim numbers; the cost of doing nothing shown before any pick; hit chips on unit bodies.
Doc defect: the rules.md "Final numbers" row (16/12/28) is stale; the sim uses 13/10/26.


## PL4: Code-base Tower v3 plates (art-pass, D4_H2 rules), fresh critic (`_reviews/REVIEW_PL4.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| tower v3 (D4_H2 rules) | 7 | 6 | 5 | 6 | 7 | 31 | 6 | 37 | 6 | 7 | 38 | 44 |

Flat with PL1 (33) and PL2 (31). It sits below Waves E4 on /60 (40) and on ceiling (47).

**Why:**
- **The H2 rule never shows.** The plate state (seed 4, turn 4) prints +1 +1 +1, so the +2 step is never on screen.
- **Packet growth is hidden.** A turret shot that doesn't kill makes the packet grow +2, and the board never shows that for
  next turn's targets.

**Landing test:** slice 4 of 4, damage 2 of 4.

**Rules asks:**
- Make the +2 step bite (P = 0.5, or one +2 guaranteed in every printed window).
- Show turret growth, or have the turret skip packets it cannot kill.

**Plate asks:**
- Restage on a +2 turn, with "lands on" glyphs.
- A LETHAL stamp.
- Truly word-free no-words plates.

**Defects:**
- The score seal leaves out Hack's 6 damage.
- The H2 `play.py` is still labeled H1, and its rules text says the Adjuster has 117 HP (H2 has 111).
- `--shot` ignores both the output path and `--seed`.


## PL5: Shifting Waves E4 plates pass 2 (art-pass: spokes, do-nothing bill, chips on units, legend tab), fresh critic (`_reviews/REVIEW_PL5.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E4 pass 2 | 6 | 7 | 5 | 7 | 7 | 32 | 7 | 39 | 5 | 7 | 38 | 45 |

Flat against PL3 (32 / 40) within critic noise. The pass fixed the PL3 asks, but the board now repeats each number up to
three times and reads as a dense instrument panel.

**Landing test:** 11 of 11. The greedy line wins 67 % on fresh seeds 101-160 (census 64 %).

**What caps it:**
- The shared rotation makes the wave one rigid body, so Twist acts almost like a reverse Nudge.
- Pull and Firewall are rarely played.
- Fights last 4-5 turns.

**Rules asks:**
- Twist turns one ring you choose.
- Steps drawn from {0, +1, +2} only.

Both need a census before they're adopted.

**Plate asks:**
- Show each number once, on the rim lane chip.
- Give each ring's slide its own band, and preview Twist in both directions; on the plate state, Twist -1 beats the +1
  shown.
- Add kind glyphs to the units.

**Doc defect:** the E3 paragraph of rules.md still lists unit hits as 16 / 12 / 28; the sim, README and plates use 13 / 10 / 26.

**Two fresh critics on E4 now converge on the rules, not the look:**
- PL3: damage taken should lower what a unit lands, and fights should be longer.
- PL5: Twist should turn a chosen ring.


## Sim round 2026-10-28: Waves E5 (D4_E5) = E4 + the critics' rules asks (fast census; playable in `play.py --rules <D4_E5>`)
| Variant | greedy | look-2 | turns g/l | HP taken / turn | real choice |
|---|---|---|---|---|---|
| E4 base (re-measured) | 64 | 83 | 5.1 / 4.2 | 12.7 % | 43 |
| V1 wounds lower the hit (-2 per HP lost) | 74 | 90 | 5.6 / 4.8 | 9.4 % | 56 |
| V2 longer fights, shield survives at 1 HP | 57 | 77 | 6.9 / 6.5 | 10.9 % | 44 |
| V3 Twist turns a chosen ring | 63 | 87 | 5.0 / 4.4 | 12.6 % | 43 |
| V4 steps {0,+1,+2} | 66 | 83 | 5.4 / 4.7 | 12.2 % | 42 |
| **E5 chosen: V1+V2+V4 + Pull 0 RAM / Firewall 4 dmg, Adjuster 33 HP** | **62** | **73** | **6.7 / 7.2** | **9.3 %** | **49** |

Card use: Pull went from 4 % to 16 % and Firewall from 8 % to 14 %; Stall is the lowest at 6 %.

Only miss: HP taken per turn is 9.3 % against a 10 % target, the trade-off for longer fights.

V3 (Twist turns one ring) is off. It made no measurable gain alone, it bends "rings rotate together", and in the
combination it pushed the plan cap from 8 % to 15 % of turns. That is a designer call if wanted.

Art-pass is restaging the plates in `plates/waves_e5/`, with the PL5 asks folded in.


## PL6: Shifting Waves E5 plates (art-pass, D4_E5 rules), fresh critic (`_reviews/REVIEW_PL6.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E5 | 6 | 7 | 5 | 6 | 6 | 30 | 8 | 38 | 5 | 7 | 36 | 44 |

This is within critic noise of PL3 and PL5 (32). Landing test: 1 of 4. Every sector was right, but the ring was misread on 3 of
4 units, because the iso camera and the halos hide ring depth. The PL3 and PL5 critics, on the flatter E4 plates, got 13 of 13
and 11 of 11. Bill defect: "RAW LAND 62" counts a Jammer the guns kill; the sim's raw landing is 52.

The critic prefers the bill panel (p1_decide_panel_alt).

**Rules asks:**
- Raise HP taken per turn to 10-12 %.
- Make Stall "the wave doesn't turn this turn" (2 RAM / Trace 2).

**Plate asks:**
- A lane-style base ring on each unit, matching its chip.
- A bill that adds up, with the wound shown as "20 -> 10".
- Faint lines from the +1 / +2 chips back to their units.


## Designer 2026-10-28: Waves E7 bones (structural, past the polish ceiling of ~36-39/50)
The critics' polish-only ceilings (36-39/50) sit below Into the Breach (~44) and Balatro (~42), so the designer set
structural bones for E7, which is built from D4_E5:
1. **Enemies against each other.** The player can force an outer unit to resolve early. Its shot passes inward through
   the inner units in its sector. Changing the resolution order is an option too.
2. **Fewer units, of different widths.** 4-6 units at a time, each 1-3 slices wide.
3. **A fixed fight shape.**
   - The remaining waves are drawn as arcs past the rim, with "Waves remaining" text.
   - The full lineup is shown up front.
   - The last wave is a climax.
   - Killing the Adjuster is optional; doing it early ends the fight with a bonus.
4. **1/2/3-star challenges, each tied to a reward type.** This is a placeholder, to be tuned in run balance.

**Not added:** a protect layer. A lost netrun already costs Heat, raid progress and possibly an operative.

**Assumed:** the build layer (wheel, cards, daemons) supplies the build depth, so the one-fight critic scores understate
it.

**Later:** a resolution-cascade animation demo by art-pass, once E7 produces real interference chains.

**Reference /60 (my estimate, Novelty at release):**

| Game | /60 |
|---|---|
| Into the Breach | ~53 |
| Balatro | ~50 |
| Slay the Spire | ~47 |
| Monster Train | ~39 |


## PL7: Shifting Waves E5 plates pass 2 (art-pass: ring pads, flatter camera, a bill that adds up, source lines), fresh critic (`_reviews/REVIEW_PL7.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E5 pass 2 | 7 | 7 | 6 | 7 | 6 | 33 | 7 | 40 | 6 | 8 | 38 | 46 |

This is the best /50 on the board so far, and it ties the best /60 (E4 PL3, 40). Ring-depth reading is back: from the
board alone the critic placed 10 of 10 units and called 9 of 9 landing sectors (PL6 got 1 of 4). It got 0 of 6 hit
numbers, though: growth, wounds and gun targets show only on the chips.

**Defects:**
- The p2 Twist table restates the wheel as a grid, which breaks the spinner-only ruling.
- That table also shows unwounded hits (24 where the sim gives 10).
- The p3 equation leaves out the -5 rider.

**Rules asks:**
- Keep 1 card (or bank 1 RAM) between turns, so the forecast is something you can plan for.
- Grow the waves over the fight until HP taken is at least 10 % per enemy turn.

E7's fixed lineup with a climax wave covers part of the second ask.


## Sim round 2026-10-28: Waves E6 (D4_E6) = E5 + damage band + Stall reworked as Hold (fast census)

| Variant | greedy | look-2 | turns g/l | HP taken g (l) | real choice | plan-capped |
|---|---|---|---|---|---|---|
| E5 (re-measured) | 62 | 73 | 6.7 / 7.2 | 9.3 % (6.8 %) | 49 | 8 % |
| Shield 4/3 + Adjuster hits 12/18 | 60 | 73 | 6.7 / 7.1 | 10.4 % (8.1 %) | 49 | 9 % |
| Hold at 2 RAM / Trace 2 | 48 | 67 | 6.5 / 6.7 | 11.8 % (9.4 %) | 50 | 9 % |
| **E6: Hold 0 RAM / Trace 1 + shield 4/3 + Packet 15** | **53** | **77** | **6.2 / 6.7** | **12.2 % (9.0 %)** | **54** | **19 %** |

**Hold:** the wave does not turn this turn. This turn's printed step becomes 0 and the schedule shifts one turn later.

**Hold cost:**
- At 1-2 RAM, Hold is never played, because it only changes future sectors.
- At 0 RAM / Trace 1 it is played on 8-10 % of best lines.
- 0 RAM is outside the brief's "1 or 2 RAM" range.
- **Open question for the designer:** is a 0-RAM card acceptable?

**Misses:** HP taken on the lookahead line is 9.0 %, under the 10 % target. The plan cap rose from 8 % to 19 % of turns.

E6's levers are offered to E7 as options.


## PL8: Shifting Waves E5, converged ART_BIBLE look (art-pass, designer's front runner), fresh critic (`_reviews/REVIEW_PL8.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E5, converged look | 7 | 7 | 5 | 7 | 6 | 32 | 8 | 40 | 6 | 8 | 37 | 45 |

Same E5 state as PL7 (33 / 40), so the new look holds the score, within noise, and Fit is 8.

**Landing test (ring and sector):** 6 of 6 on p1. The cold read on the no-words plate got 5 of 6; ring 2 reads only from its
dashed outline.

**Biggest flaw, measured over 40 seeds:** only 46-47 % of ring 1-2 units land with the sector and hit printed on the
board. Another 43-46 % are shot dead by the player's own guns first, and 8-10 % land with a different hit. The p2b hover
names as a Worm's target the BURST that will kill it. So the forecast shows where a unit lands, but not how much it hits.

**Plate asks:**
- Print each unit's outcome on it (a "dies" mark, or its wounded number).
- One glyph per unit (about 40 chips today), and light the slice each unit will hit.

**Rules asks:**
- One number per unit: hit = current HP x k.
- A kill before ring 0 refunds 1 RAM next turn.


Designer 2026-10-28: the 0-RAM Hold card (0 RAM / Trace 1) is approved to keep.


## Sim round 2026-10-28: Waves E7 (D4_E7), new bones (fast census; playable: `D4_E7/play.py`)

**What E7 is:**
- **Trigger card** (1 RAM): an outer unit resolves now, and its hit goes inward through the inner units.
- **Wide units:** 1-6 sectors wide; a 6-wide unit is a Ring, which comes in the climax only.
- **Fixed fight:** 6 printed waves, with a climax wave.
- **Adjuster:** an optional boss, 60 HP, with a ward of -4 to gun and Strike hits.
- **Outcome-aware forecast:** each unit shows its fate after our own guns. Print matches outcome on 213 units.
- **Star challenges:** 1 star for the win, +1 per challenge met.

**Census:**

| | target | E7 |
|---|---|---|
| greedy win | 50-70 % | 53 % |
| lookahead win | 70-88 % | 80 % |
| fight length | waves + 1-2 turns | 7.2 turns |
| HP taken per enemy turn (greedy / lookahead) | 10-12 % | 12.2 % / 7.8 % |
| real choice (E5: 49 %) | > 49 % | **64 %** |
| forecast value (E5: 32 %) | > 32 % | 34 % |
| Trigger use | >= 25 % | 45-48 % |
| every card | >= 4 % | lowest 9 % |

**Star reach (greedy / lookahead):**

| challenge | reach |
|---|---|
| scrap (at most 1 slice broken) | 15 / 27 |
| card (8+ Trigger hits) | 27 / 33 |
| daemon (kill the Adjuster) | 12 / 7 |
| heat (Trace <= 2) | 28 / 53 |

Chasing a challenge raises its reach to 27-60 %, at a small HP cost.

**Variants:**
- **Nudge removed:** win rates leave the band and forecast value drops, so Nudge stays.
- **Hold replacing Stall:** lookahead wins drop to 63 %.
- **Reverse:** played on 0-2 % of turns (dead).
- **V3 (Twist turns one ring):** 56 / 77; it costs headroom under the sim's search cap.

**Open questions for the designer:**
1. Adopt V3? Under a shared rotation the inner and outer waves never change alignment.
2. Stars: is the win one of the three, or a separate star (as built)?
3. Scrap challenge: keep "at most 1 slice broken" (no slice broken is met in under 5 % of fights)?
4. Hold: on top of Stall, or not used?
5. Should the HP-taken target apply to the greedy or the lookahead policy?
6. Drop Reverse?
7. Hit = current HP x k?
8. Should the climax Ring be stronger or warded?

Art-pass is drawing the E7 plates in the converged look (`plates/waves_e7/`), followed by the cascade demo.


## Designer 2026-10-28: answers on E7, which set the E8 direction

**Designer rulings:**
- **Stars:** the win is its own star, with its own rewards.
- **Challenges:** relaxed for this pass. They exist to give goals and depth; their details come in a later iteration.
- **Reverse:** dropped.
- **Hold:** replaces Stall.
- **Hit formula:** a highly reduced HP / hit count economy, shown as pips, segments or barriers rather than raw numbers,
  with defense types (shield, HP, immune) that can differ per enemy.

**My calls (delegated by the designer):**
- **Climax Ring:** sealed (immune) while it is on ring +2; from ring +1 it can be hit as normal.
- **Twist-one-ring (V3):** adopted. Under a shared rotation, inner and outer waves keep the same alignment, so the
  Trigger "line it up" puzzle needs a way to change it.
- **Damage target:** use a band per policy. Greedy (a weak player) takes 10-15 % per enemy turn; lookahead (a skilled
  player) takes 7-12 %.


**Designer 2026-10-28, damage bands by skill tier** (HP lost per enemy turn, as a share of max HP; very rough). These
replace the single 10-12 % target.

| Tier | HP lost | Sim policy |
|---|---|---|
| Best | 0-5 % | deep search |
| Great | 3-8 % | lookahead-2 (with Good) |
| Good | 5-12 % | lookahead-2 (with Great) |
| Okay | 8-15 % | greedy |
| Bad | 12-20 % | random |


**Designer 2026-10-28, E8 display:** option A for units, from the art-pass study `plates/waves_e8_repr/`:
- cream HP segments;
- 1-4 red chevrons per covered sector;
- shield = a cyan bracket, armor = a steel cap, sealed = hatching plus a padlock.

Tower slices use option H's thin green bar. My call on the designer's question: slices keep HP, but only 2 (intact /
cracked / broken). Breaking a slice is the in-fight consequence and drives the scrap star.


## Sim round 2026-10-28: Waves E8 (D4_E8), small-count economy, display A (playable: `D4_E8/play.py`, fast census)

**HP lost per enemy turn, by skill tier:**

| tier / policy | win | HP lost / turn | band |
|---|---|---|---|
| best: rollouts / wide lookahead | 67-80 % | 8.9-10.6 % | 0-5 MISS |
| good-great: lookahead-2 | 83 % | 9.1 % | 4-10 ok |
| okay: greedy | 61 % | 12.3 % | 8-15 ok |
| bad: random legal cards | 0 % | 35.8 % | 12-20 MISS |

**Other targets:**
- real choice 54 % (E7: 64 %) MISS
- forecast value 21 % MISS
- Trigger used on 44-45 % of turns
- Twist 16-22 %
- every card at least 5 %
- plan cap never hit (pruning fixed)

**Defenses:**
- Armor (Payload) is the biggest lever: without it, win rates rise 14 points.
- Shield (Jammer) rewards planning.
- The seal (climax Ring) is a read state only.

**Wounds:** hit = HP left, capped. The "-1 per HP lost" rule disarmed every unit.

**Constants:**
- Player HP 13, RAM 4.
- Units: Packet 3/3, Worm 3/2, Jammer 2+1 shield / 2, Payload 4/4 armored, Ring 1/2 per sector.
- Adjuster: 10 HP.
- Slices: 2 HP; each landing chips 1.
- Twist costs 0 RAM / 0 Trace.

**Read:** the middle tiers are on target, but small counts collapse outcomes. Real choice and forecast value fell, and
more search does not beat lookahead-2 (low skill ceiling).

**Open questions:** skill ceiling, the collapse of choice, the random-play model, growth inert on 1-wide units, and the
seal. Sign-off needed on the slice-chip rule, Payloads in normal waves, and the Ring not being a Trigger target.

Art-pass is drawing the E8 plates (`plates/waves_e8/`).


## PL9: Shifting Waves E8 plates (art-pass, converged look, display A), fresh critic (`_reviews/REVIEW_PL9.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E8 | 6 | 7 | 5 | 6 | 6 | 30 | 7 | 37 | 5 | 7 | 37 (~38 with rules asks) | 44.5 |

Down from PL7/PL8 (32-33): D is capped by the E8 census (forecast value 21 %, real choice 54 %), which E9 is fixing.
The landing test scored 11.5/16:
- This-turn landings and units shot dead read well.
- Two-turn landings missed: a 0 step reads as +1, and growth and wear are not drawn on the board.

All six number checks pass.

**Plate asks:**
- A rim landing chip per unit (hit at landing, plus turns until it lands).
- A glyph for a 0 step.
- Pink used for one job only.

**Rules asks:**
- Trigger overkill carries inward.
- Bank 1 unspent RAM.
- Make the seal matter, or drop it.


## Sim round 2026-10-28: Waves E9 (D4_E9) = E8 + Brace, soak, growth bites, sensible-novice model (fast census)

| tier | policy | win | HP lost / turn | band |
|---|---|---|---|---|
| best | lookahead-3 / rollouts (15 seeds) | 80 % | 7.5 % | 0-5 MISS |
| good-great | lookahead-2 | 87 % | 6.7 % | 4-10 ok |
| okay | greedy | 65 % | 10.9 % | 8-15 ok |
| bad | sensible novice | 17 % | 18.0 % | 12-20 ok |

**Results:**
- **Tier spread:** novice takes 18.0 % HP per turn and lookahead-2 takes 6.7 %, a clear skill spread.
- **Real choice:** 53 % (MISS).
- **Forecast value:** 22 % (MISS).
- **Card use:** Brace is played on 23-26 % of turns and Hold rose to about 20 %.

**Not adopted:**
- **Trigger overkill carry:** it makes fights harder and adds nothing.
- **RAM banking:** it doubles the plan cap and adds nothing.
- **Two Braces and the whole-landing SHIELD:** too strong (lookahead-2 wins 90-97 %).

**My calls (delegated):**
- **Seal dropped.** Guns never reach ring +2 past the inner waves, so it is inert at any Ring HP.
- **Per-slice soak kept.** The plan cap is hit on 3 % of turns.
- **Trigger tower hits don't soak.**

**Read:** the two remaining misses look like limits of the measuring, not the game.
- **Best tier:** the deeper searches don't beat lookahead-2; the difference is within noise.
- **Real choice:** soak lines fall outside the metric's 25 %-of-best window.

The designer's play test and the PL10 critic decide next. Art-pass is drawing the E9 plates in `plates/waves_e9/`.


## PL10: Shifting Waves E9 plates (art-pass, converged look, display A, hero digits), fresh critic (`_reviews/REVIEW_PL10.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E9 | 7 | 8 | 5 | 6 | 6 | 32 | 8 | 40 | 5 | 7 | 38 | 46 |

**Score:** up from PL9 (30/37). P 8 is the highest P so far.

**Landing test (4 units on p1):**
- Ring, sector, fate and turns until landing: 4 of 4.
- Hit pips: 4 of 4 counting the faint growth ghost (1 of 4 without it).
- HP that gets through each unit's block: 1 of 4.

**Number checks:** all pass, including full enumeration (3330 outcomes).

**Hero pair:** keep the digits (designer ruling, now confirmed by the critic).

**Flags:**
- The "BEST" row means the highest planner score, not the least HP taken: 63 lines take 0 HP.
- Turn 2 can be played to 0 HP on 8 of 8 seeds.
- D is capped by the census: deeper search buys nothing.

**Plate asks:**
- Draw each chip as a bezel arc over the unit's landing sectors, with diamonds for the HP that gets through.
- Make the growth chevron a solid hollow chevron instead of a faint ghost.
- Show the Adjuster as a body on its ring.
- Use a shield icon for SHIELD.
- Recolor unit bodies off magenta.

**Rules asks (untested):**
- A Trigger kill refunds 1 RAM or draws 1 card.
- Score "best" by HP first.


## Sim round 2026-10-28: Waves E10 (D4_E10) = E9 + HP-first scoring, Trigger-kill refund, harder opening (fast census)

| tier | policy | win | HP lost / turn | band | turn 2 at 0 HP |
|---|---|---|---|---|---|
| best | lookahead-3 (15 seeds) | 80 % | 9.4 % | 0-5 MISS | 53 % |
| best | rollouts (15 seeds) | 73 % | 8.8 % | 0-5 MISS | 33 % |
| good-great | lookahead-2 | 77 % | 9.4 % | 4-10 ok | 57 % (target 50 or less) |
| okay | greedy | 47 % | 13.9 % | 8-15 ok (win 50-70 MISS) | 49 % |
| bad | sensible novice | 20 % | 20.3 % | 12-20 just over | 20 % |

**Results:**
- **HP-first score:** BEST now always shows a least-HP line, but every planner gets a little worse, because dealing damage now is what keeps later landings small.
- **Trigger-kill refund (+1 RAM, cap 1):** 1.3-1.7 refunds per fight. It does not widen the gap between lookahead-2 and deeper search. Draw 1 measures the same.
- **Harder opening:** single levers left turn 2 at 0 HP on 72-80 % of seeds, because Brace and soak absorb the whole first landing.
  - Only stacked levers worked: a full-ring wave 1, pre-grown +1, and a 4-card hand.
  - They cost about 3 HP per fight, so player HP rose from 12 to 15.
- **Real choice:** 56 % on the E9 definition, 50 % on the new one (outcome-distinct lines within 1 HP). Forecast value 17 %. Plan cap hit on 2 % of turns.

**Read:**
- **Skill ceiling:** deeper search still buys nothing under either score. What is left looks forced by the draw and the lineup.
- A ceiling probably needs information that lookahead-2 cannot see: hidden or branching information, not a scoring change.

**Open for the designer:**
- turn 2 at 57 % or HP 16, or limit Brace and soak on the opening turns;
- whether the stacked opening needs a reason in the fiction;
- hidden or branching information as the ceiling lever.

**Designer ruling 2026-10-28 on E10:** turn 2 at 0 HP on 57 % of seeds is accepted. The stacked opening stays as is; a full enemy design pass later revisits it.


## PL11: Shifting Waves E10 plates (art-pass, PL10 asks done), fresh critic (`_reviews/REVIEW_PL11.md`)

| Entry | W | P | N | D | C | /50 | Novelty | /60 | S | Fit | ceiling /50 | ceiling /60 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| waves E10 | 6 | 8 | 5 | 5 | 6 | 30 | 8 | 38 | 5 | 7 | 36 | 44 |

**Score:** down from PL10 (32/40). W and D each lost 1.

**Number checks:** all 5 pass (selftest, p1 lands -> through, the BEST line and its 1690 outcomes, p2b hover, the refund).

**Landing test:** 3 of 6 read right, 2 partly, 1 missed.
- **Miss:** the Adjuster's strike and a unit's landing share slice 2. That overlap happens in 4.1 % of landing cells over seeds 1-30.
- **Plate bug:** p3 credits the refund to the Payload, but the Packet is the unit that dies.

**What caps it:**
- **D (6 at most):** deeper search buys nothing; real choice is 50-56 % and forecast value 17 %.
- **N (7 at most):** threats are drawn on the rim, three rings from the slice they hit, so the player rotates the wheel in their head.

**Critic's asks:**
- **Plates:**
  - draw each hit on a band hugging the target slice, as Into the Breach does;
  - draw the Adjuster's strike apart from units hitting the same slice;
  - cut the decorative outer rings and move the RAW / SPLIT / NEXT rows into a hover.
- **Rules:**
  - a soaked slice is jammed next turn;
  - Twist keeps its offset on later steps.

**Designer 2026-10-28: Waves rounds stop at PL11 (30/50, 38/60).** Next is the full-game cohesion critic, `docs/design/FULL_GAME_CRITIC_PROMPT.md`.
