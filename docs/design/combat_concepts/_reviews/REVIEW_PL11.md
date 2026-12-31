VERDICT: Shifting Waves E10 is a genuinely new combat whose numbers are honest (preview == resolve, every plate number I checked matches the sim), but the wheel still tells you what lands on the outer bezel, far from the slice it lands on, and the census says deeper thinking does not pay: 30/50, 38/60.

# REVIEW PL11 - Shifting Waves E10 (fresh critic, round PL11)
Inputs: plates `D:/rc_tmp/combat_critic/plates/waves_e10/` (5 PNGs), PLATES.md E10 section, `D:/rc_tmp/combat_concepts/D4_E10/` (rules.md E10 header, README, census.md, sim.py, play.py).
I ran `play.py --selftest`, `play.py --shot` (seeds 49, 4, 23), and two small read-only scripts against sim/census (`work/dump.py`, `work/amb.py`). No Godot. No earlier review opened.
The brief names `spin/f*.png`. That folder does not exist in D4_E10; I used `shots/` and my own `--shot` renders instead.

## 2. Scores
| letter | score | one line |
|---|---|---|
| W what / why / when | 6 | The schedule ("+2 THIS TURN / HOLD NEXT / HOLD THEN"), the numbered turn ticks and the card subtitles carry the when. The why is spread over about 14 concepts (Brace, soak, growth, armor, shield, ward, Adjuster, Trace, Heat, Hold, Twist-one-ring, Trigger, refund, stars). |
| P outcome predictability | 8 | Preview == resolve is proven by the selftest. LANDS 12 -> THROUGH 6 is a Balatro-grade headline. The Trigger preview shows the refund. The bezel encodes hit / through / turns exactly (checked). It loses points because a careful player still needs a zoom and some arithmetic for anything past ring NOW. |
| N no-words | 5 | Cold note (`N_note_cold.md`): I got the genre and "I am about to take damage", but not who hits which slice or for how much. There are four glyph languages (chevrons, diamonds, dots, round badges). The read is far from the target. |
| D decision depth | 5 | Census: real choice 50-56 % (target 60, MISS), forecast value 17 % (target 30, MISS), lookahead-3 9.4 % = lookahead-2 9.4 %, and about 62 lines tie at least-HP on a greedy turn. The gradient is real at the bottom (novice 20 % win -> greedy 47 % -> look-2 77 %) and flat at the top. |
| C consequences felt | 6 | HP carries through the run, slice pips carry, Trace becomes Heat, stars pay out, and the refund pop is a nice hit. But 50 % of landing turns cost 0 HP under look-2, and turn 2 is free on 57 % of seeds. |
| **/50** | **30** | |
| Novelty | 8 | Concentric enemy rings rotating on one shared printed schedule onto a 6-slice tower, plus forced early resolution (outer shots pierce inner units). I know no shipped game built this way. It is not a lane game and not a grid game. |
| **/60** | **38** | |
| S screen read | 5 | Busy. About 6 decorative thin rings outside the bezel compete with the data rings, and the right panel repeats the equation three times (RAW, SPLIT, NEXT). |
| Fit | 7 | ICE rings closing on a code core reads as cyberpunk hacking, and the city backdrop works. |

## 3. What works / biggest flaw / number checks
**What works**
- An honest, legible headline. LANDS 12 -> THROUGH 6 on p1 becomes 3 -> 0 on p2, with the three option rows (6>1, 9>1, 3>0). This is the best part of the screen and rivals Balatro's chips x mult.
- The bezel landing arcs are exact. On p1, after zooming, the top arc "VVVV + 3 diamonds" is the Payload (hit 4, 3 through on BURST and REPAIR next turn). "VVV + 2 diamonds" is the 3-wide Packet in 2 turns. The sim agrees on every one I matched (section 4).
- Units almost never stack on a landing cell. Over 198 states on seeds 1-30 (best-line path), 72 of 1764 landing cells (4.1 %) carry two hits, and every one of them is the Adjuster's strike on top of a unit. Everything else on the bezel is one arc = one unit.
- The Trigger is the star mechanic. It is used on 44 % of turns, it kills via pips you can count, the refund is cheap and visible, and it is the novel verb.

**Biggest flaw**
- **The threat is drawn where the enemy is, not where it hits.** The slice that takes the damage sits at the center, while the information about what hits it sits on the outermost bezel, three rings away, and has to be mentally rotated by the schedule.
  Into the Breach paints the impact on the target tile and numbers the order (sheet 1). We paint it on the rim. This one geometry choice caps N and S, and it is why the step-3 test needed a 1.3x zoom.
- Second: **the BEST LINE label plus a 62-line least-HP plateau.** With a solved answer printed and dozens of equal lines, the decision often reduces to "copy BEST". D cannot rise until ties are broken by something the player cares about.

**Number checks (2 required, 5 done)**
| check | plate / doc | sim / prototype | verdict |
|---|---|---|---|
| prototype selftest | rules.md: preview == resolve, BEST = least-HP | `play.py --selftest` PASS: 27 turns, 18 Trigger paths == resolve (6 refunds), 26 BEST = least-HP, 63 soak options | PASS |
| p1 no-card bill, seed 49 turn 2 | LANDS 12 -> THROUGH 6 | `preview(st, None)`: raw 12, taken 6 | PASS |
| p2 BEST | Twist ring +1, Trigger Payload, Brace slice 2, soak slice 1, 0 through, 1690 outcomes | enumerate: 1690 outcomes; top `Twist(1,+1), Trigger 4, Brace 2, end (1,)` taken 0, slices -2 | PASS (but lines 2-5 tie exactly: Twist is a free tie-break this turn, and only the NEXT row justifies it) |
| p2b hover | Packet x3 HP 9/9, hit 2 (+0), lands in 2, 3 per slice, 6 HP: BURST 2 + BURST 2 + REPAIR 2 | id 6 Packet w3 9/9 hit 2 g0, lands k=2 at 4,5,0, (BURST,3,2), (REPAIR,3,2), (BURST,3,2) | PASS |
| Trigger refund | p3 "Payload dead: refund" | `trigger_preview(4)`: Packet 5 -> 1 (hit 4), then Packet 1 -> 0 (1 applied, overkill dropped), refund Packet | PASS on numbers, **text bug**: p3 says "Payload dead". The Payload is consumed; the Packet is what died and paid the refund |

## 4. Step-3 landing test (p1_decide, no hover; checked against sim seed 49 turn 2)
Method: I read p1 at full size plus 1.3x crops (`work/c_*.png`) and wrote a prediction per unit, then compared it with `fate()` / `landing()` / `trigger_preview()` (`work/d49.txt`).

| unit (sim id) | my read from p1 | sim | result |
|---|---|---|---|
| Worm 2-wide, NOW, sectors 5-0 (2) | green X: shot dead before it lands | `dies` at k=0 | HIT |
| Payload 2-wide, ring +1, 3-4 (4) | +2 this turn, so it lands next turn on 5-0; 4 chevrons; top and left arcs "VVVV + 3 diamonds" = 3 through each | lands k=1 on 0 (BURST) and 5 (REPAIR), hit 4, 3 through each | HIT (needed the +2 arithmetic and a zoom) |
| Packet 3-wide, ring +2, 2-3-4 (6) | +2 then 0, so it lands on 4-5-0 in 2 turns; hit 2 solid + 1 hollow = 3; 2 diamonds each | lands k=2 on 4, 5, 0, hit 3, 2 through each | PARTIAL: the sector-5 arc sits beside the Payload's in a second lane, and I only read the hollow chevron as growth because of the prototype legend |
| Packet 1-wide, ring +1, sector 0 (5) | lands next turn on 2; I read 3 chevrons and 3-4 diamonds there | lands k=1 on 2 (TURRET), hit 2, 2 through, **plus the Adjuster strike 2 on the same slice** | MISS: the one stacking case (Adjuster) merges into one reading |
| Worm 2-wide, NOW, 1-2 (3) | lands now on SHIELD and TURRET, 3 each; through "1 or 2" | (1, SHIELD, 3, 1 through), (2, TURRET, 3, 2 through) | PARTIAL: sector 1 has two lanes (NOW Worm and the ring +2 Packet), so the diamonds were hard to assign |
| Trigger on the Payload (card) | 4 then 4 into a 5-segment Packet: it dies on the second hit, refund +1 RAM, nothing reaches the tower | exactly that (the overkill is dropped) | HIT |

Tally: 3 hits, 2 partial, 1 miss of 6 reads (5 units + 1 Trigger). "Dies first" read 1/1 (the green X works). "How many pips" works when one unit owns a lane. "Where" works but costs mental arithmetic on the shared schedule. Across seeds 1-30, 7.6 % of unit-states are "shot dead first", 73 % are wide and 59 % are grown, so the hollow chevron and the wide-arc reads come up constantly.

## 5. Parity list + sheets
Sheets: `D:/rc_tmp/combat_critic/critic_pl11/sheet_p1_vs_itb_balatro.png` (p1_decide, p1_nowords | Into the Breach itb_4, Balatro balatro_1), `sheet_p2b_vs_itb_balatro.png` (p2b, p2 | itb_1, balatro_3), `sheet_cards_sts_mt.png` (p3 | Slay the Spire, Monster Train).
Refs are a FALLBACK, copied from `D:/rc_tmp/combat_critic/refs/` (fetched 2026-10-26); see `refs/SOURCES.txt`. I did not fetch fresh refs: a file download needs the user's own consent, and an agent brief is not that.

| item | reference does | we do | parity |
|---|---|---|---|
| threat telegraph | ITB: red stripes on the target tile, plus an order number | arc on the outer bezel, three rings from the slice it hits | BELOW |
| attack order | ITB: numbered 1-5 | numbered turn ticks 0-5 on the orange schedule ring (turns, not order) | PARTIAL |
| headline number | Balatro: 40 x 2, one big equation | LANDS 12 -> THROUGH 6, big digits | AT PAR |
| equation breakdown | Balatro: one row | three rows (RAW / SPLIT / NEXT) of pips | BELOW (redundant) |
| option compare | none in either | three option rows with 6>1 / 9>1 / 3>0 | ABOVE |
| hand | StS / MT: cost, art, name, one line | cost, icon, name, type, one line | AT PAR |
| unit HP read | ITB green pips over the unit | cream segments along an arc | PARTIAL (arcs are hard to count when wide) |
| visual hierarchy | ITB: flat board, UI at the edges | 6+ decorative rings, glow on everything | BELOW |
| intent icons | StS: one intent glyph per enemy | chevrons + diamonds + dots + badges | BELOW |
| resolve readout | Balatro: animated tally | p3 six-step numbered log with pips | AT PAR |

## 6. Changes that would most raise the score (no second layout of the wheel)
Plate changes
1. **Telegraph at the target.** Draw each incoming hit as chevrons and diamonds on a thin "impact band" hugging the tower slice it will hit (the gap between the tower and ring NOW), stacked NOW / next / then by brightness. The outer bezel then only needs the turn dots or can go. This is the same wheel, with the read moved from the source to the target (ITB). Expected: N +1 to +2, S +1, P +0.5.
2. **Split the only stack.** When the Adjuster strikes a slice that a unit also hits, draw the strike as its own gold chevrons with a gold diamond, never merged with the unit's. This fixes the one systematic MISS (4.1 % of landing cells).
3. **Cut the noise.** Remove the decorative outer rings. Dim every unit whose landing is not within 2 turns. Fold RAW / SPLIT / NEXT into a hover on LANDS -> THROUGH. Fix "Payload dead: refund" so it names the unit that died (Packet). Expected: S +1, N +0.5.

Rules changes
1. **Soak jams the slice next turn** (a soaked slice loses its ability for your next turn). Brace plus a free soak is what makes turn 2 free (census note), and the soak choice currently has no future cost. A next-turn cost raises forecast value (17 %, target 30 %) and breaks the 62-line least-HP plateau on something the player feels.
2. **Twist holds** (the twisted ring keeps its +/-1 offset for later steps, instead of one step). Twist is played on 7-15 % of turns and is a free tie-break this turn (p2 BEST, lines 1-5 tie). A lasting alignment makes "line an outer unit behind an inner one for next turn's Trigger" a real two-turn plan. That is the depth the census says is missing (lookahead-3 = lookahead-2).

(Not adopted, for the record: hiding BEST LINE would raise D's felt value without any rules change. Offer it as a difficulty toggle.)

## 7. Ceiling with unlimited polish (rules as they are)
| letter | now | ceiling | what caps it |
|---|---|---|---|
| W | 6 | 7 | about 14 concepts in one fight; polish can teach them but not remove them |
| P | 8 | 9 | already proven exact; only the read cost is left |
| N | 5 | 7 | radial geometry: the threat source and the target are always rings apart, and the rotation is arithmetic; impact bands help, but a 3-wide unit's grown-plus-capped chevrons stay a two-rule read |
| D | 5 | 6 | census: lookahead-3 = lookahead-2 (9.4 %), real choice 50-56 %, forecast value 17 %, 62 least-HP ties; this is rules-bound, and art cannot move it |
| C | 6 | 7 | turn 2 is free on 57 % of seeds and 50 % of landing turns cost 0 HP; feel can rise, stakes cannot |
| Novelty | 8 | 8 | it is already the novel part |
| **total** | **30/50, 38/60** | **36/50, 44/60** | D (rules) and N (geometry) |

Ceiling line: **36/50, 44/60 with unlimited polish. D is capped by the E10 census and N by the radial source-to-target distance. The two rules changes above are the way past it (estimate D 7, so 38/50, 46/60).**

## 8. Unverified
- A fresh reference fetch (I used the fallback set from 2026-10-26).
- `spin/f*.png` low-fi frames: the folder is absent. I used `shots/` and my own `--shot` renders.
- That the plate's seed 49 turn 2 equals the art-pass sub-run's path. I reproduced it via the prototype's best-line path on turn 1, and every plate number matched.
- The landing test with a real naive player. Mine is one expert reader with zooms, so a cold player will do worse.
- The refund draw mode, the census beyond my own spot checks (I did not rerun fast.py), and motion / animation readability (the plates are stills).
- That the sector-1 and sector-5 two-lane arcs are always radially ordered by turn (I inferred it from p1 only).
