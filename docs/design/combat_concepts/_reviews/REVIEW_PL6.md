VERDICT: Shifting Waves E5 is a novel combat whose numbers are honest: every number I checked matches the sim. But on the plate a player still cannot tell which ring a unit is on without hovering (1 of 4 landings right in my test). The on-screen bill does not add up either (62 raw against 33 taken + 19 absorbed). So it reads as a puzzle you solve through the chips, not through the board.

# REVIEW PL6: Shifting Waves E5 reference plates (fresh critic, round PL6)

Reviewer: fresh critic, no earlier review or scoreboard opened. Time-boxed to about 50 min.
Reference screenshots: **fallback `D:/rc_tmp/combat_critic/refs/` was used** (Steam store shots, see its SOURCES.txt). Fresh downloads need user consent, so none were fetched.

## 2. Scores

| letter | score | one-line reason |
|---|---|---|
| W what / why / when | 6 | The header bill and "if you end the turn now" line say what and when. Why a sector gets its chip (which unit, from which ring) needs a hover. |
| P predictability | 7 | preview == resolve (selftest PASS), and the lane chips and the next-turn rows are exact. But ring depth is unreadable at rest (1/4 landings), 62 raw is not 33 + 19, and "24→10" hides the lost growth. |
| N no-words | 5 | Cold read: rotating rings hit my wedges, and three rows compare choices. I could not tell the meaning of the 0..5 cells, the green total, the eye/lock row, or which ring each unit is on. |
| D decision depth | 6 | Census (E5 chosen): real choice 49 %, forecast changes the line on 32 % / 30 % of turns, lookahead 73 % vs greedy 62 % (an 11-point gap), every card at 6 % or more of best lines. Stall is near-dead at 6 % (lookahead). |
| C consequences | 6 | The p3 replay strip (FIRE / MEND / LAND / BURN / END), the slice "was" tags, Trace → Heat and carried slice HP are good. HP taken per turn is 9.3 % (census MISS, target 10 % or more), so the threat stays soft. |
| **/50** | **30** | |
| Novelty | 8 | A code-base wheel against a printed, shared-rotation wave of rings, with two levers (turn the tower or bend the wave). I know no shipped equivalent. |
| **/60** | **38** | |
| S screen read | 5 | 9 chips on the wheel plus 3 stacked lanes in an iso view. At 320 px the board is one glow (cohesion sheet). |
| Fit | 7 | Netrunner packets and worms spiralling into a code base suits Solace / REBEL_CELL. |

## 3. What works / biggest flaw / number checks

**Works**
- One rim chip per landing sector, with slots in lane order (solid / pink / dashed). It is the single best read on the board. The top-right "◆32 ■24 ■24" on s1 tells me s1 takes three hits over three turns.
- The per-ring slide bands (+2, +4) plus the 3-cell schedule (2 / 2 / 1) make the sector arithmetic easy. I got the sector right for all 4 units in step 3.
- p2's "preview both ways" table (no Twist -49, +1 -24, -19 for -1) is a real decision on one screen. It is the strongest "why" in the set.
- The p3 replay strip with its coloured phase tabs is clear and matches the log.
- Shield holds at 1 vs broken (x 0) reads side by side.

**Biggest flaw: ring depth is not readable at rest.** Every landing time depends on which of the three rings a unit is on. In the semi-iso camera the rings are foreshortened, the drones' halos straddle ring borders, and the unit carries no depth marker. The lane style (solid / pink / dashed) exists on the chips but not on the units, so the chip and its source unit do not visibly match. I misread 3 of 4 units' rings (step 4).

**Second flaw: the bill does not close.** The header shows "RAW LAND 62", but the sim's raw landing after the guns is 52: the Jammer (10) is shot dead by BURST s0 (`preview raw 52`). 52 - 33 taken = 19 absorbed matches the chips, so 62 is the odd one out. The panel_alt makes it worse ("62 raw lands → you -33"). The same issue shows in "24→10". The sim is right: 20 base and growth, no growth because the unit was hit, -10 for 5 HP lost. But the chip reads as "24 minus 14", and the legend says "-2 per HP lost", which a player cannot square with a 5-damage TURRET.

**Number checks** (scripts `dump.py`, `next.py`, `guns.py` in this folder; outputs in `dump_s4t2.txt`)

| # | claim on plate | sim | result |
|---|---|---|---|
| 1 | p1 you -33, absorbed 19, base -11 (repair 3), -14 to units | taken 33, raw 52 (52-33 = 19), slost (11, 3), dealt 14 | PASS |
| 2 | s1 rim chip ◆32 ■24 ■24 (now / +1 / +2) | landing k0 s1 Payload 32; k1 s1 Packet 24; k2 s1 Packet 24 | PASS |
| 3 | "24→10" at s4 (+1 lane) | ring 1 s2 Packet, TURRET 5 → hp 3, hit 10, lands s4 | PASS (number), misleading (form) |
| 4 | p2 next turn -49 (5) / -24 (10) / -19 (11), base -4 | twist 0: 49 / abs 5 / slost 4; +1: 24 / 10; -1: 19 / 11 | PASS |
| 5 | header RAW LAND 62 | raw after guns 52 (Jammer killed); 62 is the pre-gun sum | FAIL (presentation) |
| 6 | p2b worm ring 2 s0 path 0 → 2 → 4, "20 on BURST" | hover_path [(2,0),(1,2),(0,4)], k2 s4 Worm 20 | PASS |

Prototype: `play.py --selftest --rules D4_E5` PASS (preview == resolve every turn, 3 seeds). I took `--shot` captures on seeds 4 and 11 (`shot_s4.png`, `shot_s11.png`, turn 1 only). frames_spin.py does use `sim.unit_hit` at lines 350 / 361 / 515, so the README note that play.py is not updated for V1 is stale. Extra measurement (`guns.py`, 40 seeds, passing policy, 119 turns): 17.7 % of ring 1-2 units are wounded or killed by the guns each turn. So about 1 back-ring unit in 6 has a chip number that differs from its "base + growth" read. A this-turn step of 0 happens on 33 % of turns.

## 4. Step-3 landing test (p1, no hover, then checked against sim.py)

Method: I read the schedule (+2 / +2 / +1), so ring 1 lands at sector + 2 next turn and ring 2 at sector + 4 in two turns. For each unit I judged its sector and ring from the board only.

| unit (screen position) | my read | sim truth | result |
|---|---|---|---|
| Packet, upper left, outer of the pair | ring 2, s5 → s3 in 2 | ring 1, s5 → s1 next turn (24) | MISS (ring) |
| Packet, upper left, inner of the pair | ring 1, s5 → s1 next turn | ring 0, s5, lands now on REPAIR (20) | MISS (ring) |
| Packet, right-lower | ring 2, s2 → s0 in 2 | ring 1, s2 → s4 next turn, wounded to 10 | MISS (ring; the 10 is only on the chip) |
| Worm, right-lower, outer | ring 2, s2 → s0 in 2 | ring 2, s2 → s0 in 2 (20) | HIT |

**1 of 4 from the board alone. Sector reads were 4/4; ring-depth reads were 1/4.** Once I used the rim chips as an answer key (a pink ■24 on s1 means some packet now at s5 on ring 1), I could back-solve all four. That is reasoning from the result to the unit, not reading the unit. Shared rotation plus non-negative steps did make the arithmetic trivial. What remains is depth perception in the iso view. Wounds add a second, smaller miss: the hit the unit will land is not on the unit, only on the chip.

## 5. Parity list and sheets

Sheets: `D:/rc_tmp/combat_critic/critic_pl6/sheets/sheet_p1_vs_itb_balatro.jpg` (p1 | itb_1 | balatro_1 | itb_3) and `D:/rc_tmp/combat_critic/critic_pl6/sheets/sheet_p2b_vs_itb_balatro.jpg` (p2b | itb_4 | balatro_3 | itb_5).

- **Into the Breach, threat on the tile.** Its danger tiles and numbered attack order sit on the target cell, and a unit's intent is attached to the unit. Ours puts the threat on the rim chip, but the source-unit link is hover-only. Gap: add a static link from unit to chip slot.
- **Into the Breach, one view, one depth.** ITB's iso grid has one height level per tile. Ours has three wave rings in iso with no depth marker on units. Gap: show depth on the unit (see plate change 1).
- **Balatro, the bill is one block.** Chips × Mult sit in one big labelled panel. Our header chips are spread across the top bar, and the panel_alt is closer to Balatro.
- **Balatro, low clutter.** Its play area holds 5-8 cards and one number. Our wheel holds 9 chips + 3 schedule cells + bands + tethers. On S we sit about 2 points below both references.
- **Matched or better:** the p3 phase-tabbed replay strip is as clear as ITB's attack-order numbers, and p2's both-ways preview table has no equal in either reference.

**Header chips vs p1_decide_panel_alt:** the **panel reads better**. It names each number (DEAL / YOU / BASE / ADJUSTER), gives "60 → 27 HP", and states the Adjuster outcome, which the header chips omit. It also stays legible at a squint. The header chips win only on being close to the HP dial. Recommendation: take the panel, but anchor it at the left under the HP dial, and fix its "62 raw lands" line (see flaw 2).

## 6. Changes that would most raise the score (no second layout of the wheel)

**Plates**
1. **Show ring depth on the unit.** Give each drone a base ring in the lane style its chip slot uses: solid red (lands now), pink outline (+1), dashed (+2). Optionally add 0 / 1 / 2 tick pips under the HP bar. Units and chip slots then match without a hover. Expected effect: P +1, N +1, W +0.5.
2. **Make the bill add up.** Show RAW LAND as the post-gun 52, or as "62 − 10 shot = 52". Change the wound chip from "24→10" to a struck growth caret plus "20 → 10" (or "24 → 10" with a tiny "−4 growth −10 wound" on hover only). Expected effect: P +0.5, W +0.5.
3. **Static faint links from the +1 / +2 chip slots to their source units** at rest. Thin and lane-styled, like the p2b yarn but drawn at 30 % and only for back rings. Then switch to the panel bill. Expected effect: W +1, S +0.5. Chip count stays the same; these are lines, not a grid.

**Rules**
1. **Raise per-turn pressure to the 10-12 % band** (census MISS at 9.3 %). Examples: Adjuster strikes 12 / 18, or Payload weight 15 → 20. Consequences then bite and the 11-point lookahead gap should widen. Needs a census.
2. **Rework Stall** (6 % of lookahead best lines, the deadest card) into a shared-rotation lever: "the wave does not turn this turn (this turn's step becomes 0)", 2 RAM / Trace 2. It fits the one-shared-rotation ruling and adds a third schedule lever beside Twist ±1, which p2 shows already swings 25-30 HP. Expected effect: D +1. Needs a plan-cap check (current cap is hit on 53 of 674 turns).

## 7. Ceiling (unlimited polish, rules as they are now)

| letter | ceiling | what caps it |
|---|---|---|
| W | 8 | Why a sector gets hit is a two-step modular sum across three rings, which can be shown but not glanced at. |
| P | 8 | Depth in an iso view plus wound arithmetic. Exact preview keeps it high. |
| N | 6 | Step sums and the wound rule cannot be shown as glyphs; a first-time player needs the legend. |
| D | 7 | 6 sectors × steps {0, 1, 2}; real choice is 49 %. Census-bound, not polish-bound. |
| C | 7 | 9.3 % HP taken per turn; slice HP carry-over is abstract. |
| **/50** | **36** | |
| Novelty | 8 | Already distinctive. Only a rule twist could raise it. |
| **/60** | **44** | |

## 8. Unverified
- Deutan / 320 px legibility: I only glanced at cohesion_sheet.jpg and did not test it.
- Seed 11 prototype numbers: shot taken, not checked line by line.
- Census figures were taken from census.md / wavestat.json, not re-run.
- p3 resolve numbers (Firewall + Nudge + Pull line): not recomputed; I relied on the PLATES.md check.
- Whether the Twist-in-hand swap (p2, p1_nowords) is a draw that can happen on seed 4: not checked. Its next-turn numbers were verified with a forced twist (check 4).

## Files
- This review: `D:/rc_tmp/combat_critic/critic_pl6/REVIEW_PL6.md`
- Cold N note: `D:/rc_tmp/combat_critic/critic_pl6/N_note_cold.txt`
- Scripts and outputs: `dump.py`, `dump_s4t2.txt`, `next.py`, `guns.py`, `selftest.txt`, `shot_s4.png`, `shot_s11.png`, `sheets/` (all in `D:/rc_tmp/combat_critic/critic_pl6/`)
