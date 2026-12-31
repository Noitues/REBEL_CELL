VERDICT: Shifting Waves E5 is a readable, new kind of combat puzzle. Landings are fully deterministic and I could call them from the plate. It is capped by a dense screen, a p2 Twist table that restates the wheel as a grid (against the spinner-only ruling) and shows the wrong wounded numbers, and best lines that often take 0 HP. 33/50, 40/60.

Round PL7, fresh critic, no earlier review opened. Reference screenshots: I used the fallback `D:/rc_tmp/combat_critic/refs/` (fetched 2026-10-26, sources in its SOURCES.txt). Nothing was fetched fresh, because downloading needs user consent.

## 2. Score table

| letter | score | one-line reason |
|---|---|---|
| W what / why / when | 7 | NOW / +1 / +2 lanes and the DEAL / YOU / BASE / ADJUSTER bill say what lands, where and when; the p3 replay strip says why. The p3 bill does not close (rider missing). |
| P outcome predictability | 7 | Sectors and rings called 10/10 from the p1 board; preview == resolve (selftest PASS). Hit numbers need chips: wounds depend on which unit each gun shoots, and the board does not show that before END TURN. |
| N no-words | 6 | Cold: the core, the enemies, "the board turns", cards and resources all read. Ring depth, turn amount and the rim-chip numbers did not read cold; the option table carries the no-words decision. |
| D decision depth | 7 | Census: real choice 49 %, lookahead 73 % vs greedy 62 %, the line changes because of the forecast on 30-32 % of turns, every card in 6-44 % of best lines. 53 of 674 turns hit the plan cap. |
| C consequences felt | 6 | Slice HP carries over ("repair 3"), Trace becomes Heat ("fight ends now = 2 heat"). HP taken per enemy turn is 9.3 % / 6.8 % (target 10 %, MISS), and the p3 best line takes 0 HP. |
| **/50** | **33** | |
| Novelty | 7 | A turnable code-base wheel against concentric wave rings on one printed rotation: an orrery or combination lock as a telegraph. I know no shipped deckbuilder that does this. Into the Breach's telegraph is the ancestor; the geometry is new. |
| **/60** | **40** | |
| S screen read | 6 | 9 wheel chips, a 4-box bill, a trace bar, a legend and 5 cards, against Into the Breach's near-empty board (sheet 1). Balatro gets away with density because it has one hero number; E5 has five. |
| Fit | 8 | Code base, Trace to Heat, slice damage carried to the campaign, waves of packets and worms: on theme for hacking Solace. |

## 3. What works / biggest flaw / number checks

**What works**
- Landing is arithmetic you can do at a glance. One shared step (+2 here) and the flat totals printed on the ring edges (+2 ring 1, +4 ring 2) mean a unit lands at its sector plus that number. Without the hover I got 10/10 rings and sectors and 6/6 landings on p1 (section 4).
- The lane-style base pads (solid = now, pink outline = +1, dashed = +2) fix ring depth on the target look at 1080p.
- Two levers that compete for one RAM pool: turn the tower (cyan, quiet) or bend the waves (orange, LOUD, costs Trace and Heat). The f2 A/B frame (Firewall + Nudge + Pull 35 / 0 / -6 vs Spin3 33 / 5 / -9) shows a real trade.
- V1 (wounds lower the hit) makes a shot that does not kill matter, and it shows in the plate as `24 -> 10`.
- The p3 replay strip (FIRE / MEND / LAND / BURN / END, nine numbered badges matched to the wheel) is Into the Breach-grade "why".

**Biggest flaw**
- **p2's Twist preview table restates the wheel as a grid.** It has three rows (no Twist / +1 / -1), each with sector cells 0-5. That breaks the designer ruling "spinner only (everything on the wheel, no grid restating it)". p1_nowords carries the same table as pips. The cells are also wrong, because they show unwounded hits (see the number checks). In p1_nowords it is the most readable thing on the screen. That says the wheel alone does not yet carry the "what if I Twist" comparison.
- Second, the design takes 0 HP too easily: the shown best line takes 0 HP, and mean HP taken is under target. The loss is pushed into slice HP and Heat, which feel abstract during the fight.

**Number checks (sim.py read-only, `work/dump.py`, `work/check2.py`)**

| # | check | plate | sim | result |
|---|---|---|---|---|
| 1 | p1 bill (seed 4, turn 2, nothing played) | RAW 52, YOU -33, 19 absorbed, DEAL 14, BASE -11 | raw 52, taken 33, dealt 14, slost 11 | PASS |
| 2 | p1 lanes | now 10 / 32 / 20; +1 s1 24, s3 Worm 20 + Adj 10, s4 24 -> 10; +2 s0 20, s1 24, s4 20 | landing(0..2) the same; s4 is 10 after the TURRET shot | PASS |
| 3 | p2 next-turn cost per Twist | -49 / -24 / -19 (5 / 10 / 11 absorbed) | taken 49 / 24 / 19, absorbed 5 / 10 / 11 | PASS |
| 4 | p2 per-sector cells | no Twist s4 = 24; +1 s5 = 24; -1 s3 = 34 | s4 = 10; s5 = 10; s3 = 20 (Packet 10 + Adj 10); the shot Packet is wounded | **FAIL** (cells show raw, pre-wound hits; the totals are right) |
| 5 | p3 header bill | RAW LAND 14 "62 - 48 shot = 0 you + 9 absorbed" | 14 lands, the rider takes 5 off the Jammer, 9 absorbed | **FAIL** (minor: the rider -5 is not in the equation, so 14 does not equal 0 + 9) |
| 6 | p3 result | DEAL 35, Adjuster 33 -> 28, BASE -6, Trace 5 -> 4 | best line Firewall + Nudge + Pull: dealt 35, taken 0, slost 6 | PASS |
| 7 | p2b hover | Worm ring 2 s0, path 0 -> 2 -> 4, "20 on BURST" | hover_path [(2,0),(1,2),(0,4)], hit 12 + 2 x 4 = 20, slice at s4 = BURST | PASS |
| 8 | prototype | `play.py --selftest --rules D4_E5` | PASS (10 turns, preview == resolve) | PASS |

Note: README.md says play.py / frames_spin.py were not updated for V1. That is stale: frames_spin.py lines 350, 361 and 515 already call `sim.unit_hit`.

## 4. Landing test (step 3): rings and sectors called from the board before any chip

**p1_decide (target look).** Method: sector numbers come from the 0-5 discs on the inner rim (each disc sits in the clockwise half of its sector) and the tower slice order. Ring comes from the base pad style. Landing = sector + the printed band total (+2 ring 1, +4 ring 2).

| unit (board only) | my ring / sector | sim ring / sector | my landing | sim landing | result |
|---|---|---|---|---|---|
| Jammer, 12 o'clock | 0 / s0 | 0 / s0 | s0 now | s0 | hit |
| Payload, 2 o'clock | 0 / s1 | 0 / s1 | s1 now | s1 | hit |
| Packet, 10 o'clock inner | 0 / s5 | 0 / s5 | s5 now | s5 | hit |
| Packet, 10 o'clock outer | 1 / s5 | 1 / s5 | s1 in 1 | s1 | hit |
| Worm, 2 o'clock | 1 / s1 | 1 / s1 | s3 in 1 | s3 | hit |
| Packet, 4 o'clock | 1 / s2 | 1 / s2 | s4 in 1 | s4 | hit |
| Worm, 12 o'clock outer | 2 / s0 | 2 / s0 | s4 in 2 | s4 | hit |
| Worm, 4 o'clock outer | 2 / s2 | 2 / s2 | s0 in 2 | s0 | hit |
| Packet, 6 o'clock outer | 2 / s3 | 2 / s3 | s1 in 2 | s1 | hit |
| Adjuster, 6 o'clock | 1 / s3 | 1 / s3 | strikes s3 (from the header and the chip) | s3 | hit |

- **Positions: 10 of 10. Landing sectors: 9 of 9 wave units.**
- **Hit numbers from the board alone: 0 of 6** for the +1 / +2 units. Growth (+4 per ring) and wounds come only from the chips. The one wounded case (Packet s2, 20 -> 10) cannot be seen on the board, because nothing shows that the TURRET at s2 shoots it.
- Caveats:
  - The Payload at about 2 o'clock is close to the s0 / s1 boundary. I was unsure until I matched the tower slices.
  - The "clockwise half" disc placement cost me a second pass. A disc centered in each sector would not.
  - In p1_nowords (cold, before any other file) I could not read ring depth. I read it in p1_decide only after zooming to 1.6x.

**Prototype (low-fi, `play.py --shot`, seed 7 turn 1, `shot_s7.png`).** Sectors 9 of 9, rings 6 of 9. My 3 misses were all on two units sharing a sector in adjacent rings (s0 rings 0 and 1, s5 rings 0 and 2), which I read one ring too far out. With those reads, 2 of 9 landings would be wrong. The low-fi view is not the target look, but the miss pattern (same-sector stacks collapse) is the one to guard in 3D at 320 px.

**Answer to the brief's question:** yes for where (sector and ring) with 3 rings and one shared rotation, on the target plate at full size. No for how much: wounds and growth make the number chip-only.

## 5. Parity list and sheets

Sheets (fallback refs):
- `D:/rc_tmp/combat_critic/critic_pl7/sheet_p1_vs_itb_balatro.jpg`: p1_decide, itb_1, p1_nowords, balatro_1.
- `D:/rc_tmp/combat_critic/critic_pl7/sheet_p2b_vs_itb_balatro.jpg`: p2b_hover, itb_3, p2_preview, balatro_3. itb_3 is the island-select screen, not combat; itb_1 is the combat comparison.

| aspect | Into the Breach | Balatro | E5 | parity |
|---|---|---|---|---|
| Telegraph on the board | red tile per attack, zero numbers | n/a | rim chip per landing sector, 1-3 slots | near (more numbers) |
| Calm board | ~6 overlays on a quiet map | one table, hero number | 9 chips + 6 numbered discs + 2 band totals + pads on a glowing wheel | below |
| One hero number | grid power bar | chips x mult | five bill boxes of equal weight | below |
| Why / replay | attack order numbers | scoring cascade | 9-badge replay strip, phase tabs | at parity |
| Preview before commit | hover a tile, see the result | hand preview | hover path + "lands in 2: 20 on BURST" | at parity |
| Silhouettes | unique mech and Vek shapes | cards | 4 kind glyph decals + Adjuster skull, upright | near |
| Color discipline | red = enemy, yellow = you | blue chips / red mult | red enemy, cyan you, yellow and orange guns and slide bands; yellow is overloaded (bands, guns, schedule) | below |

## 6. Changes that would most raise the score (none brings back a second layout of the wheel)

**Plates (3)**
1. **Remove the p2 sector grid.** Show the Twist comparison on the wheel: ghost rim chips for +1 (dotted) and -1 (dashed) on ring 1's landing sectors. Keep only the three row totals (-49 / -24 / -19) as a stack on the Twist card or under the NOW cell. This brings p2 and p1_nowords in line with the spinner-only ruling and removes the wrong unwounded cells.
2. **Show gun targets in the decide state.** Draw a faint yellow tracer from each TURRET / BURST slice to the unit it will shoot (as p3 does after resolve), and put the hatched "HP the guns take" segment on that unit. Wounded numbers then become predictable from the board. This is the P and W gap from the landing test.
3. **Center the sector discs and calm the board.** Put each 0-5 disc in the middle of its sector. Fold the struck-caret triple "^4 20 -> 10" into "24 -> 10". Give one bill box hero weight: YOU, larger, the others smaller. Add the rider term to the p3 equation. Target 7 or fewer wheel chips in p1 and a no-words read where the turn amount is shown by tick marks along the slide band, not only by a "+2" label.

**Rules (2)**
1. **Make the 3-turn forecast actionable: keep 1 card (or bank 1 RAM) between turns.** The forecast changes the best line on only 30-32 % of turns, and fights run about 7 turns. With a kept card, the printed +1 / +2 lanes become a plan you can stage for (hold the Firewall for the ring that lands at s4 in 2). That should raise D and the forecast-value number. Measure the plan cap: it is 7.9 % of turns now.
2. **Pressure that perfect play cannot zero: grow the waves over the fight.** For example, +1 unit per ring every 3rd turn, or a 4th ring slot from turn 5. Retune to HP taken per enemy turn of at least 10 % (now 9.3 % greedy / 6.8 % lookahead), so best lines bleed some HP and the slice-vs-HP trade is felt. This raises C without adding a layout.

## 7. Ceiling with unlimited polish

| letter | now | ceiling | what caps it |
|---|---|---|---|
| W | 7 | 8 | Count of interacting rules (growth, wounds, rider, shield floor, Worm wear, Jammer jam, Trace, Adjuster cycle); polish can show them, not remove them |
| P | 7 | 8 | Gun targeting by "nearest unit" plus wounds means numbers move after you commit to a tower turn; full preview helps, but mental prediction stays chip-bound |
| N | 6 | 7 | Ring depth in a tilted 3D view, and turn amount and order need at least a legend once; numbers as pips lose precision |
| D | 7 | 8 | Random 5-card hand from a 12-card deck and a single shared rotation; the spatial choice is mostly "which offset for the tower" |
| C | 6 | 7 | Code-base damage and Heat are campaign currencies; inside one fight, a zero-HP best line feels free |
| /50 | 33 | **38** | |
| Novelty | 7 | 8 | Already distinct; one signature twist (rule 1 staging, or a ring-specific event) would make it ownable |
| /60 | 40 | **46** | |

## 8. Unverified
- Fresh Steam reference fetch: not done (needs user consent); I used the fallback refs from 2026-10-26.
- 320 px squint and deutan reads of pass 2: not done by me. I did not open cohesion_sheet.jpg.
- `sim.py --selftest`: not run; only `play.py --selftest` (PASS).
- Census figures: taken from census.md, not re-run. The effect of the plan cap (53 of 674 turns) on how far to trust the D numbers is unverified.
- The prototype was checked only at turn 1 (seeds 4, 7, 11 shots); I did not drive it to the plate state (seed 4, turn 2).
- The Novelty claim (no shipped deckbuilder with this geometry) is from memory; I did not search.

Files: `D:/rc_tmp/combat_critic/critic_pl7/N_note_cold.md`, `D:/rc_tmp/combat_critic/critic_pl7/sheet_p1_vs_itb_balatro.jpg`, `D:/rc_tmp/combat_critic/critic_pl7/sheet_p2b_vs_itb_balatro.jpg`, `D:/rc_tmp/combat_critic/critic_pl7/shot_s4.png`, `D:/rc_tmp/combat_critic/critic_pl7/shot_s7.png`, `D:/rc_tmp/combat_critic/critic_pl7/shot_s11.png`, `D:/rc_tmp/combat_critic/critic_pl7/work/` (dump.py, check2.py, crop.py, sheet.py).
