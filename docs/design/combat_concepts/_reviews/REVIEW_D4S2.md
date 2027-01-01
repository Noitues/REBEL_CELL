VERDICT: The spinner-only view does not yet hold up against the grid version. It wins on spatial reading (what lands on which slice, the wedge cost), but it loses the exact "arrives as" numbers for T+2/T+3 and the Adjuster strip. Its hit badges show current hit, while the legend says "on arrival". Labels collide and clip. So planning two turns ahead takes holds, and turn 3 is already crowded (score 26 vs 30).

# Review D4s2: fresh critic (Shifting Waves spinner-only vs grid, H1 reference)

## Scores (visual polish not scored)

| entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| E2-SPIN (Shifting Waves, spinner only) | 5 | 5 | 4 | 6 | 6 | **26** | 6 | 7 |
| E2-GRID (same rules, + ARRIVES AS grid + code-base row) | 6 | 7 | 5 | 6 | 6 | **30** | 5 | 7 |
| H1 Code-base Tower (reference) | 7 | 7 | 6 | 7 | 7 | **34** | 7 | 6 |

D and C use the same rules for both E2 entries. Presentation still changes how deep E2 *feels*. The core decision is "bend the ring that lands in 2-3 turns". In the spinner view, the exact T+2/T+3 arrivals are visible only one ring at a time, by holding a tag. A human will drift towards the greedy this-turn play (greedy 62 % vs lookahead 72 %), so the depth the census measures is harder to reach. I kept D at 6 for both, but the spinner is the weaker 6.

### Cold N notes (written before reading rules)
- **E2-SPIN f2_nowords.** Two plans side by side, left selected (yellow). The tower is a 6-wedge hub with two grey, crossed-out wedges (broken). Enemies sit on 4 rings, with red/pink arcs around the hub, so "danger lands here" reads. A white beam from the hub to a skull says "my gun shoots the boss", and plan B has two beams to two targets. A brown wedge marks one sector, meaning unknown. The three right-hand bars (yellow long, red, pink) have no icon, so I can only guess "damage out / damage in / ?". Tiny yellow arc glyphs at 9 o'clock, ticks on the outer rim and the cards' red eye-dots: unreadable cold. I can't tell which plan is better without numbers, except that the yellow bar is longer on A.
- **E2-GRID f2_nowords.** Same wheels, smaller. Under each plan is a 6-segment green bar row, which reads at once as "my six slices' health after this plan" (A keeps 3, B keeps 3, in different places). A side panel lists each plan's cards with cost pips and an eye on B's orange card, so "B is loud" reads. This is better cold than the spinner: the code-base row is the one thing a no-words player can compare.
- **H1 f2_nowords.** Tiles in a ring with symbols (bolt, shield, battery, turret). Yellow lines go from the bolts to the boss bar and cyan lines from the turret to a packet. The boss bar is visibly lower on A. There are 4 card chips, outcome bars, and a dot meter (5 orange on A vs 1 on B: "A costs more of something"). It is the clearest cold of the three: one target, plain lines, and the meter difference is visible.

## Per entry

**E2-SPIN.**
- Works: landing is drawn where it hurts. The inner rim band sits over the slice that takes this turn's hit, the outer band shows next turn's, and the wedge chips "+4 / -6" put the code-base cost on the slice itself. Dashed paths with ">N" show where a ring-1 unit will land and how big. The f5 hold is a strong idea: everything else dims, and ring +2's landing and arrival hit (24, 18, >24) ghost onto the rim.
- Biggest flaw: the yellow hit badge is the unit's *current* hit, not its arrival hit. The code is `hit_value = UNIT hit + g` (sim.py l.137). The legend says "hit it deals on arrival", but the ring-1 packet badge reads 16 and it arrives as 20 (the grid T+1 cell and the ">20" path agree). Since growth is the main reason to act early, the main number on screen is wrong for every unit beyond ring 0.
- Also: labels clip and collide. "14" is cut to "'4" by the wedge in f1, f2 and f4. In f4, "20/24" overlap, "30" sits on a packet, the Adjuster hides a "16" and a worm hides a "14". The ring rotation glyphs (the actual rule) are 4 tiny arcs bunched at 9 o'clock, on top of the firewall tint.
- Number check: **PASS**. f3 says line A deals 35: Strike 8 + BURST 14 on the Adjuster + BURST 11 on the Worm + Firewall 2 = 35. Adjuster 24 -> 16 -> 2. Take 3 = Worm 14 - rider 5 - 6 absorbed. HP 51 -> 48. The header "landing 28" = 14 + 14 from the two ring-0 worms. `python sim.py --selftest`: PASS (202 turns, 0 mismatches, 69 rim checks).

**E2-GRID.**
- Works: the ARRIVES AS table gives every sector's arrival for 4 turns, with rotation and growth applied, the unit HP as a number, and the hit as it lands. The facing-now header row ties columns to slices. The Adjuster strip spells out "now / T+1 strike 10 / T+2 far / T+3". The code-base row per plan is the best no-words element in E2.
- Biggest flaw: two layouts of one state. The wheel and the table restate each other, so the eye has to map columns to wedges, and the mapping shifts as the tower turns. The designer already ruled this out for the final game. The f4 table is also dense (14 filled cells).
- Number check: **PASS**. In f1, T+2 packets show 24 = Packet 12 + 3 carets x 4 growth. The T+3 Payload shows 38 = 26 + 12. The f1 NOW row 14 + 14 = "landing 28".

**H1 (reference).**
- Works: one readable target (the boss bar on top), lines from guns, and a printed clockwork step with a mini-ring for next turn's facing. The 3-turn strip has dials. Card use is the most even of the three (Spin2 15 % to Nudge 40 %). Lookahead beats greedy by +17, and two_turn_gain share is 34 %.
- Biggest flaw: the enemy side is a list of packets, and the strip of dials beside the ring is again a second reading. Overclock and Cloak are bookkeeping, not spatial play.
- Number check: **PASS**. f2 line A shows Adjuster -24 (Overclock BURST 2 x 8 + BURST 8), and 117 -> 93 matches frame_check.txt.

## Spinner-only: lost / gained versus the grid

**Lost or harder:**
1. Exact arrival hit for T+2 and T+3 units. The grid printed 24/18/38/22 per cell. The spinner shows current hit (mislabelled) plus pink carets, and the arrival value only while one tag is held.
2. Several rings at once. The grid let you compare the T+1, T+2 and T+3 rows. The spinner ghosts one ring per hold, so you can't see "T+2 hits sector 3 for 24 *and* T+3 hits it for 18" together.
3. Unit HP as a number. The grid printed 8 / 11 / 6 over each unit. The spinner has only a bar, and HP decides Strike and BURST kills.
4. The Adjuster 4-turn strip, with phase words (far / in range / strike 10). It is now 4 rim ticks scattered around the circle ("+3 16", "+2", "+1", "now 10"), color-coded only, with tiny labels. I can't see "in range 2 turns of 3" anywhere.
5. The no-words code-base row (6 segments after each plan). The spinner's three unlabelled bars are less legible cold.
6. Per-sector landing totals as plain numbers. The rim band numbers (20, 14, 10) are clipped or overlapped in 3 of 5 frames.
7. Line card list with costs. The cards carry A/B stamps instead, which is fine with words, but nowords loses which cards each line used.

**Gained or easier:**
1. No column-to-slice mapping. The band lies over the slice it hits and turns with the plan.
2. Slice cost on the wedges (+4 / -6 chips), next to the rim band that causes it.
3. Paths for next-turn landers show the rotation visually, not as a number.
4. The hold ghost (f5) is a good focused view: dims the rest and answers "where does this ring land".
5. Bigger wheels and one picture per plan, so A vs B reads as two pictures and not two tables.
6. The outer-rim Adjuster tick is located at the sector it will strike, which the strip never showed spatially.

**Is the spinner alone enough to plan 2 turns ahead?** It is enough for this turn + next (inner and outer band, plus paths), as long as the badge mislabel is fixed. It is not enough for the third ring, which is where wave bending pays (Stall, Pull and Shove target rings 1-2, and growth +4 per ring). That needs a hold per ring and memory between holds. The Adjuster's 2-in-3 range pattern also can't be read at a glance.

## The 5 changes to the spinner-only view (ranked; nothing restates the wheel)
1. **Badge = arrival hit.** Draw the yellow badge as the hit the unit lands with (rotation + growth applied, the grid's number), with the turns-to-land as a small number on the badge's left edge ("2|24"). Keep the current hit only as caret count. Fix the legend line.
2. **Four-lane rim.** Replace the two rim bands with 4 thin concentric lanes outside the tower: T0 thick filled, T1 hollow, T2 and T3 thin dashed. Each lane gets one sector-centered number (the summed arrival hit) that never sits under a wedge. This is the ARRIVES AS table folded into the rim of the same wheel: two turns ahead without a hold, and the hold stays for detail.
3. **Rotation drawn on its ring.** Put each ring's printed step as a chevron trail along the ring itself, repeated in all 6 sectors (e.g. 2 chevrons per step, in a per-ring tint matching its +1/+2/+3 tag), not 4 glyphs bunched at 9 o'clock. On hover, a unit shows its full step-by-step path to its landing slice.
4. **Label layout pass.** Add collision avoidance with leader lines for badges, rim numbers and HP. Clip nothing under the hub (the "'4" case). Put unit HP as a small white number inside the shape when it is below max (HP decides kills). Offset the Adjuster from units in the same cell (today it hides a "16").
5. **Adjuster orbit + icon bars.** Draw the Adjuster's next 4 positions as a dotted orbit on the outer rim, joined in order, each tick with a phase glyph (far = grey hollow, in range = yellow ring, strike = red bolt + value), plus "in range in N" on the skull. In the plan panels, give the result bars the icons the game already uses: bolt/skull for deal, heart for take, wedge for slice HP, eye for trace. Then the cold no-words compare works.

## 3 rules changes for E2 (raise D / C)
1. **Pull is dead (1 % / 0.5 % of best lines). Make it pull the Adjuster one ring inward for the turn** (in range, Block stripped, LOUD). In H1 that took Pull to 34 %. It ties the wave lever to the BURST-alignment decision and adds a second route to "in range".
2. **Replace Scramble (5 %) with Twist: one ring turns ±1 extra on its next step (2 RAM, +2 Trace).** This is a direct, readable lever on the printed rotation. It rewards reading ring 2-3 (two_turn_gain share is 25 % against a 35 % target), and it asks the view for nothing new: the chevrons from change 3 show it.
3. **Make the code base bleed more: SHIELD absorbs 1.5 raw per HP (blocks 13-14, was 18), and Firewall stays until it has burned 2 units instead of 2 enemy phases.** Raw incoming is 27 %/turn but only 11 % gets through (D3 target 12 %, missed), so mis-facing barely hurts. Thinner shields make the -N slice HP line bite (C). A longer Firewall (8 %) becomes a positional set-up you plan around.

## Riskiest things to prove in the real Godot game
- Legibility at the late-fight density. f4 (turn 3, landing 44) already has about 20 units with overlapping badges. Measure turns 6-10 at 1280x720 with the label-collision pass, not turn 2.
- Sector-locked rim vs turning tower while previewing a Nudge or Spin. Players must read the bands as staying with the waves while the wedges move under them, so prove it with motion, not a still frame.
- Hold-to-ghost discoverability with mouse/keyboard, and whether players actually use it before committing. If they don't, play collapses to greedy.
- Preview == resolve with growth, rider, jam and firewall ordering in GDScript. The sim's selftest passes, but each of these is a place a port can drift.
- That four rim lanes (change 2) stay readable without becoming a second table.

## unverified
- Line B's numbers (deal 27, slice HP -3, trace 4): not traced through sim.
- f5 ghost values (24, 18, >24) against sim's T+2 landing: plausible from the grid T+2 row, not checked cell by cell.
- The census figures were not re-run (only `--selftest` was run).
- The Ghost wheel and reward slices: not exercised.
- The Shield 1.5 absorb and Twist proposals have no sim run: their effect on win rates is unknown.
