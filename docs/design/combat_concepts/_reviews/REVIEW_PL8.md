VERDICT: Shifting Waves E5 is a novel combat whose numbers are exact and whose plates now read as one game, but the board prints each far unit's hit as if your own guns will never touch it (about 45 % of ring 1-2 units die before they land), so "where" reads from the board and "how much" does not: 32/50, 40/60, ceiling 37/45.

# REVIEW PL8: Shifting Waves E5, converged ART_BIBLE plates (fresh critic)

Inputs: plates `D:/rc_tmp/combat_critic/plates/waves_converged/` (p1_nowords, p1_decide, p2_preview, p2b_hover, p3_resolve;
cold_p1_nochips opened only after the landing test was written), `D:/rc_tmp/combat_concepts/D4_E5/` (rules.md E5 header, README,
census.md, sim.py, spin/f1-f6), and the prototype `D4_E2/play.py`, headless only (`--selftest`, `--shot` on seeds 4 and 11).
I did not open any earlier review, scoreboard, docs/design/, other plate folders, NOTES.md, BIBLE_AMENDMENTS.md,
compare_converged.jpg or e7_readiness.jpg.
Reference screenshots: **these come from the fallback folder `D:/rc_tmp/combat_critic/refs/`** (Steam store screenshots, URLs
in its SOURCES.txt). I fetched nothing fresh, because downloading needs the user's consent.
Disclosure: the session context showed one recent commit subject that included an earlier score. I scored from my own
measurements below and did not use it as an anchor.

## 1. Cold N note (p1_nowords, written before anything else; full text in `critic_pl8/N_note_cold.md`)
- What reads: a round board with me (the tower) at the hub. Enemies sit in rings and walk inward, the outer orange band
  with chevrons shows the board turning clockwise, the white pointer at 12 o'clock marks "now", and the bottom row is a
  hand of cards (cyan "rotate" cards and orange wave cards).
- What does not read: whose big numbers 14/13/5/4 are (mine or the enemies'), what the "- ⊕- → -" glyph strings next to
  each enemy mean, whether a rotate card turns the tower or the rings, what the red/green dashed clock around the hub is,
  and what the goal of a turn is.
- Ring error, cold: I placed the 2 o'clock Worm on the OUTER ring. It is in ring 1. The only cue is the white dashed
  outline that ring-2 cells have and ring-1 cells lack, and that cue is not visible at a glance. This error alone would
  have sent my landing call to sector 5 instead of 3.
- "BREAKER" in the hub leaks through the no-words pass. That is minor.

## 2. Score table

| letter | score | basis |
|---|---|---|
| W what / why / when | 7 | The rim prints "+2 THIS TURN / +2 NEXT / +1 THEN"; ring depth = turns to land; the right panel prints the cause chain (`62 RAW - 10 SHOT DOWN = 52 = 33 THROUGH + 19 ABSORBED`). |
| P outcome predictability | 7 | Preview equals resolve (every plate number I checked passes; prototype selftest PASS). Landing **sector** can be read from the board: 6/6. Landing **hit** cannot: the printed hit assumes the unit is never shot, and 45 % of far units are shot dead first (measured below). The p2b hover says "20 on BURST" for a Worm that the BURST kills. |
| N no-words | 5 | The cold read got the genre and the motion. It missed the goal, the glyph strings and the numbers' owner, and put one unit on the wrong ring. |
| D decision depth | 7 | Census (E5 chosen row): real choice 49 %, forecast value 32 % / 30 %, every card in 6-41 % of best lines, greedy 62 % vs lookahead 73 %. On this plate the best line takes 0 damage where doing nothing takes 33 (948 outcomes enumerated). |
| C consequences felt | 6 | Wounds visibly shrink a threat (24 to 10), slice HP carries over, Trace becomes Heat, and p3 shows BLOCKED and burn chips. It is mostly felt through arithmetic, not through a moment. HP taken per turn is 9.3 %, under the 10 % target (census MISS). |
| **/50** | **32** | |
| Novelty | 8 | A tower that turns against a printed, shared wave rotation, with two levers (turn the tower or bend the waves) from one RAM pool. I know of no shipped deckbuilder with this geometry. |
| **/60** | **40** | |
| S screen read | 6 | The wheel is beautiful and coherent, but I count about 40 micro-chips around it. |
| Fit | 8 | Code-base wheel against packet waves suits a netrun. |

Anchors used: Into the Breach ~44, Balatro ~42, Slay the Spire ~38, Monster Train ~33.

## 3. What works, biggest flaw, number checks

**What works**
- **The numbers are exact.** I re-derived every number I checked from sim.py, and all of them pass.
- **One shared rotation printed on the rim makes "where" a sum you can do in your head.** Ring d lands at sector + the next d
  printed steps. I got 6/6 sectors from geometry plus the rim labels.
- **The right-panel formula line is at Balatro parity.** It reads as one number pipeline.
- **Wounds lowering the hit (V1) is legible.** The plate shows the shot Packet as "24→" with the orange wounded "10", so
  shooting a unit now visibly changes its threat.
- **The plate states have stakes.** p3 (Firewall sector 4 + Nudge + Pull the far Worm) turns -33 into 0.

**Biggest flaw**
- The board's threat numbers ignore your own future gun fire. Over 40 seeds (turn-2 states, nothing played, script
  `critic_pl8/work/forecast_acc.py`):
  - ring 1: 46 % of units land exactly as printed, 46 % die to your guns before landing, 8 % land with a different hit;
  - ring 2: 47 % land as printed, 43 % die first, 10 % land with a different hit.
- So half the red you see is not coming.
- The hover in p2b repeats the error. "WORM lands in 2: 20 on BURST (6 HP)" names the slice that will kill the Worm (BURST
  14 against the 6 HP it has left after the TURRET's shot on turn 3) as the slice it hits.
- Planning "how much" means simulating every gun two turns ahead in your head. That is the P and N cap.

**Number checks (seed 4, turn 2; sim.py run from my folder)**

| plate claim | sim result | check |
|---|---|---|
| p1 YOU -33, slice -11, "62 raw - 10 shot down = 52 = 33 through + 19 absorbed" | taken 33, raw 52, slice lost 11 (SHIELD 9→1 floor -8, REPAIR -6, REPAIR mends TURRET +3) | PASS |
| p1 NEXT -49 / -4 slice | 49 / 4 | PASS |
| p2 NEXT Twist +1: -24 / -8; Twist -1: -19 / -9 | 24 / 8; 19 / 9 | PASS |
| p3 best line (Firewall 4, Nudge +1, Pull id10): 0 taken, -6 slice, Adjuster 33→28 | best plan taken 0, slost 6, TURRET hits Adjuster 5 | PASS |
| Printed unit hits (20/24/32/10 etc.) | every unit = base + g + 4 per ring left, matching `forecast()` | PASS as an "if untouched" forecast |
| p2b hover "Worm lands in 2: 20 on BURST" | TURRET wounds it on turn 3 (11→6 HP), BURST kills it on turn 4 before landing | **FAIL as an outcome** (PASS as an untouched forecast) |

- Prototype `--selftest`: PASS (preview == resolve every turn, 10 turns).
- `--shot` on seeds 4 and 11 rendered fine.
- Doc nit: README line 2 says "Adjuster 36 HP" for V2. rules.md and the plate say 33.

## 4. Step-3 landing test (p1, board alone, before chips)

Method: I called ring and sector from geometry (radius measured in pixels; sector = wedge under the rim index 0-5) and the
rim schedule (+2, +2, +1). I did the hit arithmetic myself: printed hit, guns fire first, a gun hits the nearest unit in its
sector, a shot unit loses 2 hit per HP lost and does not grow. Then I compared against `sim.py` (nothing played, 3 turns,
`critic_pl8/work/landing.py`).
Honesty note: the chips were visible in p1_decide while I worked, so this is "board-derived", not perfectly blind. The
truly cold attempt on p1_nowords misplaced id7 (see section 1).

| unit | my ring / sector call → landing | my hit call | sim | ring/sector | hit |
|---|---|---|---|---|---|
| Worm id7, 2 o'clock | r1 s1 → s3 next turn | 20 (nothing faces it either turn) | lands s3 turn 3, 20 | hit (cold: ring MISS) | hit |
| Packet id8, 4 o'clock | r1 s2 → s4 | TURRET shoots it now (8→3 HP, hit 10), BURST kills it in ring 0 next turn | killed by BURST turn 3 | hit | hit |
| Packet id9, 10 o'clock | r1 s5 → s1 | 24 | lands s1 turn 3, 24 | hit | hit |
| Worm id10, 12 o'clock | r2 s0 → s4 | 20 | TURRET wounds it turn 3, BURST kills it turn 4 | hit | **MISS** |
| Worm id12, 4 o'clock | r2 s2 → s0 | BURST at s0 kills it turn 4 | killed turn 4 | hit | hit |
| Packet id11, 6 o'clock | r2 s3 → s1 | 24 | lands s1 turn 4, 24 | hit | hit |
| ring 0 (Jammer, Payload, Packet) | land now s0 / s1 / s5 | Jammer shot to 0; 32; 20 | same | hit | hit |

**Results**
- Ring and sector: 6/6 from the plate. Cold on p1_nowords: 5/6 (id7's ring misread).
- Hit numbers, mental gun simulation: 5/6 for ring 1-2 units. It took me several minutes of arithmetic, and the miss came
  from a turn-3 TURRET shot that I forgot to project.
- Hit numbers, trusting the printed number (what a player will do): 3/6.
- Ring 0: 3/3 either way.

**Answer to the brief's question:** yes for **where** (3 rings plus one shared rotation is the right call: one sum per
unit). No for **how much**, because wounds plus your own future shots are not on the board.

## 5. Parity list and sheets

Sheets:
- `D:/rc_tmp/combat_critic/critic_pl8/sheet_p1_p2b_vs_itb_balatro.jpg` (p1 and p2b next to Into the Breach itb_1 and
  Balatro balatro_1).
- `D:/rc_tmp/combat_critic/critic_pl8/sheet_parity_refs.jpg` (adds itb_3, balatro_3, sts_1, mt_1).
- Low-fi frames: `D:/rc_tmp/combat_critic/critic_pl8/work/sheet_spin_frames.jpg`.

| item | reference does | ours | gap |
|---|---|---|---|
| Threat on target | ITB paints the tile that gets hit (red tile plus arrow) | the landing shows as a "→n" text chip on the unit; the hit slice is not lit until hover | gap |
| Threat truth | ITB intents are exact outcomes | printed hits are untouched forecasts (half die first) | gap |
| Unit count and silhouettes | ITB has 5-8 units, distinct silhouettes at about 64 px | 9 units plus Adjuster; 4 disc icons of about 40 px in similar ringed frames | small gap |
| Number pipeline | Balatro: chips × mult in one big block | `RAW - SHOT DOWN = THROUGH + ABSORBED`, big -33 | parity |
| Card legibility and cost | Balatro and StS: big faces, cost gem | big faces, cost dot, Trace eye on wave cards | parity |
| Palette discipline | ITB: calm board, red = danger only | red is used for the hub clock, the danger chips and the tower ring; magenta and purple everywhere | gap |
| Background | ITB and Balatro: flat or quiet | detailed city plate behind the wheel, dimmed; acceptable | small gap |
| Chip density | StS and MT: a handful of intent badges | about 40 micro-chips (⊕hp, →n, ±steps, NOW, HOLDS, NO TARGET) | gap |

## 6. Changes that would most raise the score (none adds a second layout of the wheel)

**Plate changes**
1. **Print the outcome, not the untouched forecast, on each unit.** When the current tower will shoot a far unit dead before
   it lands, mark it in its own cell (a crosshair or skull over a dimmed number, "dies T+1"). When a shot will wound it,
   show the landing number already wounded (the 24→10 treatment, applied to future shots too). Fix the hover text to say
   "BURST shoots it first". This is P +1, N +1 (about 45 % of the red on the board is currently false alarm).
2. **Make ring depth unmistakable.** Use one tone step per ring (ring 2 darkest), keep the white dashed outline on ring 2
   but heavier, and engrave a 0/1/2 depth tick on each band at the sector edge. The cold read misplaced a unit by one ring.
   This is N +1.
3. **Cut the chip strings to one glyph per unit and light the target slice.** Replace "⊕hp → n" with an HP bar under the
   icon and a coloured notch on the rim at the landing sector, and light the slice wedge each landing hits (ITB-style
   target paint). That cuts about 40 chips to about 12. This is S +1, N +1.

**Rules changes**
1. **One number per unit: hit = current HP × k (plus growth), so damage dealt lowers the threat 1:k.** This replaces the
   current three-term arithmetic (base + 4 per ring − 2 per HP lost, no growth when hit). Shooting and threat become the
   same number, and the board can show one figure per unit. This is P +1, N +1. It needs a census re-tune.
2. **Reward planning across rings: a unit killed before it reaches ring 0 refunds 1 RAM next turn (cap 1).** This lifts the
   32 % forecast value (two thirds of turns are still best played this-turn-only), gives a felt "intercepted" moment (C),
   and also helps Stall, the least-used card (10 % / 6 %). This is D +1, C +1. It needs a census check on the plan cap.

## 7. Ceiling (unlimited polish, current rules)

| letter | ceiling | what caps it |
|---|---|---|
| W | 8 | 6 sectors × 3 rings × growth and wounds is a lot of state to own at a glance |
| P | 8 | exact rules, but future gun fire stays arithmetic unless the board projects it (plate change 1) |
| N | 6 | numeric threat model; the glyph strings and two levers need a sentence the first time |
| D | 8 | real choice 49 %, forecast value 32 %; lookahead adds 11 win points over greedy |
| C | 7 | consequences are carried (slice HP, Heat) but quiet; HP taken per turn under target |
| **/50** | **37** | |
| Novelty | 8 | already novel; the ceiling holds |
| **/60** | **45** | |

## 8. Unverified
- In-engine render, motion, and how the hover behaves live (plates and low-fi frames only).
- That p3 is a resolve frame. Its cards show "PLAYED" and SEND IT is still lit, so it reads as a post-card preview.
- Census numbers: I did not re-run the census. I checked only seed 4 turn 2, plus the 40-seed forecast-accuracy script.
- The forecast-accuracy measure uses nothing-played turns, not a player's line.
- The novelty claim was not checked against games outside the reference folder.
- No reference screenshots were fetched fresh (fallback folder used).
