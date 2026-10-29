VERDICT: D4_H1 (Code-base Tower, 36) ranks first and D2_C (Packet Lanes, 34) second. H1 is the only entry that pairs a readable 3-turn telegraph and an exact preview with consequences that carry (slice HP, broken slices, Trace into Heat), and no single card dominates its lines. D2_C plans the deepest but costs too little and drops the game's wheel identity. D4_E2 (29) has real choices but rarely uses 4 of its 12 cards and does not read without words.

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| D4_H1 Code-base Tower | 8 | 8 | 5 | 7 | 8 | **36** | 8 | 7 |
| D2_C Packet Lanes | 8 | 8 | 6 | 7 | 5 | **34** | 7 | 4 |
| D4_E2 Shifting Waves | 6 | 7 | 3 | 6 | 7 | **29** | 7 | 8 |
| Anchor: current game | 6 | 7 | 6 | 5 | 4 | **28** | 7 | 7 |

## Per entry

**D4_H1.** N note (cold): the frame reads as "enemies close in on a hex of my modules, and the lightning modules shoot the skull". I could tell the two panels were two alternatives. I could not tell when each packet lands (the countdown is a small number beside it, with no pips) or what each card does.
- Works: printed waves 3 turns deep plus a clockwork +1 step make Lock and Nudge a real "this turn or next turn" choice. BURST reach (12/10/2) overlaps the ports the heavy packets use (Payout always comes in at 12), so damage and defense compete for the same facing. Card use in the best line is flat (Spin2 15% to Nudge 42%), so no lever dominates. Slice HP, broken slices and Trace all carry past the fight.
- Biggest flaw: build identity is claimed but not delivered. Ghost wins 0/40 and BreakerPlus wins 40/40 (codebase.md), so only one ring is playable and the rewards are runaway. Smaller issues: Cloak at 32% is a Trace upkeep tax rather than a choice; turn 1 costs 0 HP on both lines; the "Tower next turn" labels overlap in f4.
- Number check: PASS. f3: BURST x2 = 16 plus 8 gives 117 -> 93. Shield wear ceil(14/3) = 5 (10 -> 5), then ceil(12/3) = 4 (5 -> 1). Trace 2 +2 (Overclock on a burst) +1 = 5. 9 slice HP = 5 scrap. f4: RAM 4 = 3 + 1 CACHE. `sim.py --selftest` run here: 200 turns, 0 mismatches.

**D2_C.** N note (cold): the frame reads as lanes, my programs on the left, red packets with pips (turns to arrival), a big enemy at the back, and walls. The before/after bars on the right are unlabeled. This is the most legible no-words frame.
- Works: the countdown pips, the printed hit, the per-lane incoming sum at the rig and the firewall hit-vs-HP bar make W and P almost free. Reroute + Throttle collisions are a real setup play: two-turn gain share is 50%, and lookahead beats greedy by 13 points. Wipe stops daemons from becoming a permanent engine.
- Biggest flaw: consequences are light. Only 7% of max HP is taken per enemy turn, greedy wins 79% (top of the band), Heat is 0 and nothing carries past the fight except HP. It also abandons the wheel and code base, and lanes are well trodden (Inscryption, PvZ-likes).
- Number check: PASS. f2/f3 line A dealt 52 = collision 18 + 18 (the Ping dies to the Payload's HP; the Payload takes 18), then daemons 4 (lane 1) + 4 + 8 (lane 3 Payload, 30 -> 0). HP 60 -> 42 = the Ping's 18. The selftest was not run (not required for D2).

**D4_E2.** N note (cold): rings of red units, a central six-part wheel, a brown wedge (unclear), red dots near the hub, and orange cards with an eye cost. I could not tell what moves, what lands, or what the wedge means. It is too dense to read without words.
- Works: the two-lever premise (turn the tower versus bend the waves on one RAM pool) is the most novel of the three. The rim dots (this turn and next turn, per sector) are a good preview device. Real choice is 44%, and the turn rider makes cheap tower cards compete.
- Biggest flaw: the wave lever is mostly dead weight. Pull is played on 0-1% of turns, Scramble 5%, Firewall 8% and Spin3 4%, so 4 of 12 cards rarely matter, and Strike (40%) is the top card. Two-turn share is 25% and lookahead gains only +10, so rotating rings add reading cost without much depth to show for it. The 24 HP Adjuster ends fights in 5.8 turns (55% are under 6), and 6 HP slices break by turn 2.
- Number check: PASS. f3: Worm 14, rider -5 = 9, REPAIR slice absorbs 6, 3 to HP (51 -> 48). Adjuster 24 -8 -14 = 2. Code base +4 -6 = -2 net. Trace 1 -> 0 (fade, no LOUD card). `sim.py --selftest` run here: 202 turns, 0 mismatches, forecast 85/85, rim 69/69 checks.

**Anchor (current game).** The wheels, the result chips and the DEAL/TAKE box give a full one-turn preview, and numbers survive the scramble (N 6). But the enemy respins every turn, so the telegraph is one turn deep. The decision is mostly "line up the best slice" (D 5), and outcomes are HP plus some Heat (C 4).
- Number check: aiming PASS (WEAK 5 x 0.5 = 3 block; 7 - 3 = 4; 60 -> 56). Lethal is ambiguous: the tag reads 12 x 1.5 x 2 = 36 but DEAL shows 18 (HP 1 debug state; possibly one hit shown). Marked unverified.

## Top 2 to take forward

**D4_H1: 3 changes to reach 38+**
1. Make build identity real. Tune per ring (enemy HP or deck per operative) so Breaker and Ghost both win greedy 55-75%, and give reward slices a cost: a LANCE or BULWARK raises the enemy tier, or takes a slice HP or RAM penalty. Re-census Ghost and BreakerPlus at full size. (D +1)
2. Turn Trace into a choice, not upkeep. Replace Cloak with a trade-off card (for example "Trace -3, the tower skips its fire phase on one slice"), and start the threat on turn 1 (a turn-1 packet that lands). Target: two-turn share at 40% or more. (D +1, C holds)
3. Fix no-words reading. Put arrival pips on every packet, add a per-port incoming sum at each slice's outer edge (D2_C's rig box idea), and show the next-turn facing as a ghost arrow on the ring itself rather than a separate mini-ring. (N +2)

**D2_C: 3 changes to reach 38+**
1. Add carry-over. Programs keep their damage as integrity between fights (repair at a camp), and Reroute and Purge become LOUD (Trace into Heat). (C +2)
2. Raise the threat. Retune so greedy wins about 65% and lookahead 80-88%, with HP taken at 12% or more per enemy turn; for example, firewalls absorb up to their HP and the overflow hits the rig, rather than "overflow lost". (C +1, D holds)
3. Restore build identity and fit. Make the rig a per-operative 3-slot code base (slot types fixed by class; rewards replace a slot) that decides which program types each lane can host. (Fit +1, Novelty +1, D +1)

## Hybrids
1. **H1 tower + D2_C collisions and lane sums.** Keep H1's clockwork code base, 3-deep waves and slice bill. Port D2_C's collision rule: Shove or Stall onto a port where another packet arrives the same turn makes them collide by HP. Also port the per-port incoming sum. Shove and Stall then become setup plays (D2_C's 50% two-turn share comes from exactly this), and the sum fixes H1's weakest axis, N. Expected to beat both parents on D and N without losing H1's C or Fit.
2. **H1 + E2's rim landing dots and turn rider.** Take only E2's two good devices: the per-sector "this turn / next turn" rim dots, and the rider (any tower-turn card gives the biggest arriving hit -5). Drop E2's rotating rings, which cost a lot to read for little depth. This gives H1 a no-words preview and keeps rotation cards competitive with wave cards.

## Ranked integration recommendation (judge in the real Godot game)
1. **D4_H1, ideally with hybrid 1.** Riskiest thing to prove in-game: that a naive player, at text 1.0 with no frame labels, can predict next turn's facing (clockwork step versus Lock) against packets 2-3 turns out. Prove it with a scrambled-text naive playtest that asks "which slice faces port 12 next turn, and what hits it?". Second risk: replacing the enemy wheel with waves must still feel like fighting a corp, and both starting rings must win (Ghost is at 0% now).
2. **D2_C, only as the fallback if H1's clockwork does not read.** Riskiest thing to prove in-game: that the fight has stakes. At 7% HP taken per turn, 79% greedy wins and no carry-over, it may play as a solved puzzle. Prove that HP taken and the Heat or program damage land before investing, and that dropping the wheel does not cost the game its identity.
(D4_E2 is not recommended for integration until its wave cards are used on a meaningful share of turns and it passes a no-words read.)

## unverified
- Census numbers (win rates, two-turn share, card-use shares) were not re-run; I trusted census.md and wavestat.json. Only the two D4 selftests were run (both PASS).
- D2_C selftest not run; D2_C collision accounting was checked on one frame only.
- E2 lookahead-harness change (candidate set) not audited for bias.
- Anchor lethal frame: the 36 on the tag versus the 18 in DEAL (debug HP 1).
- Novelty comparisons to shipped games are from general knowledge, not screenshots.
