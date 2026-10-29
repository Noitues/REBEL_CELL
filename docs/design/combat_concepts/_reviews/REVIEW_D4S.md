VERDICT: The spinner-only view holds for "this turn + next turn" (rim arcs, paths, wedge cost badges all work), but it loses the T+2/T+3 arrivals, the per-unit hit values and the Adjuster's 4-turn strike strip, so it scores 3 below the grid version and cannot carry 2-turn planning on its own yet.

# Round D4s: fresh critic (Shifting Waves spinner-only vs grid, H1 reference)

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| E2-SPIN (Shifting Waves, spinner only) | 5 | 6 | 5 | 5 | 6 | **27** | 7 | 7 |
| E2-GRID (same rules + ARRIVES AS grid) | 6 | 7 | 5 | 6 | 6 | **30** | 7 | 7 |
| H1 (Code-base Tower, reference) | 7 | 7 | 6 | 7 | 7 | **34** | 7 | 6 |

D and C are the same rules for both E2 entries. I gave E2-SPIN one less on D: the rules are as deep, but a player shown only T+0/T+1 sums cannot use the ring-3 and ring-4 information that makes look-ahead pay. On the spinner it plays as a one-turn game.

## Cold N notes (written before reading any rules)
- **E2-SPIN f2_nowords:** Two boards side by side, so two candidate plans (yellow = chosen?). Enemies sit on concentric rings in sectors around a 6-wedge tower. White arrows from wedges to enemies read as "shoots". The red circle reads as a danger boundary. Red arcs hug the tower, so something hits there; I could not tell which arc is "now" and which is "later". The brown wedge on the left is a mystery (danger zone? landing band?). Yellow arcs with dots on the left horizontal axis: no idea. The bars next to units are HP, I guess. Cards: cyan = turn something (one or two dots = 1 or 2 steps?), orange = costly, the eye+dots look like "being watched". With the words stripped I could not see any outcome difference between A and B.
- **E2-GRID f2_nowords:** Same wheel, smaller. The yellow/red/green bar rows under each board (deal / take / code-base pips) make A vs B comparable at a glance: A deals more, B's green pips sit elsewhere. The side panels show the card sequence. Easier to compare than the spinner version, even though the wheel itself is busier (small red dot clusters).
- **H1 f2_nowords:** It reads at once: my tiles (bolts, shield, turret, battery) face enemy pentagons, yellow lines go to the boss bar at the top, and the red arc is the danger side. The bottom bars compare A and B. The orange dot track reads as a countdown. It is the cleanest of the three.

## Per entry
**E2-SPIN.** What works: one wheel holds this turn's landing (inner rim arc + number), next turn's (outer arc), dashed paths for units landing next turn, now/+1/+2/+3 ring tags and -6/+4 badges on the wedges. The f3 view, with the log beside one wheel, reads well. Biggest flaw: the only hit information is a per-sector rim sum, two turns deep. There are no per-unit hit numbers (the numbers on units are HP), and rings +2/+3 must be rotated in your head using small yellow pip-arcs that the legend never explains. The rim labels also collide: f4 bottom sector "10" overlaps "18", and the upper-left "2x"/"14" are clipped by the wedges. Number check: f4 inner-rim labels 20 + 10 (Adjuster strike) + 14 = 44 = header "landing 44", matching the grid's NOW row (20 / 10 / 14). **PASS.**

**E2-GRID.** What works: "ARRIVES AS (rotation + growth applied)" turns the hidden rotation into a lookup table. With the 4-turn Adjuster strip (now 10, T+1 far, T+2 in range, T+3 16) the whole plan is one read. Biggest flaw: the wheel and the grid say the same thing twice, so the eye has to bounce between them. Wave cards stay weak: Pull 1 %, Scramble 5 %, Firewall 8 %. Number check: T+1 Packet in sector 4 shows hit 24 with 3 carets = Packet hit 12 + 3 x GROW 4 (sim.py `UNIT['Packet'].hit=12`, `GROW=4`). f3 log: Strike 8 + BURST 14 + BURST 11 + Firewall 2 = dealt 35. Worm 14 - rider 5 - slice absorb 6 = 3 taken, HP 51 -> 48. Slice -6 + REPAIR 4 = -2. **PASS.** `python sim.py --selftest` also PASSES: 202 turns, 0 mismatches, forecast 85/85, rim 69/69.

**H1.** What works: big, labeled tiles; each line prints its slice-HP bill and Trace; the census is the strongest (lookahead +17, two_turn share 34 %, HP taken 13.8 %, card use spread 12-41 %). Biggest flaw: the clockwork turn plus Lock adds a hidden "where will I face next turn" step (the mini-ring is not obvious in f2), and Pull/Cloak/Overclock lean on Trace bookkeeping. Number check: line A, Overclock BURST 16 + BURST 8 = Adjuster -24, 117 -> 93. Trace 2 + 2 (burst-boost) = 4, +1 enemy phase = 5 ("4 -> 5"). **PASS.**

## Spinner-only: lost / gained
**Lost or harder to read**
1. Per-unit arriving hit (the "20 / 24 / 38" in each grid cell). The spinner only gives sector sums, and the unit labels are HP, so "which unit is the big one" is gone.
2. T+2 and T+3 arrivals. The rim shows only now and next. Rings +2/+3 must be rotated mentally by their pip-arcs, and growth (+4 per ring) must be added in your head.
3. The Adjuster's 4-turn strip: in-range turns, strike value (10/16) and strike sector 3 turns ahead. The spinner shows only 3 cycle dots under the skull and a small skull on the inner rim for this turn.
4. "Facing now" row: which wedge type sits under which sector. You now read it from small wedge icons, and broken or jammed wedges turn gray with no label.
5. A-vs-B comparison bars (deal / take / code-base pips). The spin f2 moves them to a text column: readable, but no longer pre-attentive. In nowords the spinner comparison is blank, while the grid's bars still compare.
6. Label collisions: inner and outer rim numbers overlap in the bottom sector (f4 "10/18"), wedges clip numbers, and in f4 the Adjuster skull overlaps a Packet and a Jammer in the bottom sector.
7. Unexplained marks: the brown wedge (Firewall sector? landing band?) and the yellow pip-arcs (ring rotation) are not in the legend.

**Gained or easier**
1. One place to look: damage lands where it is drawn, with no eye bounce to a table.
2. Dashed paths show where next turn's units land in space, which beats decoding a grid column.
3. Wedge badges (-6 / +4) put the code-base cost on the slice that pays it.
4. Turning the tower is spatial: you see a wedge move under an arc. The grid needed the "facing now" row to be re-read after every Nudge.
5. The f3 log beside one large wheel is clearer than log + grid + wheel.

**Enough to plan 2 turns ahead?** Only for "this turn + next turn", and only by sector sums. It is not enough for the Adjuster's in-range-turn setups (BURST under the strike sector 2-3 turns out) or for Stall/Pull decisions on rings 2-3. Those are exactly the decisions the census credits for the lookahead gain.

## 5 changes to the spinner-only view (ranked; no second layout of the wheel)
1. **Per-unit hit badge.** Draw a yellow hit number on every unit (as in the grid's cells), with HP as the bar only. Add a "will arrive as N" ghost number on the dashed path end for next-turn units. (P, W)
2. **Third rim band for T+2 on hover/hold.** Holding a ring tag (+2 / +3) draws that ring's arrival arcs on the rim with rotation and growth applied, and dims the other rings. It is the same wheel, just a filter. (P, D-felt)
3. **Adjuster track on the outermost rim.** Four small notches at the sectors where it will strike in each of the next 4 turns, each with its strike value (10/16) and a "far" gray notch for out-of-range turns, replacing the 3 dots under the skull. (W, P)
4. **Fix rim legibility.** Inner (this turn) labels go inside the arc and outer (next turn) labels outside, never on the same radius. Units in a cell with the Adjuster fan out sideways. Broken wedges get an X and jammed wedges a lock icon. (N, P)
5. **Explain or remove the unexplained marks.** Give the brown Firewall sector a flame-edge icon plus its 2-phase countdown pips, and give the ring rotation arc a legend line ("ring turns N sectors on arrival"). In nowords A/B, show the deal/take/slice pips as three small bars under each board label, so plans compare without words. (N, W)

## 3 rules changes for E2 (raise D/C)
1. **Make the wave cards act on the far rings.** Pull at 1 % and Scramble at 5 % are dead. Let Pull or Scramble target rings 2-3 (cheaper, quieter), so bending a ring 2 turns out becomes a real alternative to turning the tower now. This should also lift two_turn_gain share from 25 % toward the 35 % target.
2. **Raise HP taken (11 % vs 12 % target) through the Adjuster.** Make the phase-2 strike scale with Trace, or ignore shields when the Adjuster is Pulled in. Then consequences come from the boss you can plan around, not just from more packet chip.
3. **Make the rider a choice.** Today the -5 rider goes automatically to the biggest hit. Let the player assign it to a sector (or let it bank 1 turn), so tower cards gain a targeting decision rather than a passive discount. That gives more real choice in the 24 % "both" turns.

## Riskiest things to prove in the real Godot game
- That players can read ring rotation and growth on a spinning wheel at all. The concept rests on "what lands is not what you see"; test with no-words players whether they predict a T+2 landing correctly without the grid.
- Rim label clutter at 6 sectors x 2 bands plus the Adjuster, at text 1.0 and 1280x720, while the wheel animates.
- Hover/hold forecasts (change 2) staying responsive, and preview == resolve holding for the 865-plan worst case.
- Whether the slice-HP carry-over (21.8 of 42 lost per fight) is fun or a slow death spiral across a run, given REPAIR and camp prices.

## unverified
- What the brown wedge means exactly (I took it to be the Firewall sector from the f3 "Firewall burns Jammer in sector 4" line; not confirmed in rules or legend).
- Whether the spinner forecast arcs re-draw correctly as the tower is turned mid-plan (static frames only).
- The Adjuster strike sector 3 turns ahead on the spinner: I did not find it drawn.
- E2 Ghost wheel play; H1's selftest.txt not opened; the H1 mini-ring for next turn's facing not located in f2.
- The census itself was not re-run (only `sim.py --selftest`).
