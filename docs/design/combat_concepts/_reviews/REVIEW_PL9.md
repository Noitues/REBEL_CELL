VERDICT: Shifting Waves E8 is a novel, honestly-previewed combat whose bill, hover and Trigger rows are exact. Two things hold it near 30/50: outer-ring units are hard to read from the board (where they land, what they hit for), and the census shows little reward for planning ahead.

Round PL9, fresh critic. Kind: naive design review of the plates plus a headless check of the prototype. I opened no earlier review, scoreboard, docs/design/, other plate folder or D:/rc_scratch/.
References: I used the fallback set `D:/rc_tmp/combat_critic/refs/` (Steam store screenshots, see its SOURCES.txt). Nothing was fetched fresh, because downloading needs the user's consent.

## 2. Scores

| letter | score | one-line reason |
|---|---|---|
| W what / why / when | 6 | Ring labels (NOW W1 / +1 W2 / +2 W3), the "+1 THIS TURN / NEXT / THEN" arc, card subtitles and the bill equation say what and when. "Why this unit hurts" is only chevrons, and growth is not shown until it happens. |
| P outcome predictability | 7 | Preview equals resolve (selftest PASS), the bill adds up exactly (3 of 3 checks PASS) and the hover readout matches the sim. From the board alone it is much worse: I missed the landing sector and hit of both outer units in the blind test. |
| N no-words | 5 | Cold, I guessed the loop (rotate rings, the skull spoke is the firing line) at about 40 % confidence. I could not map the pip ledger to units, tell enemy bands from anything else, or decode the pink circles. The no-words plate still shows "BREAKER". Blind landing test: 11.5 / 16. |
| D decision depth | 6 | Trigger is in 44 % of best lines, Twist in 16-22 %, every card is in at least 5 %, and random play loses 100 %. But real choice is 54 % (target 64 %), forecast value is 21 % (target over 34 %), and the strong policy takes more damage than lookahead (10.6 % against 9.1 %). Looking ahead barely pays. |
| C consequences felt | 6 | 13 HP drawn as pips with the struck ones shown, slices that go intact / cracked / broken, a shield pop, an armor bounce, and a 7-step resolve chain (p3). Slice damage carries past the fight. Most landings are 1-2 pips through, so single turns feel small. |
| **/50** | **30** | |
| Novelty | 7 | Concentric wave rings that step inward on one shared printed rotation, against a tower wheel you turn, with a Trigger that fires a unit early through the rings inside it. I know no shipped game built on this. Bent lanes are still lanes, though (a PvZ ancestry), so it is not a 9. |
| **/60** | **37** | |
| S screen read | 5 | The board is busy (about 59 pips on the board at turn start, up to 110). Pink is overloaded: ghost wave arcs, magenta units and pink buttons. The orange schedule arc and the brown 0-step boxes compete with the rim. |
| Fit | 7 | A tower being breached by data waves suits the hacker fantasy, and SEND IT / Trace / Heat fit the tone. |

Anchors used: Into the Breach about 44, Balatro about 42, Slay the Spire about 38, Monster Train about 33.

## 3. What works / biggest flaw / number checks

**What works**
- **The bill is an equation that adds up:** RAW − SHOT − RIDER = LANDS = THROUGH + ABSORBED. This is the Balatro chips × mult move, applied to defense, and it is the best thing on the screen.
- **The Trigger comparison rows (p2) make the choice legible.** Into the Breach shows outcomes before you commit; these rows (NO TRIGGER / TRIGGER WORM / TRIGGER PAYLOAD as pip bars) do the same. The yellow and red path, with X marks where the hit strikes a unit, is clear.
- **Gun tracers work.** The cyan dashed lines from each slice to its target, plus the green circled X on a unit the guns kill, were the one thing I read correctly with no help: unit B in the landing test.
- **The p3 chain strip** (Twist > Trigger > Nudge > guns > lands > bill > step in) is a good teaching read of the turn order.
- **The designer's ruling holds:** everything is on the wheel and no grid restates it.

**Biggest flaw:** from the board, you cannot tell where an outer unit lands or how hard it hits.
- Its landing sector needs mental addition of the schedule arc.
- A 0 step is drawn as an absence (dim brown boxes), and I misread it as +1 on p1b.
- Its chevrons show today's hit, not the hit at landing (growth +1 per ring, then guns and Firewall).
- The fate tag (dots for turns until it lands, red marks for HP it costs) is small and sits on the unit, not on the slice it will hit.

So the game is predictable only through hover and the bill, never at a glance. Into the Breach paints the target tile.

**Rules-side flaw (census):** the skill ceiling is low. Lookahead-2 with wider search takes 8.9 %, lookahead-2 takes 9.1 %, best-of-3 rollouts take 10.6 %, and no policy reaches the 0-5 % band. Forecast value is 21 %. Twist lines up a Trigger hit in only 9-14 % of them. The sealed Ring changes nothing: the ablation row is identical. It is a readability state with no decision behind it.

**Number checks**

| # | claim | source | result |
|---|---|---|---|
| 1 | p1 bill: RAW 14 − SHOT 2 − RIDER 0 = LANDS 12 = THROUGH 7 + ABSORBED 5; YOU 13 → 6 | sim at seed 178 turn 2, reached by the census greedy line on turn 1 (the same route as play.py make_shot). Pre-gun hits 4×2 + 3×2 = 14; sim preview raw 12, taken 7, HP 6 | **PASS** |
| 2 | p2: Trigger Worm leaves taken 1 (LANDS 4, THROUGH 1, ABSORBED 3); Trigger Payload row shows 9 through | sim `Trigger 4`: taken 1, two hits of 2 onto BURST / SHIELD. `Trigger 5`: taken 9 | **PASS** |
| 3 | p3: Twist + Trigger + Nudge gives LANDS 3, THROUGH 1, ABSORBED 2, rider 1 | sim (any Twist, Nudge +1): taken 1, land values 2 + 2, rider −1 = 3 | **PASS** |
| 4 | p2b hover: Payload "lands in 2, 4 per slice, costs 8: REPAIR 4 + BURST 4" | sim fate id 5: lands k = 2, (REPAIR 4 → 4 HP), (BURST 4 → 4 HP) | **PASS** |
| 5 | census greedy win 61 % (seeds 1-100) | my run, fresh seeds 201-240 (mini_census.py): greedy win 52 %, Trigger in best line 42 % (census 44 %), 6.35 turns | **PASS within noise** (n = 40, SE about 8 points; reads a little low) |
| 6 | play.py selftest | `python play.py --selftest`: PASS (25 turns, 16 Triggers path == resolve) | **PASS** |

Side note: p3's hero plan (Twist + Trigger + Nudge) takes 1 HP. Greedy finds Trigger + Nudge −1 + Nudge +1 for 0 HP, and the plate's Twist changes nothing this turn. The plate teaches a weaker line than the best one.

## 4. Step-3 landing test (board only, before hover)

- **Blind, scored:** p1b (seed 125 turn 3). I wrote the calls to `landing_calls_p1b.md` before dumping that seed's state.
- **Not scored:** p1 (seed 178 turn 2). I had already dumped that state for number check 1, so a call on it would not be blind.

| unit | my call (ring / sector / fate / hit pips) | sim truth | ring | sector | fate | pips |
|---|---|---|---|---|---|---|
| A Jammer w2 | NOW / 5+0 / lands now / 4 on sector 0, "3-4" on sector 5 | NOW / 5+0 / lands now / 4 + 4 (TURRET 3 HP, SHIELD 2 HP) | hit | hit | hit | half |
| B Jammer w1 | +1 (unsure) / 4 / shot dead now (green X) | +1 / 4 / dies at k = 0 (BURST shot, 1 HP) | hit | hit | hit | hit (moot) |
| C Packet w2, warded | +2 / now 1+2 / lands T+2 at 3+4 / 2 per slice | +2 / 1+2 / lands T+2 at **2+3** / **4 per slice** (grown), 7 HP to you | hit | miss | hit | miss |
| D Packet w1 | +2 / now 5 / lands T+2 at 1 / 3 | +2 / 5 / lands T+2 at **0** / **1** (guns and the Firewall at sector 0 wear it down), 0 HP to you | hit | miss | hit | miss |

**Score: 11.5 / 16.**
- **Units landing now or shot dead now:** read almost perfectly (7.5 / 8).
- **Units landing in two turns:** both landing sectors and both hit counts missed.
- **Cause of the sector misses:** the schedule was [+1, 0, 0]. The 0 steps are drawn as dim brown boxes, which I read as "+1 again", the same as p1.
- **Cause of the pip misses:** chevrons show today's hit. The landing hit includes growth (3 → 4) and wear from guns and Firewall (3 → 1), and neither is drawn on the board.
- **Shield and armor glyphs:** the cyan bracket, steel rim and padlock-as-ward were readable once one plate had taught them.

## 5. Parity list and sheets

Sheets:
- `D:/rc_tmp/combat_critic/critic_pl9/sheet_p1_vs_refs.png`: p1 next to itb_1, balatro_1, itb_3.
- `D:/rc_tmp/combat_critic/critic_pl9/sheet_p2b_vs_refs.png`: p2b next to itb_4, balatro_3, itb_5.

| # | parity gap | reference does | we do |
|---|---|---|---|
| 1 | Landing target on the board | ITB paints the attacked tile red, with an arrow from the attacker. itb_4 even numbers the attack order. | The target slice is in the hover text and the bill only. Rim ghost chips exist only for the Twist (p2). |
| 2 | One focal number | Balatro: one big chips × mult box, everything else small | Three equal-weight pip rows (YOU / RAW / NEXT) plus stars plus RAM / Trace. The eye has no anchor. |
| 3 | Damage-to-you on the HP bar itself | ITB grid defense and Balatro score both preview the change in place | Done well (struck HP pips in YOU). Parity met. |
| 4 | Board density | ITB: about 8 units on 64 tiles, flat colors | 4-6 wide units, 3 ring textures, hatching, padlocks, chevrons, dots, cream segments, orange arc, 3 pink circles. Too many layers. |
| 5 | Color roles | ITB: red = enemy intent, yellow = player, green = buildings | Pink / magenta is used for units, ghost wave arcs, ring labels and buttons alike. |
| 6 | Unit identity | Distinct silhouettes (ITB Vek, Balatro jokers) | A glyph in a circle on a colored band. Bands of the same color differ only by glyph (M, arrow, slashed 0, list). |
| 7 | Turn order shown | ITB attack-order numbers on the board | p3 has a 7-step strip (good, but only after commit). |
| 8 | No-words plate | ITB still reads with its text stripped | "BREAKER" still shows in the hub. The pink circles and the ledger are undecodable cold. |

## 6. Changes that would most raise the score (no second layout of the wheel)

**Plate changes**
1. **Landing chips on the tower rim, for every unit.**
   - **What:** on the slice each unit will hit, draw a small chip in the unit's color. Its chevron count is the hit at landing (growth, guns, Firewall and rider applied) and its dots are turns until it lands. This generalizes the p2 Twist ghost chips. It is rim markers, not a second wheel.
   - **Fixes:** both blind misses. Moves P (board read) and N by about 1 each.
2. **Draw the zero step.** On the schedule arc, a 0 step should be its own glyph (a hollow "0" segment, or the Hold mark), not a dim gap. Size the arc segments to the step. **Fixes:** the p1b misread.
3. **One hue per job, and the focal number.**
   - Recolor the ghost wave arcs from pink to a dashed cool white, so magenta means enemy units only.
   - Make LANDS → THROUGH the one big number box (Balatro-style), and push RAW / NEXT into small type.
   - Drop "BREAKER" from the no-words plate.

**Rules changes**
1. **Overkill carries inward on a Trigger.**
   - **What:** when a Trigger hit kills a unit, the leftover pips travel on to the next unit inward, or to the tower.
   - **Why:** it rewards stacking outer units behind inner ones, which is the Twist's job. Today a Twist lines up a Trigger hit in only 9-14 % of them. This should lift forecast value (21 %) and the gap between lookahead and greedy.
   - **Measure:** forecast value, the strong-policy band, and Twist share.
2. **Give planning a carried resource, and cut the inert seal.**
   - Bank 1 unspent RAM into next turn (cap 5).
   - Remove the sealed state, which the census ablation shows changes nothing, or make a Trigger from behind break it.
   - **Why:** this gives turn-to-turn trade-offs, attacking real choice (54 %) and the flat skill ceiling (strong is no better than lookahead). Removing the seal takes one glyph state off the board.

## 7. Ceiling (unlimited polish, same rules)

| letter | ceiling | what caps it |
|---|---|---|
| W | 8 | Rings-as-time is abstract. Polish can label and teach it but not make it concrete. |
| P | 8 | Rim landing chips can close most of the gap. Two-ring look-ahead still needs mental rotation of the tower plus a Twist. |
| N | 7 | 4 unit kinds × 4 defense types × growth / ward / jam is a big glyph vocabulary at about 60 pips per board. |
| D | 6.5 | Rules, not polish: forecast value 21 %, real choice 54 %, strong policy no better than lookahead, most damage forced by the draw and lineup (census note). |
| C | 7.5 | Small counts make each pip matter. Landings of 1-2 through cap the drama per turn. |
| **/50** | **37** | |
| Novelty | 7.5 | Overkill carry-through and Twist alignment would make it more its own game. |
| **/60** | **44.5** | |

With the two rules changes, D could reach 7.5 and the ceiling about 38 / 50 and 45.5 / 60. That is unverified: it needs a census run.

## 8. Unverified
- The references were not fetched fresh; I used the fallback refs folder, dated 2026-10-26.
- The p1 (seed 178) landing test was not blind: I had dumped the state first. The scored test is p1b only.
- I did not rerun the census lookahead, strong or random tiers, real choice or forecast value. I checked only greedy, on 40 fresh seeds.
- I did not run `sim.py --selftest`. Only `play.py --selftest` was run, and it passed.
- What the three pink outer circles predict exactly. I take them to be the future wave arcs W4-W6, but I could not confirm it from the board.
- The "red diamond" fate tags. I found the turn dots but could not clearly see the HP-cost marks at plate scale.
- The Nudge ghost chevrons (a proposal) were not evaluated.
- The S and Fit letters are judgment calls with no census behind them.
- My ceiling estimate with the rules changes applied.

Scratch: `D:/rc_tmp/combat_critic/critic_pl9/` holds:
- `N_note_cold.md` and `landing_calls_p1b.md`
- `d178.txt`, `d125.txt` and `chk178.txt` (sim dumps)
- `mini.txt`
- `dump.py`, `check.py`, `mini_census.py`, `crop.py` and `sheet2.py`
- the sheets, and `crops/`
