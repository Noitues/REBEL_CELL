VERDICT: Shifting Waves E4 is a fresh, honest and fully predictable combat (every plate number equals the sim, and 11 of 11 landings could be called without hovering), but the board says each number up to three times, so it reads as a dense instrument panel rather than a clear tactical picture: 32/50, 39/60, ceiling 38/45.

Fresh critic, round PL5. Sources: plates `D:/rc_tmp/combat_critic/plates/waves_e4/` (p1_decide, p2_preview, p2b_hover, p3_resolve, p1_nowords; pass1/ not opened), PLATES.md (E4 and E4 pass 2 sections only), `D:/rc_tmp/combat_concepts/D4_E4/` (rules.md, README.md, census.md, sim.py, spin/f2_decide.png), prototype `D4_E2/play.py` in headless forms only (`--selftest`, `--shot`). No earlier review, scoreboard or docs/design/ file was opened.
**Reference screenshots:** I used the fallback set `D:/rc_tmp/combat_critic/refs/` (Steam store screenshots, URLs in its SOURCES.txt). I did not fetch fresh ones, because downloading needs user consent.

## 2. Scores

| Letter | Score | One line |
|---|---|---|
| W what / why / when | 6 | WAVE TURNS cells, the "IF YOU END THE TURN NOW" bill and the card subtitles answer what, why and when. But five kinds of numeric chip share the wheel (unit hit/turns/HP, lane sums, `>N` path labels, `N -> -N HP` next-turn deltas, wedge deltas), so finding the answer is slow. |
| P outcome predictability | 7 | The preview equals the resolve (selftest PASS). The bill, the next-turn -57 and the Twist -51 match the sim exactly, and I called 11 of 11 landing sectors without hovering. It costs signed mental addition, and Twist's direction is not previewed. |
| N no-words | 5 | Cold read: "turn the rings to steer enemies onto hub slices" comes through. Step sizes, ring timing, the right-hand tiles and the unit kinds do not (all red drone clumps). The icon legend is useless without its words. |
| D decision depth | 7 | Census: real_choice 43 %, top-vs-second within 30 % on 47 % of turns, decided-before-acting 1 %, lookahead beats greedy by 20 win points, two-turn gain > 3 on 31 % of turns. Both levers get used (wave 61-63 %, tower 62-67 %). Weak spots: Twist 10-13 %, Pull 4-9 %, Firewall 6-8 %, and the wave moves as one rigid body (see biggest flaw). |
| C consequences felt | 7 | Doing nothing costs -24 now and -57 next turn (death, sim-checked), slice HP carries over, Trace turns into Heat, and the p3 replay strip numbers every change. Growth (+4) never appears in a plate. |
| **/50** | **32** | |
| Novelty | 7 | A code-base wheel against a printed, rotating wave of rings, with two rotational levers on one RAM pool. Not StS, ITB, MT or Balatro. Its nearest kin are ring and dial puzzles, not combat games. |
| **/60** | **39** | |
| S screen read | 5 | At 320 px: rings, red clusters, the orange arc. At 1080p: about 30 numeric chips on the wheel against ITB's handful of tile marks and Balatro's one big formula (sheet A). |
| Fit | 7 | A corp-tower roof, "claims" drones (Solace's insurance-medical register), RAM and Trace/Heat. It fits the hacker fantasy. |

## 3. What works / biggest flaw / number checks

**What works**
- The forecast is exact and fully printed. The three-cell WAVE TURNS bezel plus the "1 lands / 2 lands" ticks turn "where does it land" into counting. The hover yarn (p2b) draws the ring-by-ring path to the slice. The bill chips (DEAL / YOU / BASE / ADJUSTER) are the strongest UI element: big, few, and color-coded by owner.
- The cost of passing is on screen ("next turn the +1 lane would cost you -57 HP"). That number is true, and it is lethal from 36 HP, so turn 1 has real stakes.
- p3's numbered replay strip (CARDS / FIRE / LAND / END, 1-8) with matching numbers on the board arrows is a clean "what just happened". It is as good as ITB's attack-order read.

**Biggest flaw**
- **Number overload from restating, not from the rules.** The ring-1 Payload in p1 shows up as `30` on its unit chip, `>30` on its path label and `30 -> -30 HP` on its lane chip. Each landing is said two or three times, plus wedge deltas and orbit chips. ITB shows one mark per threat (sheet A).
- **Design-side, second:** with one shared rotation the whole wave is a rigid body. Ring alignment never changes except through Shove, Pull or Stall. Twist (the whole wave, rings 1-2) is then nearly a Nudge in the opposite direction that spares ring 0 and the unseen entering ring. Two "different" levers act on the same variable (wave offset minus tower offset). This is analysis; how much it matters is unverified (it would need a census of Twist lines that a Nudge can replace).

**Number checks (my scripts in `critic_pl5/scripts/`, sim D4_E4 seed 4, turn 1, the plates' state)**

| # | Claim on the plate | Sim | Result |
|---|---|---|---|
| 1 | Bill if nothing is played: deal 19, you -24 (60 -> 36), base -21 / repair 6, Adjuster 24 (p1) | dealt 19, hp 36, slost 21, repair 6, adj 24 | PASS |
| 2 | "next turn the +1 lane would cost you -57 HP" (p1) | -57 (hp 36 -> -21) | PASS |
| 3 | Twist +1: "next turn you -51 (without Twist -57)" (p2) | -51 | PASS |
| 4 | p3 Twist + Nudge +1: HP 60 -> 48, base -24, deal 19 | hp 48, taken 12, slost 24, dealt 19 | PASS |
| 5 | Hand Nudge, Nudge, Shove, Stall, Twist, RAM 3 | same | PASS |
| 6 | p2 lanes after Twist: +1 at 17 (s3), 10 (s4), 30 (s5); +2 at 18 (s0), 34 (s1), 21 (s4), 28 (s5) | same (28 = Worm 18 + Adjuster 10) | PASS |
| 7 | Census greedy win 64 %, 5.0 turns | fresh seeds 101-160: 40/60 = 67 %, 5.25 turns, 11.4 % of max HP taken per turn (census 13 %) | PASS (within noise) |
| 8 | Selftests | `play.py --selftest --rules D4_E4`: PASS, preview == resolve every turn. `sim.py --selftest`: 0 mismatches over 201 turns, shared-rotation checks 120 / 1278 units, PASS | PASS |
| 9 | rules.md unit hits "Packet 16 / Worm 12 / Payload 28" (E3 final-numbers paragraph) | sim defaults 13 / 10 / 26 (README E4 agrees with the sim; the plates use 13 + 4 per ring) | FAIL (rules text out of date) |

Side finding: on the plate state, **Twist -1 is the better Twist** (next turn -44 against Twist +1's -51). The plate demonstrates the weaker direction, and the card face ("Whole wave turns 1 extra") does not show that you pick the direction.
The random-play selftest loses all three seeds in 3 turns (HP -92 / -36 / -11). Careless play is punished very fast. That is intended threat, but worth watching for new players.

## 4. Step-3 landing test (no hover)

Method: read the units' sectors from the rim chips (0 at 12 o'clock, clockwise). For ring d, add the first d WAVE TURNS cells. Predictions were written to `critic_pl5/landing_predictions.md` before the sim check. Caveat: I had read rules.md first, so I knew the rule "ring d sums the next d steps". A new player has to learn it from the "N lands" ticks.

**p1_decide (schedule HOLD, +1, +1)**

| Unit | Read | Predicted | Sim | |
|---|---|---|---|---|
| Packet 17 | ring 1, s2 | s2 TURRET | s2 TURRET | hit |
| Payload 30 | ring 1, s4 | s4 BURST | s4 BURST | hit |
| Packet 21 | ring 2, s2 | s3 SHIELD | s3 SHIELD (p2b tooltip agrees) | hit |
| Payload 34 | ring 2, s5 | s0 BURST | s0 BURST | hit |
| Worm 18 | ring 2, s4 | s5 REPAIR | s5 REPAIR | hit |

**Unseen state: prototype `--shot` seed 23 (schedule -1, -1, +2, with negative steps)**

| Unit | Predicted | Sim |
|---|---|---|
| ring 2 s5 | s3 | s3, hit |
| ring 2 s4 | s2 | s2, hit |
| ring 2 s2 | s0 | s0, hit |
| ring 1 s0 | s5 | s5, hit |
| ring 1 Jammer s4 | s3 | s3, hit |
| ring 1 s1 | s0 | s0, hit |

**11 hits, 0 misses.** The answer is yes: with 3 rings and one shared rotation, a player can say where each unit lands without hovering.

Friction points (time, not errors):
- A ring-0 unit at about 3:30 sits visually between rim chips 1 and 2.
- Lane chips are pushed off their sector centers. `30 -> -30 HP` sits between s4 and s5.
- The bezel "2 lands" tick is an offset, but it sits right beside the absolute rim chip "1" on p1 and "2" on p2. It reads as "ring 2 lands in sector 2".
- Negative steps cost noticeably more thought than positive ones.
- The slice under the landing sector also depends on future tower turns, which the player must add in their head.

## 5. Parity list and sheets

Sheets (fallback refs):
- `D:/rc_tmp/combat_critic/critic_pl5/sheet_A_p1_p2b_vs_itb_balatro.jpg`: p1 and p2b against ITB itb_1 and Balatro balatro_1.
- `D:/rc_tmp/combat_critic/critic_pl5/sheet_B_p1_nowords_vs_itb_balatro.jpg`: p1 and p1_nowords against itb_3 and balatro_3.
- `D:/rc_tmp/combat_critic/critic_pl5/sheet_C_p3_p2_vs_sts_mt.jpg`: p3 and p2 against StS sts_1 and Monster Train mt_1.

| Item | Status |
|---|---|
| One mark per threat (ITB) | ours: 2-3 marks per threat. **Below** |
| One headline number for the decision (Balatro 40 x 2; ours LANDING 46 plus the bill) | **at par** |
| Intent shown on the target (ITB red tile under the hit; our hover yarn to the slice) | at par on hover; **below** without hover (the lane chips float off-center) |
| Enemy kinds told apart by silhouette (StS / ITB distinct sprites; ours uniform red drone clusters, the low-fi had square / zigzag / slash / diamond) | **below** |
| Resolve replay (ITB attack order; our numbered strip) | **at or above par** |
| Hand readability (StS cost + art + title; our cost, family pip, LOUD seal, title, subtitle) | **at par** |
| Visual hierarchy (Balatro and ITB: board brightest, little else; ours: board brightest, 54-59 % luminance per PLATES.md) | at par in luminance, **below** in element count |
| Board held stable after resolve (ITB) | p3 still shows "twist +1 pending", the Trace meter cell lit next to "1 -> 0 fades", TURN 1, and a red-on-red "LAND" bracket label. **Below** (stale state) |

## 6. Changes that would raise the score most (none adds a second layout of the wheel)

**Plate changes**
1. **One number per landing.** Keep the rim lane chip (hit, plus the delta as a second line) as the only place a landing's number lives. Drop the `>N` path labels and the separate `N -> -N HP` chips. Unit chips show only kind and the turns hex; the hit number and HP appear on hover and on ring 0. Raises W, S and N.
2. **Separate the offset from the sector.** Draw each ring's printed offset on its own band as a short yellow sweep arrow ("this ring will slide this far"). Move the absolute sector numbers inside the deck, near the hub. Then the bezel "N lands" ticks cannot be misread as sector chips. Also add a ±1 ghost for Twist, so both directions preview (Twist -1 is the better pick on this very state). Raises P and N.
3. **Kind silhouettes and clean resolve state.** Put the low-fi kind glyphs (square, zigzag, slash, diamond) as large white decals on top of each drone. On p3, clear "twist +1 pending", sync the Trace meter to 0 and fix the contrast of the LAND bracket. Raises N and S.

**Rules changes**
1. **Twist bends one ring, not the whole wave.** You choose ring 1 or ring 2 to turn ±1 extra this step. The printed shared rotation stays the only automatic motion. This breaks the rigid-body sameness with Nudge, so Twist does something no tower card can: it splits a ring pair. Price it at Trace 2. Risk: E3 found that multi-ring Twist pushed the plan cap to 7-36 % of turns. Re-census before adopting. Raises D and Novelty.
2. **Steps from {0, +1, +2} only (the wave always turns clockwise).** Landing becomes "count forward", the backward-arc case disappears from the art, and the seed-23 kind of state stops costing signed arithmetic. Needs a census to confirm that D holds: the -1 steps may be doing work in the 43 % real_choice. Raises P and N.

## 7. Ceiling with unlimited polish

| Letter | Now | Ceiling | What caps it |
|---|---|---|---|
| W | 6 | 8 | 10-13 units on 3 x 6 cells plus the Adjuster orbit is inherently a lot to point at |
| P | 7 | 8 | the landing slice = sector + signed step sum - future tower turns; always mental arithmetic, and Stall/Shove exceptions change it |
| N | 5 | 6 | timing (ring depth) and step sizes need numerals or pips; the kinds and costs cannot be fully iconic |
| D | 7 | 8 | the rigid wave (shared rotation) makes the two levers partly commute; Pull and Firewall are niche (4-9 %) |
| C | 7 | 8 | 4-5 turn fights (a known miss, 5-9 target) keep the arc short; carry-over is abstract (slice HP, Heat) |
| **/50** | **32** | **38** | |
| Novelty | 7 | 7 | polish does not add novelty; only rule change 1 could raise it |
| **/60** | **39** | **45** | |

## 8. Unverified
- Exactly how often a best line's Twist could be replaced by an opposite Nudge with the same outcome (the rigid-wave claim is analysis, not measured).
- The "+3 far" orbit chip (bottom, about 5 o'clock): which sector it marks, and whether that matches `sim.sched`.
- Whether rules change 1 (single-ring Twist) keeps the plan cap under the E4 2 % mark; whether rules change 2 keeps real_choice at about 43 %.
- The Adjuster drawn hovering over the deck margin at s5 (an art-pass plate choice, since it shares the cell with the Payload): not judged as a rule; it reads as "off board / far", which fits phase 0.
- The Twist -1 backward arc: no frame shows one, so it is not reviewed.
- Growth chevrons, Firewall, Stall and Shove/Pull marks: not in any plate state, so not reviewed.
- Fresh Steam screenshots: not fetched (consent); the fallback set from 2026-10-26 was used.
