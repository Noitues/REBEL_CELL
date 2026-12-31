VERDICT: Tower v3 is a clear, honest board whose cost side (slice breaks, scrap bill, Heat) lands well. But the H2 headline rule (a varying +1/+2 step you plan around) never shows in the reference state, because seed 4 turn 4 prints +1, +1, +1. And a packet's future landing slice is left to mental rotation. 31/50, 37/60.

# REVIEW PL4: Code-base Tower v3 (D4_H2 rules), fresh critic
Reference screenshots: I used the fallback `D:/rc_tmp/combat_critic/refs/` (SOURCES.txt there: Steam store URLs). Nothing was fetched fresh, because downloading needs user consent.
Cold N note written first: `D:/rc_tmp/combat_critic/critic_pl4/N_NOTE_cold.md`.
Prototype: `play.py --selftest` was run in place (PASS). `--shot` was run on a copy in `critic_pl4/scratch/proto/`, because `shot()` ignores the path and `--seed` and writes `play_shot.png` into its own folder (it always renders seed 2, turn 1).

## 2. Scores
| letter | score | one-line reason |
|---|---|---|
| W what / why / when | 7 | Hit strips, countdown hexes, a labelled reach ("BURSTs fire here / none in reach now"), the HOLD flag and the bezel step cells. Per packet, "where it lands" is missing for later turns. |
| P predictability | 6 | Preview == resolve is verified (selftest 0 mismatches, my run of the frame state matches). The plate does not print the landing slice at arrival (the prototype does: `arr:SHIELD`). Turret growth silently changes next turn's damage (Claim 12 -> 14). Lethal line B is not flagged as death. |
| N no-words | 5 | Cold read: "defend the hex from carts with cards" works. Why there are two boards, what the number in "v N" means and which slice a cart hits do not read. `p1_nowords_f1` still carries TURN 04, RAM 4/4, TRACE 4/8, FIGHT ENDS NOW = 4 HEAT and the phase names. |
| D decision depth | 6 | Census: real_choice 35 %, two_turn_gain share 37 %, lookahead +22 win points over greedy, decided_before_act 1 %, top_vs_second within 30 % on 47 % of turns. The reference turn shows no +2 step, so the two-turn planning that H2 adds is not on the screen. |
| C consequences | 7 | BROKEN: ability lost, a per-slice scrap bill (19 scrap), Trace = Heat, a lockdown zone. Every line carries a visible price. This is the concept's best letter. |
| **/50** | **31** | |
| Novelty | 6 | A rotating own code base against printed port waves, with a clockwork schedule. It is a fresh mix (tower defense, a rotary puzzle, ITB-style telegraphs), but each part is familiar and it reads as "rotate the shield to the arrow". |
| **/60** | **37** | |
| S screen read | 6 | Strong 320 px silhouette. Mid-ring clutter: chips, the reach arc, lanes and the dashed Shove path all sit within about 150 px of the core. |
| Fit | 7 | "Your code base under audit by a claims drone" fits Solace and the Trace -> Heat campaign link. |

## 3. What works, the biggest flaw, number checks
**What works**
- The cost language. Every slice shows its HP numeral and LED cells, a broken slice is a black-out with "BROKEN / ability lost", and the p3 carry panel prices each slice. The cost of a line is felt, not just stated.
- Intent sits on the board, as in ITB. Landing packets get a full plate with damage, a growth "+2" and an HP bar, and the result chips (-13 YOU | -1 HP, STOP -6) sit on the struck slice's lip.
- The p2 two-line comparison with four big bill chips and a score seal is a clear "why this line", close to Balatro's single score equation.

**Biggest flaw**
The concept's H2 reason to exist, "the step varies, so plan the slice order two turns ahead", is invisible in the reference state.
- The schedule printed on all three plates is TURN 5 +1, TURN 6 +1, TURN 7 +1. The sim confirms `steps[5:8] = [1, 1, 1]`.
- Earlier turns of the same fight did have +2 steps (turn 2 and turn 4 were +2), so the plates picked a turn where the new rule is flat.

Close second: line B ends at YOU 38 > -10, which is a dead operative. It is drawn as a plain "-48" chip plus a central "-10", with no death stamp.

Also on the record: the chosen "BEST" line A leaves 14 HP, and greedy then loses this fight on turn 6 (turn 5 HP 14 -> 3, turn 6 3 -> -8). The showcase turn sits in a fight that is already lost.

**Number checks (scratch `landing.py` / `after.py` against h1 / hframes)**
1. PASS: p1 "-5" turret shot. The turret at port 10 shoots Payout #8 (earliest arrival, adjacent): 15 -> 10, and it grows 25 -> 27. The 27 on the shield gives ceil(27/3) = 9, capped at 6, so STOP -6.
2. PASS: p1 "-13 YOU | -1 HP" (Claim 14 on CACHE) and "-11 YOU | -1 HP" (Claim 12 on BURST). Pass-turn forecast: taken 24, slost 8, HP 14.
3. PASS: p2 A. YOU -24 (38 > 14), BASE -8, trace 4 > 5, score -24.6 = 13 - 1.4 x 24 - 0.5 x 8.
   PASS: p2 B. YOU -48 (38 > -10), BASE -3, score -55.7.
   PASS: "2 break" / "1 break" as end-state counts (the art-pass re-derivation holds).
4. PASS: p3 carry. 1 + 1 + 8 + 0 + 8 + 1 = 19 scrap, and 24 slice HP missing. RAM 0/4 after 4 one-RAM cards, with RAM 3 + 1 intact CACHE.
5. FLAG (reader consistency, not a wrong number): A's ADJUSTER chip says "-8" with "65 > 51" under it, which is 14. The 6 Hack damage sits in a separate "-14 (6 card + 8 burst)" chip.
   The seal score -24.6 excludes Hack's 6. The census's own best-line score for the same line is -18.6 (it includes Hack).
   Result: the seal undervalues Hack lines, and the bill's big number contradicts its own subtitle.
6. FLAG (prototype): `play.py` is still labelled D4-H1 (window title, docstring), and RULES_TEXT says "Adjuster (117 HP)". H2 is 111.
   Selftest fights show `broken: 0` and lose in 3 turns, because the selftest plays `legal()[0]` blindly. That does not contradict the census, but the prototype's own test never exercises a break.

## 4. The step-3 landing test (p1, no hover, printed schedule, no cards played)
Method: read each packet's port gate and countdown hex. Rotate the tower by the bezel steps (+1 at T5, +1 at T6). Remember the slice that breaks this turn (the shield on port 12 takes STOP -6 and goes to 0).

| packet (p1) | port, lands | my read from p1 | sim (`landing.py`) | match |
|---|---|---|---|---|
| Claim 12, hex 2 | 10, T5 | old broken shield (rotated 8 -> 10), full hit | SHIELD 0 HP, 14 to you (turret grew it +2) | slice yes, damage no (I read 12) |
| Claim 12, hex 2 | 6, T5 | BURST (from 4 -> 6), absorb 1 | BURST, 1 absorbed, 11 to you | yes |
| Claim 12, hex 3 | 12, T6 | old broken shield (10 -> 12) | SHIELD 0 HP, 12 to you | yes |
| Ping 17, hex 3 | 4, T6 | the shield broken this turn (12 -> 2 -> 4), full hit | SHIELD 0 HP, 19 to you (turret shot it, +2) | slice yes, damage no |

Slices: 4 of 4 correct. Damage: 2 of 4.
- What makes it doable: the countdown hexes, the port numerals, the bezel step cells and the "Tower next turn" mini-ring.
- What makes it hard: the turn-after facing is not drawn (two mental rotations), and this turn's break has to be remembered. Growth from next turn's turret shot is not shown at all.
- It took me about a minute with the rules in hand; a new player would not do it.
- The prototype prints `in N now:X next:Y arr:Z` per packet; the plate does not.
- Verdict: possible without hovering, but not legible at a glance. It also is not a test of the +2 step, because none is printed.

## 5. Parity list and sheets
Sheets (fallback refs):
- `D:/rc_tmp/combat_critic/critic_pl4/sheet_p1_vs_itb_balatro.jpg` (p1 | itb_4 | balatro_3)
- `D:/rc_tmp/combat_critic/critic_pl4/sheet_p2b_vs_itb_balatro.jpg` (p2 A | p2 B | itb_4 | balatro_3)
- `D:/rc_tmp/combat_critic/critic_pl4/sheet_nowords.jpg`

Plate vs low-fi frame:
- Plate == frame: every number I spot-checked (above) agrees.
- RAM 4 cells vs f3's 3 circles (art-pass note). The plate is right: RAM 3 + 1 for the intact CACHE = 4. Both say 0 left on p3. OK; f3 is the one to fix.
- p2 line A: the "STOP -6 / BROKEN" chip crowds the #8 readout plate and the "Shove 25: 12 > 10" tag (upper left of the core). It is hard to tell which is the packet and which is the result. Minor; it confirms the art-pass note.
- Prototype shows per-packet now / next / arrival slice; plates show none of it. This is the largest parity gap, and it goes against the plates.
- vs Into the Breach (itb_4): ITB numbers attack order on the tiles, and its threat tile is the landing spot. Ours leaves "landing slice at arrival" implicit, and the attack order (port order 12, 2, 4...) is undrawn.
- vs Balatro (balatro_3): one huge score equation. Our p2 seal plus four bill chips match that well, apart from the -8 vs 65 > 51 mismatch.
- `p1_nowords` frame: two boards with no cue for "two alternatives". The low-fi f2_nowords has the same issue.

## 6. Changes that would raise the score most (no second board)
Plate changes:
1. Restage on a turn whose printed schedule has a +2. Put a small "lands on" slice glyph on each packet's countdown hex for its arrival turn, so the landing test is a read, not a computation. (P +1; D becomes visible)
2. Death and bill consistency. A line that ends at or below 0 HP gets a LETHAL stamp and a skull on the YOU chip. The ADJUSTER chip shows the full -14 (card + fire), or a subtitle that matches its big number. (P, W)
3. A true no-words plate: strip TURN / RAM / TRACE / FIGHT ENDS NOW / phase names in favor of a pip phase rail and an eye-to-lock VU. Add an A / B pictogram so two boards read as alternatives. (N +1)

Rules changes:
1. Make the varying step bite. Use P(+2) 0.5, or a guaranteed +2 within every printed 3-turn window, so a schedule like +1/+1/+1 cannot flatten H2 for whole stretches. (D, Novelty)
2. Make turret growth visible or remove the hidden case. Either print "+2 if it survives" on the turret line for next turn's target, or make the turret skip packets it cannot kill. This removes the one hidden number in the landing test. (P)

## 7. Ceiling with unlimited polish
| letter | ceiling | what caps it |
|---|---|---|
| W | 8 | It can reach ITB level once landing slices are printed. Six cards with LOUD and Trace stay text-dependent. |
| P | 8 | Deterministic, and the preview equals the result. The future still needs mental rotation plus growth. |
| N | 7 | Ports, rotation and shields are spatial and readable. Growth, Trace and the step schedule need learning. |
| D | 7 | Census 35 % real choice and 37 % two-turn share. Moves are dominated by "put the shield on the big one, the bursts in reach"; Spin2 is chosen on only 18 % of turns. |
| C | 8 | Breaks, a scrap bill and Heat already carry over. It could reach 9 if a broken slice visibly changed the next fight's ring. |
| /50 | **38** | |
| Novelty | 6 | The concept's skeleton (rotate your ring to meet telegraphed waves) is legible but not a new verb. Without a rule that changes what rotation means, polish does not raise it. |
| /60 | **44** | |

## 8. Unverified
- How a printed +2 cell reads on a plate: no plate has one.
- The interactive `play.py` window (not opened, by rule). `--shot` at seed 4: the flag is ignored, so it was not possible.
- Fresh reference screenshots (I used the fallback refs).
- The deutan / squint claims in PLATES.md (I did not re-run them).
- Census numbers: taken from census.md and not re-run (a full census is outside the time cap).
