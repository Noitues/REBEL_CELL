VERDICT: S4 Charge and Release (36) and S6 Build the Wheel (31) go forward. S4 is the only spinner where the turn is a real "cash in now or load for later against a printed enemy release" decision, with the strongest planning evidence and consequences that carry. S6 makes the enemy's whole plan visible as cards on its wheel and lets the player bank cards across turns. S3 (29) is the most novel concept and is the best hybrid donor.

Critic: fresh D1 critic, spinner set S, 2026-10-27. Sources: f2_nowords read cold first, then rules.md, f2_decide, selected f1/f4, census.md, and sim.py constants. Godot was not run.

## Scores

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| Anchor (current game) | 6 | 8 | 5 | 5 | 5 | **29** | 8 | 7 |
| S1 Telegraph Orbit | 8 | 7 | 5 | 4 | 5 | **29** | 7 | 5 |
| S2 Three Reels | 7 | 4 | 6 | 5 | 3 | **25** | 4 | 3 |
| S3 One Shared Wheel | 5 | 6 | 4 | 7 | 7 | **29** | 7 | 9 |
| S4 Charge and Release | 8 | 7 | 6 | 7 | 8 | **36** | 7 | 7 |
| S5 Gear Train | 6 | 5 | 4 | 6 | 6 | **27** | 5 | 8 |
| S6 Build the Wheel | 8 | 6 | 4 | 6 | 7 | **31** | 6 | 6 |

## Per entry

**Anchor (current game).** What works: the preview is exact, and the chips match (DEAL 0 / TAKE 7 - BLOCK 3 = 4, HP 60->56). Spin cards aimed at numbered slices make sense. Biggest flaw: the enemy wheel respins every turn, so you can only plan one turn ahead. A decision is "find the best tick this turn", and the screen has so many numbers that it hurts N (scrambled: only the wheels, HP and pink SEND IT read). Number check: WEAK 5 x0.5 -> 3 block, so 7 - 3 = 4 taken. **PASS**.

**S1 Telegraph Orbit.** What works: the enemy wheel never respins and the 3-deep strip shows its next hits. It is the clearest W of the set, and Shove changing a printed future is a good verb. Biggest flaw: there is almost never a real choice. The census gives real_choice 4% and top_vs_second 95%, and fights run long (122 HP, 13.3 turns for the greedy player). Your own wheel still respins at random, so the planning half is only on the enemy side. Cold N: two wheels, cost-pip cards and a moved red pointer read. The red chips below do not read as "next hits". Number check: Line B takes AUDIT 6 - Guard 4 (GUARD_BLK=4 in sim.py) = 2. **PASS**.

**S2 Three Reels.** What works: a slot machine reads with no words (the payline row is highlighted), and real_choice is 82%. Biggest flaw: those choices are expected-value math on random rerolls, not plans. two_turn_gain is 0.02, nothing carries between turns (Lock is barely used), the outcome is unknown at commit, and balance falls off a cliff (188 HP gives 84% greedy wins, 190 HP gives 3%). Shipped reel-builders already do this, and it fits a casino better than an intrusion. Number check: the symbol values in the frame match sim.py (ATK 3, BLK 2, SPK 1+1, AMP +2). The 26.6 / 25.9 expectations are unverified. **PASS (values)**.

**S3 One Shared Wheel.** What works: one contested wheel where every rotation trades your landing against both enemy needles. Jams persist and Swap is permanent. f2_decide shows a real trap: Line B is +5.6 now but -18.4 next turn. real_choice is 25%, the best of the deterministic entries. Biggest flaw: W. The main threat (claim counter 4/6/8/16) was added off the wheel because parity let the player dodge the wheel. "jammed" is used both for "lands on a dead slice, nothing happens" and for "JAMS a slice". Cold, a 12-slice wheel with 3 needles and X marks is noise (N 4). Number check: Line B deals SPK 3 + Strike 4 = 7 and takes counter 8 - (Guard 4 + SPK 3) = 1. Line A takes the counter's 8. **PASS**.

**S4 Charge and Release.** What works: the needle stays where you leave it and every slice it enters charges. SEND IT forces "fire now x1 vs load for later", raced against a printed RELEASE countdown, and the T+1/T+2/T+3 intent strip is exact. It has the best planning evidence: two_turn_gain 5.09 (43% > 3) and greedy 68% vs lookahead 96%, the largest skill gap. Biggest flaw: the hand is almost all "move N" cards (Surge x4, Lunge, Reverse), so card identity is thin. Charge is shown as tiny white bars, and real_choice is only 12%. Card dimming is inverted: the lit cards are the unplayed ones. Number check: Line A Surge, Surge lands on DEFRAG 6, then the enemy sweep passes BLOCK 8 + HIT 10, so take 10 - 6 = 4 and charge kept [0,1,0,0,0,0]. The f4 T+2 RELEASE: 5 steps since the last release gives x(1+5//3) = x2, BLOCK 8x2 = 16. **PASS** (both).

**S5 Gear Train.** What works: meshed wheels at a 1:2 / 1:1 ratio are novel, and Clutch order matters. two_turn_gain 4.24, greedy 71% vs lookahead 96%. Biggest flaw: three wheels turning against each other at different ratios cannot be read without the gear table (P 5, N 4). The per-turn backlog is bolted on and does not depend on the wheels. Gears read steampunk, not cyberpunk. Number check: Line A takes OVERFLOW 16 - (DEFRAG 7 + Ward 6) = 3. **PASS**.

**S6 Build the Wheel.** What works: the enemy's cards sit visibly in its slots, so W is exact and Redact on the landing slot is a clean answer. Placing cards gives the deck real identity (Heavy, Echo adjacency), and slotted cards carry. Biggest flaw: the irregular sweep schedule (2,1,2,1,2 vs 2,1,2,1,1) has to be counted by hand. Banking is opaque: Line A's Ward in slot 4 next fires around turn 7. real_choice is 8% and decided_before is 10%. Cold N: orbits of circles plus tiny yellow pips do not read. Number check: turn 4 sweeps 1 slot from slot 4 to slot 5 (Strike 5), so Line A deals 5. In Line B, Echo in slot 4 doubles slot 5 for 10. **PASS** (my reconstruction of the slot numbering).

## Top 2 to take forward

**S4 Charge and Release (36 -> 38+)**
1. **D:** add cards that are not just "move N": Siphon (take 1 charge from the enemy's landing slice), Redirect (push the enemy RELEASE onto its BLOCK or NULL slice), Pump-at-distance, a Lunge that charges only the end slice. Goal: real_choice from 12% to 25%+ without losing two_turn_gain.
2. **P/N:** draw charge as large stacked pips on every slice. Make the SEND IT plate show both "now 10" and "if held: next turn 20 / at release-turn 30". Draw the enemy's sweep path on its wheel (every passed slice fires), not only in the strip.
3. **N/C:** fix the card convention (dim the played cards). Give the enemy wheel visible charge that builds toward RELEASE, so both wheels follow one rule the player can read from the wheel itself.

**S6 Build the Wheel (31 -> 38+)**
1. **P/N:** use a constant sweep (2 per turn) or print a "fires in N turns" number on every empty slot of both wheels. Counting the schedule should never be the player's job.
2. **D/C:** make banking meaningful and legible. A banked Ward should hold its block until the next enemy hit after it fires. Show a slot's banked value plus its countdown, and add one more card that touches the enemy wheel (Delay: push an enemy card one slot later).
3. **D:** retune toward a 65-75% greedy win rate (it is at 59%) and add a placement limit tension, such as only 2 placements but free re-slotting at 1 RAM, to lift real_choice from 8% and cut decided_before from 10%.

## Hybrids

1. **S4 x S6, "Loaded Slots":** cards are placed into slots (S6), and each time the needle passes a filled slot without firing it, that card gains +1 charge (S4). SEND IT fires the needle's slot x charge, and the enemy does the same with visible slotted cards and a RELEASE countdown. S6 supplies the card identity and exact enemy readability that S4 lacks. S4 supplies the "fire now or load" tension and carried state that S6's fixed schedule lacks. This should beat both on D and C while keeping W 8.
2. **S3 x S4, "Contested Release":** S3's shared wheel and jams, with S4's RELEASE countdown and charge replacing S3's off-wheel claim counter. The big hit then lives on the wheel (W fixed), and parity stops being the whole game because charge makes which slice you fire on matter as well as whether you fire. S3 keeps its 9 novelty, and S4's planning depth lands on a contested board.

## Unverified
- S2 expected deal 26.6 / 25.9 and the damage histograms: these are expectations from a DP and were not recomputed.
- S3 meaning of the "jammed after" pips: Line A shows none filled even though its needles land on cyan slices (my reading is that those slices were already dead).
- S1 positions of the +1 / +2 strip markers on the Adjuster wheel: they appear to sit at slice edges, and I did not confirm which slices they mark.
- S6 slot numbering (0 at top, clockwise): reconstructed from the frames and rules, not read from sim.py.
- S5 "next-turn start p10 a26".
- None of the census numbers were rerun. They are taken as reported, and the hand-checked turns agree with them.
