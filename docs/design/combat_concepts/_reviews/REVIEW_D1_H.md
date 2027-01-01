VERDICT: H2 Packet Lanes (34) and H5 Signal Routing (32) go forward. H2 has the best measured decision depth and the most readable threat clock. H5 is the most on-theme and novel, and has a real board that persists. H1 ties H5 on score, but it is an Into the Breach reskin whose threat is easy to dodge.

# Combat critic D1, hacking set H (fresh critic, 2026-10-27)

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| Anchor (current wheels) | 5 | 7 | 5 | 5 | 5 | 27 | 7 | 8 |
| H1 Subnet Grid | 8 | 7 | 6 | 5 | 6 | 32 | 6 | 3 |
| **H2 Packet Lanes** | 8 | 7 | 5 | 7 | 7 | **34** | 7 | 4 |
| H3 Exploit Chain | 7 | 8 | 5 | 5 | 5 | 30 | 6 | 4 |
| H4 Trace Race | 7 | 7 | 5 | 3 | 4 | 26 | 8 | 6 |
| **H5 Signal Routing** | 7 | 7 | 5 | 6 | 7 | **32** | 9 | 8 |
| H6 Bit Register | 7 | 9 | 3 | 4 | 4 | 27 | 8 | 9 |

## Per entry

**Anchor (current game).** Works: the preview chips (HP 60->56, BLOCK, RAM) are exact. On the scrambled frame the wheels, slice numbers and HP bars still read. Biggest flaw: enemy intent is one turn deep and set again by the respin each turn, so the "why/when" of a threat is weak. Planning means fiddling with ticks, not trade-offs. N cold note: two wheels with numbers, a damage/HP strip and cards. It reads as "line up a slice", but you cannot tell which wheel hurts you. Number check: TAKE 7 - BLOCK 3 = 4, HP 60->56 on combat_aiming: **pass**.

**H1 Subnet Grid.** Works: printed red zones and arrows, a 3-turn claim cycle, and Shove to redirect attacks. Trace becomes Heat, which is the best link to the campaign in the set. N cold note: a sentry with an arrow onto a red 3-cell zone, you in or out of it, a gold core. The best no-words read of the set. Biggest flaw: the census shows a solved, low-threat fight. Real choice is 11 %, top-vs-second-30 is 84 %, mean incoming is 0.02 of max HP and greedy loses 8.7 HP. Stepping out of the line is nearly always right. It is also a direct ItB clone (Novelty 3). Number check: Line A has Overclock+Spike ADJ+Hop+Spike Sentry. Dealt 18+14 = 32, ADJ 90->72, RAM 5-5 = 0, Trace +1 +1 hit +2 OC = +4: **pass**.

**H2 Packet Lanes.** Works: packets carry countdown pips and a printed hit. The Adjuster's lanes are printed 3 turns ahead. Daemons and firewalls persist in lanes. It has the set's best depth numbers: real choice 55 %, two-turn gain 6.7 (47 % > 3), top-vs-second 22 %. N cold note: lanes, red packets with dot timers, a boss with an eye, a wall placed in lane 1 vs lane 3. The timers read, the boss reads; what the wall does does not. Biggest flaw: lookahead-2 wins *less* than greedy (60 % vs 72 %, though it loses fewer HP). Either planning is punished or the sim's setup value is wrong. Fights also run 12.0 turns against a cap of 14, so the turn cap is likely a main loss mode (unverified). Number check: Line A has Purge 14 on the Payload plus Scrubber 4 on the front Ping = 18 dealt, and the lane 3 Ping hits the firewall 12->4. Line B has Purge on a Ping (10, capped) + Scrubber 4 = 14: **pass**.

**H3 Exploit Chain.** Works: bars of the running payload against the THR line make the preview perfect. Printed rule + threshold + attack 3 turns ahead. Encrypt order is a real early/late trade. N cold note: rising bars over a red line, op icons, a held card. It reads as "number goes past line". The icons are misleading: lightning = Boost (+8) and "+" = Packet (+4). Biggest flaw: the chain mostly solves itself (adds first, multiplies last). Real choice is 21 % and top-vs-second 65 %. Line B in f2 is a straw man (it is the same chain minus one Amp). Greedy loses 49 HP of 60, which is swing, not control. No board state carries beyond the one held card. Number check: Boost 8 -> Packet 12 -> Amp 24 -> Amp 48, dealt 48-8 = 40, cost 1+0+1+1 = 3 RAM: **pass**.

**H4 Trace Race.** Works: the heist fantasy, sweep rooms printed now and next, the alarm dial and Ghost/Loop/Smash all fit cyberpunk. N cold note: rooms, red patrol routes, your path vs the guard's. It reads as a stealth map; the gold bars (locked doors) do not. Biggest flaw: there is no fight. Real choice is 1 %, top-vs-second 95 %, plans/turn 35, HP lost 1.8 and incoming 0.6 % of max HP. Lookahead does no better than greedy (57 vs 60 %). It is a solved routing puzzle. Number check: Line B DASH 3->4->5 (2 rooms, open doors) + HACK room 5 = +1 data. The Adjuster leaves room 5 and sweeps 4/1/2, so damage is 0: **pass**.

**H5 Signal Routing.** Works: a persistent 4x3 board where cards are gates. The f2 trade is clear: deal now (Line B, +6) vs. DELAY for 10 next turn (Line A, 0 now). The printed row sweep and "CUT next" make the enemy's why/when visible 2 turns ahead. The theme is exactly "route your signal to the core". N cold note: a red sweep across the top row, a trunk wire to a red core, a pause-gate placed on the trunk vs. in the swept row. The sweep reads; DELAY's stored value does not. Biggest flaw: the defense is one-dimensional. Each gate soaks 1 against a 12/12/18 hit, so greedy loses 51.6 HP of 60 and the defense choice is near cosmetic. Top-vs-second is 57 % and the two-turn gain only 3.57 (19 % > 3). Number check: Line B AMP col1 3->6 along the wire = 6 dealt; attack 12 on row 1 minus 1 soak (DELAY) = 11 taken. Line A takes 12 with no gate in row 1: **pass** ("next turn 10" = DELAY releases 3+2 = 5, x2 AMP: pass).

**H6 Bit Register.** Works: it is exact (P 9) and the most hacker-literal: XOR attack, printed A/Z masks for 3 turns, and a register that carries over. N cold note: rows of colored squares and up/down triangles, like a music sequencer. I could not tell what is threatening what. Biggest flaw: the census says no planning. Two-turn gain is 0.20 (2 % > 3), lookahead does worse than greedy (78 vs 82 %), and HP lost is 8.3. Turns become an XOR puzzle you compute, not a trade-off you weigh. Number check: Line A P = 11011101, E = 01000101, XOR = 3 bits, x3 = 9; masks met, take 0. Line B XOR = 4 bits = 12: **pass**.

## Top 2 to take forward (3 changes each to reach 38+)

**H2 Packet Lanes (34 -> 38+)**
1. Fix planning so it pays (D +1/+2). Find out why lookahead-2 loses to greedy (60 vs 72 %). Then give lookahead something to win: Payloads that grow +X per tick if left alive, or a Reroute/Throttle that makes two packets arrive together on a firewall. Target: lookahead >= greedy + 10 pts.
2. Make the turn cap stop being the loss mode (C/D +1). Mean fight is 12.0 of 14 turns. Cut Adjuster effective HP or speed up daemon scaling so kills land around turn 8. Report how losses split between HP and the cap.
3. Make lanes read without words, with a hacking twist (N +1, Novelty +2). Show a per-lane "incoming next phase" sum at the rig edge, and a firewall HP-vs-hit chip on each lane. Add one verb no lane game has: Reroute a packet into another packet's lane to make them collide (both take damage), or hijack a weakened Ping into a daemon.

**H5 Signal Routing (32 -> 38+)**
1. Make defense a real build (D +1, C +1). Replace "1 soak per gate" with gates that differ in soak (e.g. a FIREWALL gate that soaks 4 but passes signal at -1). Lower the 12/12/18 sweep so greedy loses about 30 HP, not 52. That way "armor the swept row vs amp the trunk" is a real trade.
2. Show the board's future (W +1, N +1, P +1). Put the value on every wire segment, show DELAY's stored number on the cell, and draw a ghost of next turn's board after the printed cut/burn. That puts the "10 next turn" in f2 on the board instead of in text.
3. Widen the plan space (D +1). Top-vs-second is 57 % and the two-turn gain is 3.6. Add one more routing verb (a rotate/move-gate card or a 2-cell bridge) and make the countermeasure printed 2 turns ahead target your highest-value cell. Then rerouting around the next cut competes with amping.

## Hybrids

1. **H5 board + H2 packets ("Contested Bus").** Enemy packets ride the H5 rows from the core toward your rig on H2's printed countdowns. Gates on a row both carry your signal to the core and block or absorb the packets coming the other way. One board puts H2's depth and readable timers onto H5's persistent, on-theme circuit. Every placement becomes attack-vs-defense in the same cell, which fixes H5's flat defense and H2's low novelty.
2. **H1 Trace clock + Shove on the H5/H2 board.** Take H1's Trace (it rises each enemy phase and when you are hit, alerts at 6, and becomes campaign Heat at fight end) as the fight clock. Take H1's Shove as the one "redirect" card: push the printed sweep or a packet one row/lane. This gives both top picks a carry-over to the campaign (C) and an ItB-style redirect payoff, without H1's grid that is too easy to dodge.

## Unverified
- H2: why lookahead-2 loses to greedy (policy bug vs. design); the split of losses between HP and the turn cap.
- H2 f2 Line B: whether the lane 2 Ping's HP bar should already show the Scrubber's 4 (the frame is before the enemy phase; read as consistent).
- H5: the "next turn" signal numbers assume the "CUT next" cell falls after next turn's play; read from the frame, not from sim.py.
- H4/H6: lookahead < greedy, not investigated.
- Census numbers themselves were not rerun (read from census.md). H1 used 100 fights, the others 200.
