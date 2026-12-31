VERDICT: Shifting Waves E9 is a novel, fully previewable puzzle. The rim chips now let you read where and when each unit lands, and for how much per slice, without hovering. Two things hold it in the low 30s: a chip does not show width or the HP that gets through, and the census shows the skill ceiling is still shut (search beyond lookahead-2 buys nothing, real choice 53 %).

Round PL10, fresh critic. I did not open any earlier review, scoreboard, docs/design/, other plate folders or D:/rc_scratch/.
Reference screenshots: I used the **fallback folder `D:/rc_tmp/combat_critic/refs/`** (and its SOURCES.txt, Steam store URLs) rather than fetching fresh ones, because downloading needs user consent.
Scratch, crops and sheets are in `D:/rc_tmp/combat_critic/critic_pl10/`.

## 2. Scores

| letter | score | one-line reason |
|---|---|---|
| W what / why / when | 7 | The bezel prints the schedule (+1 THIS TURN / HOLD NEXT / +2 THEN). Chips show the turns until landing as dots. The ledger reads RAW - SHOT - BRACE - RIDER = LANDS, then splits into absorbed / soak / you, and p3 has an 8-row chain. The why is all there, but it is spread over a dense right-hand panel. |
| P outcome predictability | 8 | preview == resolve (my selftest run: PASS). The hero lands -> through number and three option rows (8>2, 7>0, 5>1) give real foresight. It loses points because the HP that gets through per unit needs a hover or mental math (hit x width - block). |
| N no-words | 5 | The theme (things fall inward and you turn the tower) reads in 5 s. The outcome does not: the ledger rows, the skull (it is the Adjuster, not "the danger point"), the flask = SHIELD icon and the faint growth ghosts all need words. The no-words plate drops the hero digits, leaving a bare arrow. |
| D decision depth | 6 | The census spreads the tiers well (novice 17 % / greedy 65 % / lookahead-2 87 % wins) and every card sees at least 10 % use. Seed 9 holds a real trade: the best line takes 1 HP to deal 11, and a 0-HP line deals 10 (see the number checks). Against that: real choice is 53 % (MISS), forecast value 22 % (MISS), and lookahead-3 and rollouts do no better than lookahead-2 (7.5 % vs 6.7 % HP taken). |
| C consequences felt | 6 | Small-count HP carries across the run, a broken slice loses its ability, soak trades HP for slice health, Trace becomes Heat, and there are stars. All of it is legible on the plates. Its weight is unverified, because plates carry no motion or feel. |
| **/50** | **32** | |
| Novelty | 8 | Shared printed ring rotation, tower turning against wave bending, and a Trigger that fires a unit inward through the rings. No genre I know does this; the closest are Into the Breach's telegraphs and Slice & Dice's facing. |
| **/60** | **40** | |
| S screen read | 5 | Three rings, six rim chips, bezel schedule, tower, adjuster tag, waves stack, plus a five-row ledger. It is busy, and red chevrons on magenta unit bodies are low-contrast, especially for deutan vision. |
| Fit | 7 | The "BREAKER" code wheel, hacking cards and city backdrop fit the cyberpunk-heist frame. |

## 3. What works / biggest flaw / number checks

**What works**
- The rim chips do the arithmetic for you. Each chip shows the unit's kind icon, ring by border color (red = NOW, blue = +1, white = +2), hit per slice at landing after our guns with growth ghosted, and turns until landing as dots. Its bezel position is the landing sector. All 6 chips on p1 match `sim.fate` (below).
- The hero pair plus the three option rows on p2 is the Balatro move ("40 x 2" before you commit), applied to defence.
- The p3 chain strip spells out the resolution order (Trigger, Spin, Trigger, Brace, Guns, Lands, Bill, Rings step) as an equation.
- Brace (cream clamp) and soak (orange chevrons) give the end turn a second, cheap decision axis that the census shows is used: Brace on 22-26 % of turns, soak on 28-33 %.

**Biggest flaw.** The chip answers "per slice", but the question that matters is "what does this cost me". A 3-wide Packet's chip reads VVV+1 (4) in the same footprint as a 1-wide Packet's V (1). Its true cost is 9 HP (3 slices x (4 - 1 block)), and that number only appears in the hover (p2b). Width is readable only by tracing the chip back to its arc on the ring. The prototype already draws red "HP it costs you" diamonds on each unit badge; the plates dropped them in favor of hit chevrons.

**Second flaw (rules).** The census says the ceiling is shut: the best searches stop at lookahead-2's level, and on 8 of 8 seeds I checked, the turn-2 top line takes 0 HP. Early turns are fully solvable to 0, and the remaining HP loss is "forced by the draw and the lineup" (census.md).

**Number checks** (sim.py and play.py, my scripts `dump.py`, `opts.py`, `opts2.py`):

| claim | where | result |
|---|---|---|
| p1 hero 10 -> 4 (no cards played) | p1 | **PASS**: `preview(st, None)` raw 10, taken 4 |
| Best line Trigger Payload, Spin2 +2, Trigger Packet, Brace slice 5, soak slice 4 takes 1 | p2 / p3, art-pass note | **PASS**: full enumeration of 3330 outcomes, top plan identical, taken 1, dealt 11 |
| TRIGGER ONLY -> 2 through | p2 | **PASS**: best soak (4, 5) gives taken 2. The "8" lands figure is unverified (raw 9 before shots). |
| BRACE + SOAK ONLY -> 0 through | p2 | **PASS**: Brace slice 0 with soak (1, 4) gives taken 0 |
| p2b hover: Packet x3 costs 9 HP, BURST 3 + BURST 3 + REPAIR 3 | p2b | **PASS**: fate lands T+1 on sectors 0 / 4 / 5 for 4 each, 3 through each |
| 6 rim chips (hit at landing, turns until) | p1 | **PASS 6/6** (table in section 4) |
| `play.py --selftest` | prototype | **PASS** (26 turns, 17 Trigger paths, 6 Braces, 66 soak options, preview == resolve) |
| "BEST" is the safest line | p2 label | **FLAG**: 63 zero-HP lines exist. The best of them ranks #3 (score 32.0 vs 34.4): Trigger Payload, Spin2 **-2**, Brace, Trigger Packet, soak 2 slices, 0 HP, deals 10 vs 11. "BEST" means the planner's score, not "least HP", even though HP carries through the run. A player who reads the hero "through" number as the goal will disagree with the gold row. |
| Turn-2 pressure on other seeds | prototype | Seeds 1-8, turn 2: the top line takes **0 HP on all 8** (outcome counts 410-1960) |

## 4. Step-3 landing test (p1, no hover)

**Disclosure.** Before making these calls I had already run a state dump of seed 9 turn 2 to locate the board. The calls below are what the plate shows, each traced to a glyph, then checked against the dump and `sim.fate`, but I was not fully blind to the answers. Treat the hit rate as an upper bound.

How to read a unit cold: border color gives the ring, chip position gives the landing sector, solid V plus ghost V gives the hit at landing, dots give turns until landing (a filled red dot means this turn), and the arc on its ring gives the width. The alternative check is to sum the bezel schedule: ring +1 arrives at s + 1, ring +2 at s + 1 + 0.

| unit (board) | call: ring / landing sectors / fate / hit per slice / turns | truth (sim) | result |
|---|---|---|---|
| Packet x3, blue chip, arc on sectors 3-5 | +1 / lands 4, 5, 0 (chip at 5) / lands, not shot dead / VVV + 1 ghost = 4 / 1 turn | lands T+1 on 0, 4, 5, 4 each, 9 HP through | **hit on all 5**, but 4 only if the faint ghost is counted (solid V alone gives 3, a miss). HP through (9) is not on the board. |
| Packet x1, blue chip, arc on sector 2 | +1 / lands 3 / lands / V = 1 (body shows 2 chevrons, so the TURRET shot is already applied) / 1 turn | lands T+1 on 3 (SHIELD) for 1, 0 through | **hit 5/5**. The body says 2 while the chip says 1; nothing on the board explains the gap except the gun-tracer line. |
| Payload x2, white chip, arc on sectors 2-3 | +2 / lands 3, 4 / lands / VVV + 1 ghost = 4 (capped) / 2 turns | lands T+2 on 3, 4 for 4 each | **hit 5/5** with the ghost (solid only: 3, a miss). The chip sits between sectors 3 and 4, so I needed the schedule sum to confirm which. |
| Jammer x1, white chip, arc on sector 5 | +2 / lands 0 / lands / V + 1 ghost = 2 / 2 turns | lands T+2 on 0 (BURST) for 2 | **hit 5/5** with the ghost (solid only: 1, a miss). The jam effect is not on the chip. |
| (bonus) Packet x2 NOW, sectors 0-1, red chip VVV | NOW / 0, 1 / lands / 3 / now | 3 each | hit |
| (bonus) Packet x2 NOW, sectors 3-4, red chip VV | NOW / 3, 4 / lands / 2 / now | 2 each | hit |

**Score.** Ring 4/4, sector 4/4, fate 4/4, turns 4/4. Hit pips: 4/4 if you count the ghosted growth chevron, 1/4 if you count solid chevrons only (only the Packet x1 has no growth). Total HP through: 1/4 without hover; only the Packet x1's 0 is obvious.

**Unverified.** No unit in this state is shot dead before landing, so the plate's "dies first" glyph is not exercised here.

**Hero pair, pips or digits.** Use digits for that one hero number. 10 and 5 are above what can be counted at a glance (about 4), and the RAW / LANDS pip rows directly underneath already show the count for anyone who wants to tally. Balatro's "40 x 2" is the precedent, see sheet A. The no-words plate shows what happens without them: the hero shrinks to a bare yellow arrow and one red tick, and the screen loses its most important number. Keep digits there only; everywhere else, pips.

## 5. Parity list and sheets

Sheets:
- `D:/rc_tmp/combat_critic/critic_pl10/sheet_itb_bal_A.png`: p1 and p2b next to Into the Breach (itb_1, combat) and Balatro (balatro_1).
- `D:/rc_tmp/combat_critic/critic_pl10/sheet_nowords_mt_sts.png`: p1_nowords and p3 next to Monster Train (mt_1) and Slay the Spire (sts_1).
- Crops: `D:/rc_tmp/combat_critic/critic_pl10/chips.png` (the 6 rim chips at 3x), `c_mid.png`, `c_bot.png`, `c_wheel_top.png`.

Parity:
- **Into the Breach**: each threat is drawn on the tile it will hit, with its damage number. We have parity on placement (the chip on the landing sector). We lack it on damage: ITB shows the result on the target, while we show the attacker's hit, not the cost after the block, and not multiplied by width. ITB's board is also far calmer: one layer of telegraphs versus our three rings plus a bezel plus chips.
- **Balatro**: the big "chips x mult" pair before committing matches our hero lands -> through and the option rows. Balatro has one hero equation and few side panels; our right panel has five rows of pips that need labels to parse.
- **Monster Train**: floors are stacked like our rings, and every unit shows its attack and HP as digits on its body. Our chips are equally dense but use glyphs, which is good for no-words but makes us count.
- **Slay the Spire**: one intent icon plus a number over each enemy. Simplest of all; our rim chip is its equivalent, with extra timing (the dots).
- **Plate vs prototype**: the prototype draws red "HP it costs you" diamonds and a green X for shot dead on every unit badge. The plates do not. Port the cost diamonds onto the chip.

## 6. Changes that would most raise the score (none brings back a second layout of the wheel)

**Plate changes**
1. **Chip = span plus cost.** Draw the rim chip as a short bezel arc covering the unit's landing sectors (width visible where it lands), and add the prototype's red cost diamonds (HP through after the block) after the chevrons. Packet x3 would read as a 3-sector arc, VVVV, and 9 diamonds. Raises P, N, W.
2. **Make growth a full glyph.** Replace the dotted faint ghost with a solid hollow pink chevron of the same size. It is part of the landing number, and solid-only reading drops the landing test from 4/4 to 1/4. Raises P, N.
3. **De-noise identity.** Draw the Adjuster as a body on its ring (diamond plus HP bar, as in the prototype) instead of a skull on the bezel, which reads as "the danger point". Give SHIELD slices a shield glyph instead of a flask. Recolor unit bodies off magenta so the red hit chevrons separate under deutan vision. Raises N, S.

**Rules changes** (untested suggestions; the census targets to measure them against are real choice >= 64 % and forecast value >= 30 %)
1. **Chain reward on a Trigger kill:** a Trigger hit that kills an inner unit refunds 1 RAM, or draws 1. This creates sequencing lines that lookahead-2 cannot see in one step, aimed at the shut ceiling (best tier 7.5 % = lookahead-2's 6.7 %). It differs from the tested `E_OVERKILL` and `E_BANK`: it pays for planning a kill, not for leftover damage or unspent RAM.
2. **Make "best" and "safe" the same axis, or make them openly different.** HP carries through the run, so either score the planner (and label the gold row) by HP first then damage, or give the dealt damage a stated payoff on the board (it feeds the Trigger-hits star or the Adjuster bar). This removes the case where the gold "BEST" row takes 1 HP while a 0-HP line sits one card swap away (Spin2 +2 vs -2). Raises P and D, because the trade becomes a visible, deliberate choice.

## 7. Ceiling with unlimited polish

| letter | ceiling | what caps it |
|---|---|---|
| W | 8 | A three-ring chain plus Brace / soak / rider will always need a ledger. "Why" cannot live on the wheel alone. |
| P | 9 | A deterministic, fully previewable core with preview == resolve tested. It stops short of 10 only because you need mental multiplication across width. |
| N | 7 | The schedule arithmetic (+1 / 0 / +2) and the soak / brace states must be learned once. Chips can carry the rest. |
| D | 7 | The census caps it: more search buys nothing, real choice is 53 %, and turn 2 is solvable to 0 on 8/8 seeds. It rises only with a rules change like 6.1. |
| C | 7 | Small-count stakes (12 HP, 2-pip slices) are legible but low-drama. Felt weight depends on a motion pass that does not exist yet. |
| **/50** | **38** | |
| Novelty | 8 | Fixed by the design and does not move with polish. |
| **/60** | **46** | |

## 8. Unverified
- How the plate draws "dies first" (no unit in seed 9 turn 2 is shot dead before landing).
- p2 "TRIGGER ONLY" lands figure 8 (I confirmed the through value of 2, not the 8).
- The census numbers themselves (greedy 65 %, lookahead-2 87 %, real choice 53 %, forecast 22 %, best tier 7.5 %). I read them from census.md and did not rerun them.
- C feel: plates are stills, with no motion or sound.
- Deutan contrast of red chevrons on magenta: judged by eye, no simulation run.
- Whether players count the ghosted growth chevron (I only showed that the result depends on it).
- My landing test was not fully blind: I had seen a state dump first (see section 4).
