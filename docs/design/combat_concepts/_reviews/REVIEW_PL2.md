VERDICT: The v2 plates make "what hits me, where and when" read on the board at Into-the-Breach level, but the turn-start screen still shows nothing of what I deal, so the tower scores 31/50 (between Monster Train and Slay the Spire) with a ceiling near 37.

# REVIEW PL2: Code-base Tower (D4_H1), Blender reference plates v2
Fresh critic, no earlier review read. Inputs: `D:/rc_tmp/combat_critic/plates/tower_v2/` (p1_decide, p2_preview, p3_resolve,
p1_nowords), PLATES.md tower v2 section, `D:/rc_tmp/combat_concepts/D4_H1/` (f1-f3, rules.md, codebase.md, census.md,
sim.py, selftest.txt, frame_check.txt). The cold N note was written before anything else: `critic_pl2/N_note_cold.md`.

## 2. Score table
| Letter | Score | One-line reason |
|---|---|---|
| W what / why / when | 7 | Countdown dots, landing arrows into the exact slice, and chips (`-11 you`, `STOP -9`) answer what lands, where and when. The 3-turn strips give the "when" a second time. Lost: the red reach arc has no label or glyph, and Lock's effect on next turn's facing is only in text (p3 log). |
| P outcome predictability | 7 | p2 prints the full result of a line (Adjuster, packets, you, slice HP, scrap, Trace, score). selftest: 200 turns, 0 mismatches. f2/f3 frame checks PASS. Lost: the turret's target rule (earliest arrival, own port first) and the +2 growth only show up once a line is previewed. Packet HP is a bar with no number, so the 5-vs-8 kill test is guesswork on the p1 plate. |
| N no-words | 5 | Cold, the threat timeline, "these two hit these two slices now" and the per-turn grouping all read. The outgoing side does not: bolt slices, the arc, how much anything deals, gate squares, which way the tower turns. |
| D decision depth | 6 | census: real_choice 35%, top_vs_second within 30 on 46% of turns, decided_before_act 1%, lookahead-2 beats greedy by +17 win points (79 vs 62). two_turn_gain share > 3 is 34% (target 35%, missed). Every card costs 1 RAM, so a line is "choose 4 of 5 and order them". |
| C consequences felt | 6 | Slice HP carries over (20.9 of 58 missing per fight) and is priced in scrap on every line. Trace becomes Heat (5.3 per fight). Lockdown is a visible -10. The p2 A/B choice is a real damage-vs-Heat trade (24.5 vs 22.0). Lost: on the shown turn both lines take 0 HP. The cost is abstract (scrap and Heat later), not felt now. |
| **/50** | **31** | |
| S screen read | 7 | One dominant board, a clean right column, hit/stop chips read even at squint size. The plate leftovers below are cosmetic. |
| Fit | 7 | "Your code base is the wheel" plus Trace into Heat ties combat to the campaign and the Solace hack fantasy. |
| Novelty | 7 | A clockwork defensive ring that you bend, with packets that grow when you chip them. Not seen in the anchors. |

Anchor check (same rubric): Into the Breach ~44, Balatro ~42, Slay the Spire ~38, Monster Train ~33. The tower sits just
below Monster Train. Its W/P are close to Into the Breach on the incoming side, but its N and D are well below.

## 3. What works / biggest flaw / number checks
**What works**
- The incoming side is drawn on the board, like Into the Breach's tile intents (`itb_4`). Arrows go into the exact slice, and the chip on it gives the result. In p1, `-11 you` on burst and turret tells a new player "a non-shield slice will not save you" with no rule text.
- p2's two-line comparison with a full bill per line (Adjuster / packets / you / slice HP + scrap / Trace / score) is the strongest preview in this round. It reads as a trade, not a puzzle answer.
- p3: the "every change this turn" log matches f3 line for line. The large `shield 1/10` and the `14 (+2)` grown packet make the consequences concrete.

**Biggest flaw**
- p1 (turn start, the screen where you decide) shows only the enemy's half of the turn. If you end the turn now, nothing on the board says that both BURSTs hit the Adjuster for 8 each (16), or that the turret shoots the port-4 packet for 5 and it grows to 14. You have to know that bolt = BURST, that the arc = Adjuster reach, and the turret's priority rule. Into the Breach draws your attacks' outcomes on hover; Slay the Spire prints damage on the card. Here the payoff only appears after a line is assembled (p2).

**Number checks (all PASS)**
1. `-11 you` (p1 chips) = Claim 12 - 1 absorbed by a non-shield slice (rules.md "absorbs at most 1 HP"): PASS.
2. Line B Adjuster -16 = 2 BURSTs x 8 with both in reach (12/10/2) after Nudge -1. 117 - 16 = 101: PASS. Line A -24 = Overclocked BURST 16 + BURST 8, 93/117: PASS.
3. Line A `STOP -9`: the turret (port 2, own port empty after Shove) shoots the earliest-arriving adjacent packet (port 4) for 5. The packet (8 HP) survives and grows 12 -> 14. The shield stops both packets for ceil(14/3) + ceil(12/3) = 5 + 4 = 9 (10 -> 5 -> 1, p3 `1/10`): PASS.
4. Trace A: 2 + Overclock on BURST (+2) + enemy phase (+1) = 5. Trace B: Cloak takes 2 to 0 (floor), then +1 = 1: PASS (p2 `TRACE 4 -> 5`, `0 -> 1`).
5. Scores: A = (24 + 5) - 0.5 x 9 = 24.5. B = (16 + 8) - 0.5 x 4 = 22.0 (rules.md line score): PASS.
6. RAM 4 = 3 + 1 for the intact CACHE: PASS. "fight ends now = 2 Heat" = Trace 2: PASS.

## 4. Information parity (plate vs low-fi frame)
**Dropped or made harder**
- p1 side strips are icon-only now. Packet names (Claim / Ping) and `hp 8` / `hp 6` are gone. On the ring, HP is a bar with no number, so whether the turret's 5 (or 10 overclocked) kills a packet cannot be read. The low-fi frame printed the HP.
- Fanned packets leave the port axis. At port 12 the `17 (2)` sits toward 1 o'clock. At port 10 the `12 (2)` sits toward 11. The low-fi stacked them on the axis, so the port was unambiguous. The strip dials compensate, but only by cross-reading.
- p1 chips cover slice icons. `-11 you` hides most of the turret glyph and half of the 2 o'clock bolt.
- Unchanged gap (neither low-fi nor plate shows it): the next-turn facing after Lock is not drawn in p2/p3. The mini-ring is in p1 only.

**Clearer on the plate**
- Landing arrows and result chips on p1 (the low-fi had a faint tick only), port numbers on gates, the Shove trajectory with the label `Shove R: port 2 > 4`, `STOPPED` tags, the `+2` growth on the 14 packet, the large shield `1/10`, and the bigger next-turn mini-ring.
- p3: all 11 log lines, end-state numbers and RAM circles match f3.

**Plate defects (do not lower W/P/N)**: on line B the turret `-8` sits on the 12 packet and its KILL chip. In p3 the
`shield 1/10` chip grazes the lower STOPPED label. In p1_nowords the gate plates are blank dark-red squares that read as unknown objects.

**Sheets** (official Steam screenshots, `refs/SOURCES.txt`):
- `D:/rc_tmp/combat_critic/critic_pl2/sheet_p1_vs_itb_sts.png`: p1_decide + p1_nowords vs Into the Breach `itb_4` + Slay the Spire `sts_2`.
- `D:/rc_tmp/combat_critic/critic_pl2/sheet_p2_vs_itb_sts.png`: p2_preview + p3_resolve vs `itb_1` + `sts_1`.
- `D:/rc_tmp/combat_critic/critic_pl2/sheet_vs_balatro_mt.png`: p1/p2 vs Balatro `balatro_1` + Monster Train `mt_4`.

What the comparison shows: Into the Breach puts both halves of the turn on the board (enemy intent tiles and your attack preview), with tiny text. Slay the Spire's whole decision surface is about 3 numbers (intent, block, energy). Our p1 matches Into the Breach on incoming and has no outgoing half. Our p2 holds more numbers than either reference, which is right for a preview but heavier than Slay the Spire.

## 5. Changes that would most raise the score
**Plate (3)**
1. Show the default outgoing fire on p1: ghost beams from each BURST in reach (`-8`, `-8` -> Adjuster ghost to 101) and a ghost turret line to its default target (`-5`, packet `+2` -> 14). This closes the biggest W/N gap. (W +1, N +1)
2. Draw packet HP as a number or pip count on the ring bar (8 / 6 / 15), and keep stacked packets on their port axis, stacked radially by countdown with a thin lead line to the gate. (P +1, N +0.5)
3. Give the reach arc the bolt glyph and an Adjuster tint, so it reads as "BURSTs fire here", and draw the next-turn facing as ghost chevrons on the ring itself, which also shows what Lock does. (W +0.5, N +0.5)

**Rules (2)**
1. Vary card costs (0/1/2 RAM: Nudge 0, Lock or Overclock 2, and so on). With every card at 1 RAM, a line is "pick 4 of 5". Costs make the A/B trade a budget question and should lift two_turn_gain over the 35% target and real_choice. (D +1)
2. Make the turret target a player choice (click a packet within reach, with the current rule as the default). This removes the hidden priority rule from P and turns the growth rule ("chip it and it grows") into a deliberate decision. (P +0.5, D +0.5)

## 6. Ceiling (unlimited polish, same rules)
| Letter | Ceiling | What caps it |
|---|---|---|
| W | 8 | Three overlapping clocks (packet countdown, printed tower step, Trace) plus the Adjuster's four-phase cycle are more "when" than a glance holds. |
| P | 8 | Deterministic and previewed, but the hidden priorities (turret target, landing order, decoy pull) need the preview to resolve. Rules change 2 raises it to 9. |
| N | 6 | The content is numbers: dmg vs slice HP vs absorb 1 vs ceil(dmg/3). Glyphs carry "hit / stop / kill", not the arithmetic. |
| D | 7 | census: lookahead +17 and real_choice 35% are good. Random 5-of-12 hands at a flat 1 RAM and a fixed reach (12/10/2) cap it. Cost variance could reach 8. |
| C | 7 | Carry-over is real but deferred (scrap, Heat). Turns where you take 0 HP feel free. |
| **/50** | **36-37** | 36 with the plate changes only. About 38 with both rules changes (8/9/6/8/7). |

## 7. Unverified
- The `wavestat.json` per-phase claims and the BreakerPlus / Ghost smoke numbers (not rerun, no Godot or sim run per the brief).
- That the p2 Shove cursor and dashed trajectory match the real interaction (no interactive build seen).
- The census figures themselves (read from census.md, not recomputed).
- Ref fetch: Steam store appdetails API, 24 screenshots fetched OK (`refs/SOURCES.txt`). Which store shot is from which game version is unverified.
