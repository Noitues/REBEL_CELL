VERDICT: D3_A (Lanes + Gates + Trace, 33) and D3_C (Clockwork Tower, 32) go forward. A is the clearest, most consequential fight here and has a real planning skill gap. C is the best-reading new idea: the wheel becomes your code base and you can see three turns ahead. C needs more planning depth, A needs harder fights for good players. D3_D ties C on score but trades C's printed facing for dice.

Fresh critic, round D3, 2026-10-27. Scored on design only (no S or V). Census numbers are read as evidence, not as the verdict.

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| Anchor: current game (wheels, RP1/RP2) | 6 | 7 | 4 | 5 | 5 | 27 | 7 | 6 |
| D3_A Lanes + Gates + Trace | 7 | 7 | 5 | 7 | 7 | **33** | 7 | 5 |
| D3_B Lanes fired by the charge wheel | 6 | 6 | 5 | 6 | 4 | 27 | 6 | 6 |
| D3_C Clockwork Tower | 7 | 7 | 6 | 5 | 7 | **32** | 7 | 7 |
| D3_D Spinning Tower | 6 | 7 | 6 | 6 | 7 | 32 | 7 | 7 |
| D3_E Shifting Waves | 6 | 6 | 4 | 8 | 5 | 29 | 7 | 8 |

## Per entry

**Anchor (current game).** What works: intent chips ("2 ATTACK", "1 LANDS HERE") plus a full DEAL/TAKE preview chip mean W and P are solid, and the free nudge or spin to a Perfect is a crisp micro-decision. Biggest flaw: the scrambled frame reads almost nothing (two wheels of numbers), and a turn usually reduces to "line up the best slice, block the rest", with little that carries beyond HP. N (cold, scrambled): two wheels facing each other, numbers on slices, a row of cards; the outcome strip is the only "what happens" cue. Number check: unverified. The aiming frame previews HP 60->56 but the result shows 60->51 (12 taken, minus 3 block). The aiming shot is probably from before the last card, so this is not counted as a fail.

**D3_A Lanes + Gates + Trace.** What works: every threat has a printed countdown, a hit number and a lane. The Adjuster's next 4 actions and their lanes are printed, and a Wipe sits as an icon on the lane it will hit. A program that is both gun and wall turns placement into a real trade, and Trace->Heat makes LOUD cards cost you on the campaign map. The census backs this: real_choice 57%, two_turn_gain share 51%, lookahead +36 points. Biggest flaw: a planning player is barely threatened (lookahead wins 99% and loses only 20.7 HP), so the skill gap becomes a solved puzzle. Your operative's wheel and build identity (the game's signature) are gone: the rig is generic. The breach rule ("programs ignore packets and hit the Adjuster x2") needs a sentence to explain, and overflow math through two programs is mental arithmetic. N (cold): three lanes, a red enemy box at the right, our tiles on the left, a dashed line to the boss, two plans compared by bars. It reads as lane defense, though what the pips mean is not readable. Number check: PASS. In f2 line A the Adjuster shows 48. In f3, the breached lane-1 Sniper 9x2=18 and Wall 2x2=4 give 48-22=26, matching the log ("55 -> 26" including Exploit 7). The Ping hit 15 minus the 6-HP program absorbing leaves 9 to HP, matching f3.

**D3_B Lanes fired by the charge wheel.** What works: it keeps a wheel (the signature) and links it to lanes. "Now X / hold: next Y" is a good hold-or-fire tell, and the 54 on the lane-2 rig box (Payout 28 + 14 + 12) is a strong telegraph. Biggest flaw: two clocks to track (needle drift and packet countdowns), with charge math on top. The wheel numbers in f2 show the value after firing, so the fired Burst slice reads "5" next to "SEND IT fires ... Burst 10", which looks like a contradiction. Nothing carries past the fight (C target missed by its own census). top_vs_second_30 is 44%, so many turns are close calls rather than clear trade-offs. N (cold): wheel with a highlighted wedge, three lanes of red packets with dot pips, bars on the right. You can tell it fires the wedge into a lane, but not which lane. Number check: PASS. Burst base 5 x charge 2 = 10 and Adjuster 50->40 match (sim.py `slice_value`, line 43). Line B: charge 3 gives 15 and Adjuster 35. Dealt 46 = 40 + 6 is unverified (probably overkill capped on a packet).

**D3_C Clockwork Tower.** What works: the code base as a 6-slice tower ringed by incoming packets reads at a glance. Ring distance is the countdown, each packet's hit is printed, the panels show 3 turns of waves, and the red arc marks the Adjuster's reach. Because the step is printed, slice order is a schedule you can plan, and Breaker vs Ghost vs LANCE/BULWARK/FLAK give real build identity. Persistent slice damage (24.4 of 54 missing per fight) gives the result weight. Biggest flaw: depth. two_turn_gain share is 27% (missed) and top_vs_second_30 is 63%, so most turns have one clearly best line. The clockwork turning makes the obvious move often correct. Also, f3's Adjuster bar shows 94/100 while the log in the same frame says 100 -> 78 (frame mismatch). N (cold): best of the set with E. Enemies converge on a cluster of our tiles, yellow arrows to a boss bar, cyan turret shots, three action cards. Number check: PASS. Hack 6 + BURST 8 + 8 = 22 gives 100->78, and shield wear ceil(13/3) = 5 matches "STOP -5" and the log.

**D3_D Spinning Tower.** What works: the same strong board as C. The random respin keeps the current game's spin heritage, Lock is a clear plan-ahead token (used on 39% of best lines), and two_turn_gain just meets 35%. Biggest flaw: "Tower next turn: ? ? ?" means you cannot plan your own facing unless you pay for Lock, so W drops. Greedy wins 80%, the top edge. The chosen line in f2 breaks a SHIELD permanently for +8 Adjuster damage: the score ignores code-base carry, so "best" lines sacrifice the campaign asset without the player seeing that as a price. N (cold): same as C. Number check: PASS. Overclocked BURST 16 + BURST 8 = 24 gives 90->66 (f4 shows 66/90). Two Claims shoved onto the shield wear 5+5=10, which breaks the 10-HP shield ("1 slice(s) break", f4 shows "broken 0/10").

**D3_E Shifting Waves.** What works: the deepest decision space. real_choice is 60%, top_vs_second_30 is only 23%, two-turn gain 45%, and wave cards are in 88% of best lines. Bending printed rings instead of the tower is the most novel idea in the round. Biggest flaw: you must compute 4 rings of rotate/swap motion yourself, so the f2 frames are icon soup (N 4). 10.6% of turns hit the 5000-plan cap, a sign a human cannot see the space either. Threat is too low (6% HP taken, misses the target). Slices are so fragile (2-4 HP) that the code base is shredded by turn 2 (slices hp 12 -> 6). Shove is near-dominant and Reverse is dead. The f3 log also under-reports damage: "Worm 6 -> SHIELD: blocked 6 (no HP lost), slice -1", but sim.py takes 3 HP of absorb plus 1 HP of wear, so a 4-HP shield breaks. The Firewall's 2 damage to the Adjuster (40 -> 34 vs a logged -4) has no log line. N (cold): a dense radial with many small red icons, two plans and a card row. The hub reads as "us"; which ring hits next does not read. Number check: PASS on the rules (`python sim.py --selftest`: 201 turns, preview == resolve, 84 forecast checks, PASS). FAIL on the frame's log wording (slice damage shown as -1 when it is -4).

## Top 2 to take forward

**D3_A Lanes + Gates + Trace: 3 changes to reach 38+**
1. Tune against the planner, not just greedy. Lookahead 99% / 20.7 HP lost means the fight is solved. Escalate the Adjuster cycle (Payout grows each lap, or Trace pushes a lockdown Ping) until lookahead sits near 80-85% and greedy near 55%.
2. Give the rig an operative identity. Make the programs your code base (per-operative starting programs, rewards that upgrade them, damaged programs that stay damaged), so build identity and C (carry) aren't held up by Trace alone.
3. Make the chains readable before commit. Print the overflow result per lane as "-> you N" (in place of the bare red bar), show a lane's breach state as a lane overlay the turn it will trigger, and give LOUD a glyph on the card. This lifts N and P.

**D3_C Clockwork Tower: 3 changes to reach 38+**
1. Make delay cost something, to lift two-turn gain above 35%. Packets that are Stalled or survive grow (A's Payload rule, +2 per turn printed), or add D's Lock as a second planning lever. Then "Stall the Payout" stops being free.
2. Lift threat into the HP target: non-shield absorb 2 -> 1, or Claim 13 -> 14 (11.5% HP taken today, target 12%+), and get greedy back to about 65%.
3. Show the carry on the decision. Add a "code base: -N slice HP (repair cost X)" bar to the line preview and fold it into the line score, so that breaking a shield for 8 damage is a visible trade, not a hidden loss. Also fix the f3 boss-bar vs log mismatch.

## Hybrids
- **H1 "Clockwork Tower + Trace + Lock" (C x A x D).** C's printed-rotation tower and board, D's Lock as the single plan-ahead card, and A's LOUD cards (Overclock, Spin3, Hack) feeding Trace -> lockdown -> campaign Heat. It beats C because Trace adds the cross-turn trade C lacks. It beats A because it keeps the wheel as the operative's build and reads better without words.
- **H2 "Tower with one shifting ring" (C x E).** Keep C's fixed board, but only the outer wave ring gets one printed motion (rotate +-1). E's Shove/Pull/Firewall act on rings 0-1 only, and Reverse is dropped. This keeps most of E's depth (wave-bending is in 88% of best lines) at C's readability, and cuts E's plan explosion to C's level.

## Recommendation
Build **H1** (C's clockwork tower plus D's Lock and A's Trace). The first rule change is that unresolved packets grow each turn (printed), so delaying has a visible cost and two-turn planning matters.

## unverified
- Anchor preview vs result (aiming 60->56, after 60->51): the frames may show different card lines.
- D3_A "Dealt 70" and D3_B "Dealt 46" decompositions (overkill capping assumed).
- D3_C and D3_D selftests were not run (only D3_E's was). Ghost / BreakerPlus wheels were not run for any entry.
- D3_E: the fast census (100 fights, lookahead on 50) is used; whether a 200-fight run overwrote census.md was not checked beyond both files being identical now. Two-turn numbers are biased by 10.6% capped turns.
- Whether the lookahead policies are near-optimal (the size of the skill gap depends on it).
