VERDICT: 27/50 - the preview math is honest and the wheel-plus-chip turn reads, but rule flatness (Perfect = Good, full respin each turn, a spin-heavy hand) caps decision depth, and several shown numbers or labels contradict each other.

Fresh critic, round R1. Evidence: r1_scr (cold pass first, notes in N_notes.md), r1, r1_story 06-12, GDD 2 / 6 / 9.2, pointer_tag.gd, billing_daemon.tres. Scratch: D:/rc_tmp/combat_critic/critic_r1/.

## Scores
| Axis | Score | Reason |
|---|---|---|
| W what/why/when | 6 | Pointer tags carry the tier word and a formula ("WEAK 5 x0.5 -> 3", start). The aim arc plus "1 LANDS HERE" ghost (aiming) shows where a card goes, and DEAL/TAKE sits in the centre. The *why* blurs: one red box means ring x2 on my wheel but something else on the daemon's (no ring in content). RESIST sits among the damage chips, and block has three names. |
| P predictability | 7 | Preview equals result where I could check: start "HP 60->51, -9" leads to after "YOU TOOK 9 (12 - GUARD 3)" and 51/60. Impact "12 - 3 = 9". Story 09 "12 - GUARD 5 = 7" is consistent. Two cases lose it: lethal shows "12 - GUARD 3 = 1", and boss "14 x2.2 -> 31" names no source. |
| N no-words | 5 | Scrambled: wheels, pointers, slice icons + numbers, the aim arc, the SEND IT button and the "12 - 3 = 9" pop all read. The chip row, the center ledger, the RESIST and RAM chips and the card identities do not: 4 of 5 cards share the rotate glyph (start). In clutter, the satellite dials are noise. |
| D decision depth | 4 | The hand is mostly "spin N clockwise" (start: Jolt x3, Brute Spin, Fine Tune). PERFECT and GOOD give the same output (GDD 2.4; after "PERFECT 6 x2 = 12" vs boss_p2 "GOOD 6 x2 = 12"). Each turn's question collapses to "land my biggest slice, push theirs off its big slice", often with one obvious answer. |
| C consequences | 5 | Impact pop, LETHAL stamp, DELETED / FIGHT WON and the site going "OURS NOW" (victory) land. But block evaporates every turn, the ledger is a text box over the wheels (after), and in the boss frames the player deals 12 into 1004/1638 while the boss heals +22 per turn, so hits don't move anything. |
| **Total** | **27/50** | |
| S spectacle | 6 | Data-shard block wall with the "0110" glyph spray (impact), grease-pencil arcs, the DNA-helix boss backdrop. Between hits the turn is still mostly static. |
| V visuals vs AAA | 6 | Strong comic-ink city and wheel art. The HUD chip rows are small, dense and unaligned. The center ledger box looks like debug output. |
| Fit | 7 | Netrun header, "turn_resolve.exe", daemon names and invoice drain fit cyberpunk well. Wheels as ICE cracking is a good, legible metaphor. |

## P1: wrong or confusing info, disagreeing numbers, bugs
1. **combat_lethal**: the preview box reads "TAKE 12 - GUARD 3 = 1". The arithmetic shows 1 where 12 - 3 = 9: the result is clamped to remaining HP inside a subtraction. Show "= 9 (lethal)" or "9 -> HP 0".
2. **combat_lethal fixture vs label**: the manifest says "the plan kills the enemy: its wheel wears LETHAL". The frame shows LETHAL on the *player's* wheel, the player deals 0 (pointer on block 5) and the enemy stays 1/42. Either the fixture or the stamp target is wrong.
3. **combat_boss_p3**: the plate reads "PHASE 2 OF 3" (crop p3_head.png) with the same wheel, tags and ledger as boss_p2, at HP 431/1638. Phase 3 is not shown, or phase change does not update the plate or pointers (GDD 2.11).
4. **boss_p2 / boss_p3 result box**: the text overflows and is cut: "THE GENOME CORE: +22 AT TURN START · +26 BL".
5. **The tier word fused with the ring factor**: "PERFECT 6 x2 = 12" (after) and "GOOD 6 x2 = 12" (boss_p2). The x2 is the inner ring (pointer_tag FACTOR_WORDS "RING"), but next to the tier word it reads as the tier's multiplier. GDD 2.4 makes Perfect and Good both 1.0x.
6. **Same red box, two meanings**: on the player it carries the ring "2". On the Billing Daemon (no inner ring; content pointer_ticks only) the same red "2" box sits above a GOOD 12 that deals 12, not 24 (after, start).
7. **Block vocabulary disagrees**: preview chips "BLOCKED (3)" and "GUARD +3" (start), ledger "12 - GUARD 3" and "+3 BLOCK", last-turn line "3 blocked · +3 block". That is one quantity under three words. The legend says BLOCK "removed at the end of the turn" while GDD 2.6 says DEFRAG "expires start of your next turn". The legend's SBOX is charges, while GDD 2.6's SANDBOX is a shield with cap 15 (doc drift: GDD 2.6 or the legend is stale).
8. **RESIST chip**: "RESIST 1 +1" sits in the damage chip row beside HP. It is *spin* resistance (GDD 2.5; billing_daemon passive_resistance = 1), yet a reader expects it to cut the 12 damage, which still lands as -12 (after, refused). The red "+1" / "+5" is unexplained.
9. **RAM chip basis**: the start preview chip says "RAM -2". The turn result says "RAM +2" for the same turn (net of the +4 regen). The label is the same, the basis differs.
10. **boss_p2**: the "14 x2.2 -> 31" tag shows a 2.2 factor that nothing on screen explains. "PARKED -12" (boss_p3) and the red "?" chip beside the player's HP -31 are also unexplained.
11. **clutter**: the second chip row "DRONE | LETHAL | HP 5->0 | HP -5 skull" sits right under the player's 60/60. LETHAL reads as the player dying. The "DRONE" owner label is small grey text.

## P2: readability and layout (ranked)
1. The turn-result ledger box sits mid-screen over both wheels at the start of the next turn (after, boss_p2). It covers the slices you must plan on. Dock it, or fade it on first input.
2. The chip rows run under both wheels and meet in the middle. In hover, the enemy-side "RAM -1" chip abuts "42/42" and reads as the enemy's RAM. The hovered card covers the player's chip row.
3. The hand looks the same: 4 of 5 cards share the rotate glyph and yellow frame. Only the small number differs (3 / 3 / 6 / 3).
4. The aiming arc (grease pencil) runs through the DEAL / TAKE box (aiming), so "DEAL 0" is half hidden.
5. The "1/0" NULL slice glyph reads as a fraction or a score, in both the scrambled and the readable frames.
6. In clutter, 12 satellite dials with 8-px numbers and badge tabs make both wheels unreadable. The left daemon rail icons have no labels.
7. The floating "WEAK" sticker in resolving duplicates the pointer tag.

## Barriers (rules, not UI)
1. **Flat precision**: Perfect = Good = 1.0x (GDD 2.4), so precision only matters for avoiding WEAK and for Perfect hooks. This caps D (a nudge from Good to Perfect rarely changes the number) and C. *Lever:* Perfect 1.5x, or Good 1.0 / Weak 0.5 / Perfect 1.5, or a wider Perfect window with ticks per slice set to 6. *Sim:* over N seeded turns with the full plan enumerated, count the share of turns where the best plan's tier choice changes the output; then measure the change in optimal-plan entropy.
2. **Full respin every start of turn** (GDD 2.2.1): every positional setup is wiped, so each turn is an isolated puzzle with no planning across turns. This caps D. *Lever:* enemy wheels drift +-k ticks instead of a full respin; the player wheel keeps its position; or respin only the wheel that fired. *Sim:* value of setup = win-rate or damage delta between a planner that looks one turn ahead and a greedy one. It is about 0 today by construction.
3. **Simultaneous resolution with block that only lasts the turn** (GDD 2.2.3 and 2.6): defense is just "subtract from this turn's incoming". Nothing carries, so C and D stay thin (one HP number moves). *Lever:* resolve in pointer order (clockwise from the top) so order is a choice; let block carry at 50 %; or tie block overflow to a counter-hit. *Sim:* distinct Pareto-optimal plans per turn (damage dealt vs damage taken vs RAM); target 2 or more on more than 50 % of turns.
4. **Spin-only hand verbs**: the manipulation table (GDD 2.5) is all "move the wheel". Most cards are Spin N clockwise, so many turns have one forced answer (spin until the big slice lands). This caps D. *Lever:* more counter-clockwise options, cheaper Flip, Freeze/Anchor as common cards, or cards that change slices rather than position. *Sim:* share of turns where the top plan beats the second-best by more than 30 % of its value (a forced answer).
5. **Boss economy** (boss_p2: 1638 HP, +22 heal at turn start, +26 block, against a player output of about 12): the numbers make single hits feel meaningless, capping C, and may make the fight unwinnable. *Lever:* boss HP scaled to about 8-12 good turns; phase thresholds in segments; heal tied to a breakable hub (GDD 2.8 Hub Breach). *Sim:* turns-to-kill distribution and the share of seeds where boss net HP rises turn over turn. Unverified whether the capture was a fixture.

## Top 5 changes
1. Split the pointer tag into the tier word and a separate factor breakdown with named sources ("RING x2", "PHASE x1.1"). Fix the lethal "= 1" display. Expected: P +1, W +1.
2. Give tiers numeric teeth (Perfect 1.5x) and sim it as in Barrier 1. Expected: D +1.5, C +0.5.
3. Replace the full start-of-turn respin with drift (+-k) on enemy wheels and a persistent player wheel. Expected: D +1.5.
4. Use one block word (BLOCK) everywhere. Move RESIST out of the damage row onto the wheel rim as a "lock" pip. Separate the RAM-now chip from net RAM. Expected: W +1, N +0.5.
5. Dock the turn ledger as a side strip, and make results land on the wheels and HP bars (a number flying into the bar, the bar chunking off). Expected: C +1, S +1, N +0.5.

## Unverified
- What the red box with a "2" above the Billing Daemon's and the boss's pointers means (no inner ring for the daemon in content).
- The source of the boss's x2.2 factor; what "PARKED -12", the red "+1" / "+5" next to RESIST, and the "?" chip mean.
- Whether boss_p3 failed to reach phase 3 in the fixture, or the plate or pointers do not update on a phase change.
- Whether the boss's 1638 HP and +22 heal are real tuning or a capture fixture.
- Whether the Jolt landing (3 ticks minus RESIST 1, onto the 7 slice at GOOD) matches the resolver: the tick offsets are not shown.
- Which is current, legend or GDD 2.6, for BLOCK expiry and the SANDBOX semantics (DECISIONS not opened).
- The Godot error "String formatting error: not all arguments converted" in the capture manifest. The source screen is not identified; it may be the cut boss ledger line.
