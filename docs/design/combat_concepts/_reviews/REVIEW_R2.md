VERDICT: Combat R2 scores 28/50: the wheel-and-chip preview works and its HP numbers match turn to turn, but the shown numbers still disagree in four places (RAM, lethal REPEAT, boss tier values, a hidden attack number), and the rules make most turns a solve-for-the-one-best-line puzzle.

## Scores
| Axis | Score | Reason (frame / rule) |
|---|---|---|
| W what/why/when | 6 | Each pointer tag gives action + tier + equation ("5 x0.5 WEAK -> 3", start). The order badge "2" and SEND IT tell you when. Lost points: the tags say ATTACK/DEFEND, the legend says SHIM/OVFL/BLCK, the rules say DEFRAG. Three x2 modifiers have three names: REPEAT (after), RING (ring_busy), NEEDLE (boss_p2). The badge "1" never shows. |
| P predictability | 6 | The HP chips agree with the result card across the story: 09 says 60->53 and 11 says "60->53". The start preview 60->51 matches the after result card. Lost points: the RAM ledger, strip and bar disagree, the lethal tag says 36 but DEAL says 18, the boss wheel prints 14 and 3 but they land as 31 and 7, and the aim line hides the incoming attack number. |
| N no-words | 5 | Scrambled frames: color = owner, icon+number per slice, the lit slice under the pointer, card family colors, the big go-stamp and HP before->after arrows all read. The status rows (second half of the strip), the result card and the clutter satellites do not read. |
| D decision depth | 5 | Rules 2.2/2.10: the enemy wheel is respun and fully previewed, and the player wheel persists. With 5 cards, clockwise-only spins of 3/6/9 and a +/-1 nudge, a turn is an enumerable search with exact previews. The interesting choice is "fix my wheel vs push theirs" (aiming: Jolt on enemy moves OVFL 12 -> SHIM 7, take 9 -> 4), but usually one line dominates. |
| C consequences | 6 | The red HP chips, the "12 - 3 = 9" impact equation over the wheel, the LETHAL stamp, DELETED/FIGHT WON and the CORRUPTED line all land. Lost points: the boss runs on 4-digit HP (1374/2048) against 8-damage turns, "PARKED 8" erases a whole turn (boss_p3), and a lethal turn still costs the full hit (lethal: TAKE 12). |
| **Total** | **28/50** | |
| S spectacle | 5 | Impact frame: digital rain, shield arc and the equation chip are good. Otherwise the frames are static stickers. |
| V visuals vs AAA | 6 | Strong comic-ink city backdrop and wheel art. The UI text is small and dense, the result card is a monospace text wall over both wheels, and clutter is unreadable. |
| Fit | 8 | Netrun/daemon/ICE vocabulary, terminal "turn_resolve.exe" and the "1/0" NULL all fit a cyberpunk deckbuilder. |

## P1 (wrong / disagreeing / bugs)
1. **RAM "regen" lies.** scripts/ui/kit/turn_ledger.gd:227 computes regen as a residual (to - from - gain + drain), so card costs and the cap fold into "regen". combat_aiming: "+3 regen -1 drain" while the header says "-1 CARD". combat_lethal: "+2 regen". The rule (GDD 2.2) is +4 RAM.
2. **Three RAM numbers on one frame (story 09).** The ledger says "RAM 6->4 NEXT 8", the strip says "RAM 6 -> 8 (+4 regen -2 drain)" and the bar says 6/12. In combat_refused the ledger says "RAM 6->0 NEXT 4" while the bar says 2/12.
3. **Lethal: tag vs chip.** combat_lethal: the tag says "12 x1.5 PERFECT x2 REPEAT = 36" and the chip says "DEAL 18 -> HP 1->0". The second hit is skipped on a dead target, but nothing says so.
4. **Boss printed values are not what lands.** combat_boss_p2: the wheel shows 14 and the tag "14 x2.2 TIER -> 31". combat_boss_p3: the drones print "3" yet the player takes -14 (two drones x 7) with no visible equation. "TIER" (enemy tier scaling, 1.3^3) sits next to "GOOD" (precision tier): two meanings of tier on one tag.
5. **The aim line hides the incoming number.** In combat_aiming the yellow pencil crosses the preview box and the TAKE line loses its attack value ("TAKE - BLOCK 3 = 4"). The scrambled frame shows the same gap.
6. **The result card covers both wheels and the pointer tags** (combat_after, boss_p2, boss_p3). In boss_p3 it hides the boss NULL pointer tag and a 14 slice. This breaks GDD 9.2: stickers and HUD stay clear of the wheels.
7. **Boss phase 3 slice set** (unverified as a bug). boss_p3 shows OVERFLOW 24 twice and SHIM 14 once. The GDD A table has Shim 14, Shim 14, Defrag 12, Dose, Overflow 24, Null, and boss_p2 shows 14 twice.
8. **Clutter: an attack pointer with no damage chip on the boss side.** The player tag says "2 ATTACK" and the enemy row shows only "SPIN +5", while a "DRONE HP 5->0 HP -5 (skull)" row sits under the player's HP. Whose drone it is cannot be read (unverified).
9. Capture manifest: Godot "String formatting error: not all arguments converted" during the pack run.

## P2 (readability / layout, ranked)
1. The status strip is one long sentence and wraps to two rows on both sides (clutter, boss). In combat_hover, "SPIN +3" overprints the RAM text ("+3 regen SPIN+3)").
2. Vocabulary drift: ATTACK/DEFEND vs SHIM/OVERFLOW/BLOCK vs DEFRAG; REPEAT/RING/NEEDLE for x2; "needle" vs "pointer".
3. The order badge shows "2" (and "3 STATUS") but never "1". DEFEND shows an icon instead of a number, so the order reads as a stray digit.
4. The hovered card zooms over the preview box and the player HP (combat_hover).
5. The result card is a monospace text wall, with no icons, no per-side layout and no wheel tie-in. It fails the no-words test.
6. "1/0" for NULL reads as a fraction or a score when scrambled.
7. Clutter: 6+ satellites per wheel with tiny numbers and no shared grammar for HP vs output.
8. The enemy "GOOD" tag is noise (enemy Perfect stays 1.0x, so only WEAK matters).

## Barriers (rules that cap D, P or C)
1. **Perfect information + one-step search -> one forced line (D).** The enemy respin is revealed and everything else is deterministic with an exact preview. Lever: an enemy wheel that keeps spinning N ticks after SEND IT (momentum known, landing not), commitments that resolve over 2 turns, or variable slice widths so the reachable set has real trade-offs. Sim: enumerate every legal action sequence per turn over sampled states. Measure (a) the number of Pareto-distinct outcomes (dealt, taken, RAM left), (b) the share of turns where the top line beats the second by >= 25 % on a fixed score, (c) greedy vs 2-turn-lookahead agreement.
2. **Tier scaling as hidden multipliers (P).** RP1-d HP x5.12 (2048 boss) and enemy damage x1.3^tier mean the printed slice values are wrong at tier >= 2. Lever: bake the tier into the printed slice values, or scale by adding pointers or slices instead of multipliers. Sim: count preview equations with >= 3 factors per turn by tier, and the fight-length distribution per tier.
3. **Phase floor parks damage (C).** "PARKED 8" turns a full turn into nothing. Lever: overkill past a phase line breaks boss block or shield, or carries a capped amount. Sim: the share of player damage parked per boss fight, and turns with 0 net progress.
4. **Simultaneous offense (C/D).** A lethal turn still takes the full hit (combat_lethal: TAKE 12 -> 60->48). Lever: order offense by precision (Perfect first) or by the order badge, so a kill can pre-empt. Sim: HP lost on lethal turns, and how often the best line changes when pre-emption exists.
5. **Granularity (D).** 30 ticks / 6 slices / 5-tick slices with clockwise-only spins of 3/6/9 and a +/-1 free nudge give a small reachable set. Lever: geometry (7 or 8 slices, uneven widths), counter-clockwise card variants, inner-ring segments that change the action. Sim: the distinct (slice, tier) landings reachable per turn per hand, mean and spread.
6. **Boss heal + block vs deck output (C, unverified).** A +22 heal and +26 block per turn against an 8/turn fixture deck. Sim: boss win rate and turns-to-kill by deck strength at tier 4 after RP1-d.

## Top 5 changes
1. Make the RAM line exact: show the card/nudge spend as its own term ("-1 card"), +4 regen and "capped" when capped, and one RAM figure everywhere (ledger, strip, bar). **P +1**
2. Print tier-scaled values on enemy wheels and drones (31, not 14 x2.2), and drop "TIER" from the tag. **P +1, W +0.5**
3. Show the skipped REPEAT hit ("2nd hit unused: target down"), or cap the tag at the chip value. Also keep the aim line under the preview box. **P +0.5**
4. Rules: test a pre-emptive offense order or a 2-turn commitment in the headless sim, and keep whichever lifts the share of turns with >= 2 Pareto lines. **D +1-2, C +1**
5. Rebuild the result card as a per-side icon panel beside each HP (no-words), off the wheels. Unify the vocabulary (one word per slice type, one per x2 modifier). **N +1, W +1**

## Unverified
- Whether the boss phase 3 slice set (2x OVERFLOW 24) is a phase rule or a fixture/bug.
- Whose drone dies in combat_clutter ("DRONE HP 5->0") and why the boss side has no damage chip there.
- Boss balance after RP1-d (2048 HP) for a real tier-4 deck. The frames use a fixture deck.
- The source of "RAM 6->6 (+2 regen -2 drain)" in combat_lethal (what spent 2).
- Defeat frame text not checked in readable form. Motion, sound and timing not judged (stills only).
- No-words notes: D:/rc_tmp/combat_critic/critic_r2/N_notes.md (written before the readable frames).
