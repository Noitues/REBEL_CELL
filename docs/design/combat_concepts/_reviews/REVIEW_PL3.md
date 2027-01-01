VERDICT: Shifting Waves E4 is the most novel combat on the table and, with one shared printed rotation, it is now predictable by mental arithmetic (13 of 13 blind landing calls correct on two boards), but the screen still needs a legend to be read, and the rules make your shots and the 3-turn forecast pay off too weakly; 32/50, 40/60, ceiling 39/50, 47/60.

Round PL3, fresh critic, no earlier review opened. Time used: about 45 min. Scratch: `D:/rc_tmp/combat_critic/critic_pl3/`.

## 2. Scores

| letter | score | one-line reason |
|---|---|---|
| W what / why / when | 7 | cards carry verb + cost + LOUD seal, header gives LANDING 46, p3 replay strip numbers every change in order. Twist's *why* is invisible: its bill in p2 is identical to doing nothing this turn (-24 / -21 / 19). |
| P outcome predictability | 7 | I called 13 of 13 landings by adding at most two printed steps (step 3). Preview == resolve (selftest PASS). What lets it down is slice math: 1.5 absorb per shield HP rounded, Worm wear +3, rider -5 on the biggest hit, all done in your head before a card is picked. |
| N no-words | 5 | cold read (note below): I got the verb (twist the rings) and that red stuff comes inward, but not which ring the orange arc drives, what the pips mean, or what kills me. The right-hand legend is useless with no words. |
| D decision depth | 7 | census: real_choice 43 %, decided_before_act 1 %, top-vs-second within 30 % on 47 %, lookahead-2 beats greedy by +20 win points, two-turn gain > 3 on 31 % of turns. Weak spots: Pull at 4 / 9 %, fights end in 4.5 to 5 turns, so the 3-turn forecast gets used about once. |
| C consequences felt | 6 | slice HP carries over and Trace becomes Heat, and p3 shows both. But turn 1 of the plate seed breaks 3 of 6 slices (-21 / -24 of 42 slice HP) whatever you do, and a gun hit on a unit that survives changes nothing it lands (the Payload shot 22 -> 8 HP still lands 26). |
| **/50** | **32** | |
| Novelty | 8 | a combination-lock tower against concentric waves that turn on a printed schedule, with two levers (turn yourself or bend them) drawing on one RAM pool. I know no shipped game with this loop. It borrows ITB's telegraph honesty but is not a known genre. |
| **/60** | **40** | |
| S screen read | 5 | at 1080p there are about 30 chips on the wheel. Telemetry plates are tethered beside units, so which plate belongs to which unit is a guess in the 6 o'clock stack. Sector numbers sit on the rim only, and "5" is hidden under the Adjuster orbit chips. |
| Fit | 7 | hacking concentric ICE rings around your own code base fits a cyberpunk run well. Nothing here is specific to Solace (medical): wording and units are generic corp. |

Anchors used: Into the Breach about 44, Balatro about 42, Slay the Spire about 38, Monster Train about 33.

## 3. What works / biggest flaw / number checks

**What works**
- The E4 change pays off. One printed rotation (now / +1 / +2 cells on the bezel from a red zero mark, each cell spanning its step) means ring d lands at sector + the sum of the first d cells. That fits in your head, which the per-ring arrows could not.
- The board is the forecast, as in Into the Breach. The lane chips per sector (now / +1 / +2), the `>N` path labels and the wedge deltas all live on the wheel, with no grid restating it. That holds the spinner-only ruling.
- The p3 replay strip (8 numbered chips under CARDS / FIRE / LAND / END brackets, with the same numbers on the board arrows) is the best "what happened" readout in the set. It explains rider -5 and stopped 9 -> 0 in the place you look.
- Two levers drawing on one pool is real tension in the census: wave card in the best line on 61 to 63 % of turns, tower card on 62 to 67 %, both on about 31 %.

**Biggest flaw**
The forecast is three turns deep and readable, but the game rarely asks you to act on it, and it gives no feedback when you do. Fights last 4.5 to 5 turns. A set-up play (Twist, Stall) shows nothing in the p2 bill, because the bill prices this turn only. Shots that do not kill do not change what lands. So the most novel part of the concept (bending the waves for two turns out) is invisible in the numbers the player sees when deciding. Census two-turn gain > 3 on only 31 % of turns agrees.

**Number checks (re-derived from `D4_E4/sim.py`, seed 4 turn 1 = the plate state; scripts in `critic_pl3/py/`)**

| check | plate | sim | result |
|---|---|---|---|
| LANDING (p1) | 46 | ring 0 = Worm 10 + Worm 10 + Payload 26 = 46 | PASS |
| schedule (p1) | HOLD / +1 / +1 | `schedule()` = [0, 1, 1] | PASS |
| p2 Twist +1 bill | deal 19, you -24 (60 -> 36), base -21 | dealt 19, taken 24, slost 21, hp 36 | PASS |
| p2 lanes after Twist | +1: 17 s3, 10 s4, 30 s5; +2: 18 s0, 34 s1, 21 s4, 28 s5 | Packet -> 3, Jammer -> 4, Payload -> 5; Worm s4 -> 0, Payload -> 1, Packet -> 4, Worm s3 -> 5 (+Adjuster 10 = 28) | PASS |
| p3 Twist + Nudge | you -12 (60 -> 48), base -24, deal 19, TURRET s3 -5, BURST s5 -14, Worm s2 stopped 9 -> 0, Worm s3 -4, Payload s4 rider -5 -8 | taken 12, hp 48, slost 24, dealt 19; log: TURRET s3 Worm 5, BURST s5 Payload 14, hit s2 SHIELD 0 to you, hit s3 TURRET 4, hit s4 SHIELD 8 with rider 5; trace 1, ram 2 | PASS |
| p2b tooltip | "lands in 2: 21 on SHIELD", path 2 -> 2 -> 3 | `hover_path(2, 2)` = (2,2), (1,2), (0,3), SHIELD | PASS |
| wave-card share | census 61 % (greedy) | `sim.py --quick 24`: 0.62 | PASS |
| greedy win | census 64 % (100 fights) | quick 24: 12 / 24 = 50 %, 5.2 turns, 16 % max HP taken per turn | within small-sample noise, slightly worse; unverified at n = 100 |
| prototype selftest | preview == resolve | `play.py --selftest --rules D4_E4`: PASS, but the autoplayer lost all 3 fights in 3 turns (HP -92 / -36 / -11) | PASS on equality. Why the autoplayer loses so hard is unverified. |

Doc and tool defects found (not plate defects):
- `rules.md` "Final numbers" says Packet 16 / Worm 12 / Payload 28. The sim defaults and README say 13 / 10 / 26, and the plates match 13 / 10 / 26. rules.md is stale.
- `sim.quick()` prints the label "slice hp lost" over `f['trace']` (a Trace sum), so that figure in quick output is mislabelled.

## 4. Step-3 landing test (no hover)

Method: from p1_decide only, I read each unit's ring (the hex turns digit) and sector (its angle against the rim numbers 0 to 4, sector 5 by elimination), added the printed cells, then checked against `sim.arrival_sector` / `hover_path`.

| unit (as read on p1) | read ring / sector | my call | sim | |
|---|---|---|---|---|
| Payload 34 | 2 / s5 | 5 + 0 + 1 = s0, BURST | s0 BURST | HIT, but soft: it sits at about 329 deg, on the s5 / s0 border once foreshortening is undone. I needed the "34" lane chip by sector 0 to be sure. |
| Packet 21 | 2 / s2 | s3, SHIELD | s3 SHIELD | HIT |
| Payload 30 | 1 / s4 | s4 (HOLD), BURST | s4 BURST | HIT |
| Packet 17 | 1 / s2 | s2, TURRET | s2 TURRET | HIT |
| extra: Jammer 10 | 1 / s3 | s3 | s3 | HIT |
| extra: Worm 18 (left) | 2 / s4 | s5, REPAIR | s5 REPAIR | HIT (plate-to-unit tether was a guess) |
| extra: Worm 18 (bottom) | 2 / s3 | s4, BURST | s4 BURST | HIT (same tether doubt) |

Second board, prototype `--shot` seed 7 (schedule +1 / hold / hold): 6 calls (ring 1 s0 -> s1, s1 -> s2, s3 -> s4, s4 -> s5; ring 2 s2 -> s3, s4 -> s5), **6 / 6 against the sim**.

Total: 13 of 13 correct across both boards (7 on p1, 4 of them the required primary calls, and 6 on seed 7). Misses: 0. Near-misses: 3 (the 5/0 border unit, and two plate-to-unit tethers in the near-side stack).

Answer: **yes**. With 3 rings and one shared rotation a player can say where each unit lands without hovering. The arithmetic is never more than two small additions. The remaining errors come from the screen, not the rule: there are no sector spokes on the terraces, units sit close to sector borders, sector 5's label is hidden, and plates sit beside their units rather than on them. Turning a landing *sector* into a landing *slice* is one more step: you must apply your own queued tower turn. The "faces now / next" lanes help, but only for the hub.

## 5. Parity list and sheets

Sheets (Steam store shots, from the fallback folder; see `refs/SOURCES.txt`. They were not fetched fresh, because downloading needs the user's own consent, which a brief cannot give):
- `D:/rc_tmp/combat_critic/critic_pl3/sheet_p1_vs_itb.jpg` (p1_decide | Into the Breach itb_4)
- `D:/rc_tmp/combat_critic/critic_pl3/sheet_p2b_vs_balatro.jpg` (p2b_hover | Balatro balatro_1)
- `D:/rc_tmp/combat_critic/critic_pl3/sheet_p1_vs_balatro.jpg`, `D:/rc_tmp/combat_critic/critic_pl3/sheet_p2b_vs_itb.jpg`

| aspect | Into the Breach (itb_4) | Balatro (balatro_1) | ours (p1 / p2b) | gap |
|---|---|---|---|---|
| intent on the board | big yellow attack-order numerals 1 to 5 on the tiles, red hatched danger tiles | n/a | lane chips + `>N` + wedge deltas on the wheel | parity in intent, behind in size. Our chips are 19 px against ITB's numerals about 3x the cell text. |
| outcome before commit | the damaged tile and the building HP pip right on the target | "40 x 2" chips, score at least 1,200: one equation in one place | wedge deltas only after a card is picked (p2). In p1, LANDING shows raw 46, not "you -24" | behind: Balatro shows the equation always, we show raw damage until a card is hovered |
| number of things to read | about 10 marks on the board | about 6 HUD numbers | about 30 chips on the wheel + a 12-row legend | well behind |
| unit-to-number binding | HP pips sit on the mech | n/a | plates tethered beside units | behind (tether ambiguity in the 6 o'clock stack) |
| no legend needed | yes, after one turn | yes | no: the legend is a permanent panel | behind |
| look / mood | crisp pixel iso, flat colour codes | flat, high contrast, punchy | 3D neon stepped well, night city, strong bloom | ahead on spectacle, behind on clarity (bloom on the near-side red stack) |
| hover | tile tooltip | card tooltip | red yarn path ring by ring + whole tooltip | parity |

## 6. Changes that would most raise the score (no second layout of the wheel)

**Plate changes**
1. **Sector spokes on every terrace and units snapped to sector centres.** Add faint radial dividers from the code-base ring to the rim, with rim numbers 0 to 5 all visible (move the orbit chips off sector 5's label). This removes the border ambiguity (Payload 34) and makes the landing test instant. Raises P and S, maybe N.
2. **Price the turn before a card is picked, on the wheel and in the header.** Show the wedge deltas and the YOU / BASE result of doing nothing in p1 (as ITB shows damage on tiles), and make LANDING read "46 raw -> you -24, base -21". Then every card preview is visibly a change from that baseline. For set-up cards (Twist, Stall), add a second-turn delta on the +1 lane chips ("+1 lane: you -X -> -Y"), so bending the waves gets feedback. Raises W, P, C.
3. **Bind numbers to units and cut the legend.** Put the compact hit chip on the unit's own body (as the HP bar already is) instead of tethering it. Draw the cumulative landing ticks on the bezel arc ("ring 1 lands here", "ring 2 lands here" as two glyph ticks where the cell sums end) so the rotation is readable without the legend. Shrink the legend to an on-demand key. Raises N and S.

**Rules changes**
1. **Damage on a unit lowers what it lands.** For example, its hit is reduced by the damage it took this turn, with a floor of 0, or its hit scales with HP left. Guns and Strike on a survivor then matter, Shove and Pull have a damage use, and the p3 arrows (-14 on the Payload) turn into visible less-damage-to-you. Raises C and D.
2. **Lengthen fights so the 3-turn forecast is played, and stop the turn-1 slice shatter.** Lower per-turn incoming (or raise slice HP and give REPAIR a card path) so fights run 6 to 8 turns at about 10 % max HP taken per turn, and a blocking SHIELD survives a full block at 1 HP instead of going 9 -> 0. Today 21 to 24 of 42 slice HP go on turn 1 of the plate seed whatever the line. Re-run the census after the change: Pull's 4 / 9 % use should rise when Adjuster turns recur more often. Raises D and C. This is the open designer trade-off already logged in the README (HP target against fight length).

## 7. Ceiling with unlimited polish

| letter | now | ceiling | what caps it |
|---|---|---|---|
| W | 7 | 8 | END TURN has an inner order (guns, REPAIR, landing, rotate, grow, enter) that the board cannot show all at once; growth +4 is implicit in the hit numbers |
| P | 7 | 9 | fully deterministic and printed. The cap is mental slice math (1.5 absorb, rounding, Worm wear, rider), and the tower facing compounds the sector-to-slice step |
| N | 5 | 7 | a rotation summed over rings is an abstract, learned grammar. Glyphs can carry it after one fight but never cold, so legend-free reading stops below ITB |
| D | 7 | 8 | census shows real depth. Short fights and a narrow card pool (Pull, Firewall, Spin3 under 12 %) cap it unless rules change 2 lands |
| C | 6 | 7 | binary slice breakage and hits that ignore unit HP. With rules change 1 the ceiling rises to about 8 |
| **/50** | **32** | **39** | (about 41 with both rules changes) |
| Novelty | 8 | 8 | already the strongest card; polish does not add novelty |
| **/60** | **40** | **47** | |
| S | 5 | 7 | 3 rings x 6 sectors x 3 lane chips is an information floor; 3D perspective foreshortens the far side |
| Fit | 7 | 8 | needs Solace-specific skins (medical drones, bio-payloads) |

## 8. Unverified
- Census at n = 100 / lookahead (not re-run; only `--quick 24` greedy, 50 % against the stated 64 %).
- Why the prototype selftest autoplayer loses all 3 fights in 3 turns (HP -92 on seed 1).
- The Twist -1 backward arc (no frame or plate shows it).
- E4 wave-card marks (Firewall barrier, Stall calipers, Shove/Pull ghosts, growth chevrons): not in any plate.
- How the screen reads at 1.0 text in motion (plates are stills; the 3D well's animation is not shown).
- Low-fi frames `D4_E4/spin/f*.png` were not inspected one by one (time). The prototype `--shot` (seeds 7, 11) stood in for them.
- The cold N note was taken on p1_nowords, which (per PLATES.md) mirrors the Twist-preview state of f2, not the p1 start state.

Files: cold note `D:/rc_tmp/combat_critic/critic_pl3/N_note_cold.md`; checks `D:/rc_tmp/combat_critic/critic_pl3/py/landing.py`, `landing2.py`, `p3check.py`, `sheets.py`; outputs `selftest.txt`, `quick24.txt`, `shot_s7.png`, `shot_s11.png`.
