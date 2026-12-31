VERDICT: Build the Code-base Tower: it edges Packet Lanes on /50 (33 vs 32) and is the only entry that pairs a readable board with consequences that carry into the campaign (slice HP and Trace become Heat) while keeping the wheel identity; Lanes scores C 4 (nothing carries, Heat 0.0) and Waves loses N/P/S to four rotating rings that need a 13-line legend.

# REVIEW_PL1: combat concept reference plates (fresh critic, round PL1, 2026-10-27)

## 1. Scores
| entry | W | P | N | D | C | /50 | S | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|---|
| tower: Code-base Tower (D4_H1) | 7 | 7 | 6 | 6 | 7 | **33** | 7 | 8 | 7 |
| lanes: Packet Lanes (D2_C) | 8 | 6 | 7 | 7 | 4 | **32** | 8 | 5 | 4 |
| waves: Shifting Waves, spinner (D4_E2) | 5 | 6 | 4 | 5 | 6 | **26** | 4 | 8 | 8 |

Anchors: Into the Breach ~44, Balatro ~42, Slay the Spire ~38, Monster Train ~33. Tower and Lanes sit at about Monster Train level; Waves sits below it.

## 2. Per entry
**Tower.**
- What works: the board is the plan. Each packet carries its hit size and its countdown on the ring. A reach arc shows where BURSTs can hit. The "hits this turn / next / turn after" lists sit beside the board, and every line prints its slice-HP bill and its Trace. This is the Into the Breach grammar plus a cost.
- Biggest flaw: about 60 numbers are on screen at turn start. The port numbers are about 10 px, packet HP is a tiny dark sliver, and the two packets at port 12 overlap. Which slice a packet will hit is only implied: the player has to combine port, facing and next turn's printed step.
- Number check, PASS:
  - p1 RAM 4 = 3 + 1 per intact CACHE.
  - p2 line A: Adjuster -24 = BURST 8 + Overclocked BURST 16, so 117 -> 93. Trace 2 +2 (Overclock on a BURST) +1 (enemy phase) = 5.
  - p3 shield wear: ceil(14/3) = 5 and ceil(12/3) = 4, total -9.
  - Score 24.5 = 29 dealt - 0.5 x 9.
- Census: real_choice 35 %, lookahead +17 points over greedy, two-turn share 34 % (target missed), decided_before_act 1 %.

**Lanes.**
- What works: the strongest cold read (Monster Train / Plants vs Zombies grammar). Countdown is a big number plus pips, "hit N" sits under each packet, the rig wall shows the incoming sum per lane, and the next four Adjuster actions are printed by lane.
- Biggest flaw: nothing carries out of the fight. There is no Trace, Heat is 0.0, and HP actually taken is 7 % per turn. Also, the event log does not add up to its own total: p3 says "Dealt 52" but its lines sum to 16. The Reroute collision (18 + 18) and the Payload kill are missing from both f3 and the plate.
- Number check, PASS on the board, FAIL on the log:
  - Payload hit 12 = 6 + 2 x 3 growth. Ping 18/18.
  - Line A DEALT 52 = collision 36 + daemons 4 + 4 + 8.
  - DAEMON 12/turn = 16 minus the scrubber the Wipe will destroy. That is correct, but nothing on the bar says so.
- Census: real_choice 41 %, two-turn share 50 %, lookahead +13 points, greedy wins 79 % (top edge of the target).

**Waves.**
- What works: it is the most "wheel" of the three (tower core, terraces, rotation chevrons). The rim-lane strip (now / +1 / +2 / +3), the hover path and the f3 "what happened" log are honest tools, and the log adds up (35 = 8 + 14 + 11 + 2).
- Biggest flaw: what you see is not what lands. Four rings each turn by their own rotation, units grow, and the Adjuster moves on an orbit. A player must run the simulation in their head or hover each unit. The plate needs a permanent 13-entry legend to be read at all, and the lower-left cluster of labels (1|14, 2|24, 3|38, 6, 7, 9) overlaps.
- Number check, PASS with notes:
  - Adjuster 24 - Strike 8 = 16, then - BURST 14 = 2.
  - HP 51 -> 48 = Worm 14 - rider 5 - 6 absorbed.
  - 3|38 Payload = 26 + 3 x 4.
  - Note: the preview prints line A "trace 1", but the resolve prints "trace 1 -> 0" (the fade is not in the preview).
  - Note: after resolve the header still shows HP 51 and Adjuster 16/24, while the log ends at 48 and 2. The low-fi f3 has the same problem.
- Census: real_choice 44 %, two-turn share 25 % (target missed), lookahead +10 points. Two cards are dead: Pull 1 %, Scramble 5 %. Mean fight is 5.8 turns, with 45 % of fights inside the 6-10 target.

## 3. Cold N notes
Written first, before any worded plate: `D:/rc_tmp/combat_critic/critic_pl1/cold_N_notes.md`.
- Tower cold 6: base, threats, countdown, boss and energy all read. Which slice each packet hits, and how my damage reaches the boss, do not.
- Lanes cold 7: easiest of the three, but it shows no magnitudes.
- Waves cold 4: the arena reads. When things land and what they hit do not.

## 4. Information parity (plate vs low-fi frame)
**Tower** (p1 vs f1, p2 vs f2, p3 vs f3)
- Dropped or harder to read:
  - The packet HP bar under each packet: a clear red bar in f1, a small dark sliver in p1.
  - Port numbers 2/4/8/10/12 are about 10 px on the rim.
  - The two packets at port 12 overlap in perspective.
  - In p3 the shield bar at 1/10, with the tick at its old value, is nearly invisible (clear in f3).
  - The landing aim ticks read weaker than f1's red arrowheads.
- Clearer on the plate:
  - The physical port gates on the rim.
  - Lobbed yellow beams separate the two BURST hits and the x2.
  - The Shove cursor and dashed arrow in p2 (not in f2).
  - "STOPPED" labels and the +2 growth on the landed packets in p3.
  - p3 shows 4 RAM pips, which is correct; f3 draws 3, a low-fi bug.

**Lanes** (p1/p2/p3 vs f1/f2/f3)
- Dropped or harder to read:
  - The Payload's double growth arrow became a single chevron.
  - In perspective the Adjuster straddles the lane 1/2 boundary; f1 places it plainly in lane 2. This matters because a daemon in an empty lane hits it.
  - Lane labels are tiny.
  - Line B's Firewall hit-vs-HP red bar is small in p2.
  - The FIREWALL bar value "12" is unreadable (also in f2).
- Clearer on the plate: the rig wall with the sums set into it; daemon size shows 4/turn vs 8/turn; the 3D firewall slabs; the -18 arrow along the lane in p3.
- Missing from both: the collision and kill lines in the event log.

**Waves** (p1/p2/p2b/p3 vs viewdev/spin f1/f2/f6/f3)
- Dropped or harder to read:
  - The "+1 10" and "now" Adjuster-orbit labels at the bottom are nearly invisible in p1 and p3 (present in p2).
  - The +3 / +2 ring tags on the left rim are lost in p1.
  - Per-ring blue vs yellow chevron color collapses to one tint.
  - The ">14" marker loses its ">".
  - p2b: the hovered unit has no ring, and the tooltip reads "24 on BURST in 2:" with "lands" clipped. In f6 it reads "lands in 2: 24 on BURST".
  - The "-3 HP" label is hidden behind a unit in p3.
  - Foreshortening (~12 %) makes the lower-left label pile-up worse.
- Clearer on the plate: the 3D core sectors with the broken X and the jam lock; unit silhouettes read as objects; the p3 log with icon rows.

### Side-by-side sheets
Each sheet puts our plate 1 next to the closest reference, with the source URL captioned on the sheet.
- `D:/rc_tmp/combat_critic/critic_pl1/sbs_tower.png`: tower p1 vs Into the Breach itb_1 (https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/590380/ss_6113590509c195f98fa64cd738df534762e0c358.1920x1080.jpg). ITB shows threat as hatched tiles with about 10 numbers on screen. Tower uses the same "intent on the board" idea but with about 6x the numbers, and its side lists repeat what the ring already shows.
- `D:/rc_tmp/combat_critic/critic_pl1/sbs_lanes.png`: lanes p1 vs Monster Train mt_1 (https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/1102190/ss_edce778e9006c559cc347542ba2a61ed1461c945.1920x1080.jpg). Same grammar: two numbers per unit, floors read left to right, hand on the bottom edge. Lanes is as legible and less decorated.
- `D:/rc_tmp/combat_critic/critic_pl1/sbs_waves.png`: waves p1 vs ITB itb_1 and Balatro balatro_1 (https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2379780/96208723dbedef49d71bf1b0a74aee1689018c50/ss_96208723dbedef49d71bf1b0a74aee1689018c50.1920x1080.jpg). Neither reference needs a legend. Balatro shows one equation (40 x 2); Waves shows about 30 tags on one wheel.
- `D:/rc_tmp/combat_critic/critic_pl1/sbs_sts.png`: tower p1_nowords vs Slay the Spire sts_2 (https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/646570/ss_01aa3e7759e457bfbf2422f31c325d7b3ba8a6eb.1920x1080.jpg). StS shows one intent per enemy and two bars. Tower's no-words pips and bars come close to that.
- All reference files are in `D:/rc_tmp/combat_critic/critic_pl1/refs/`: 24 Steam store 1920x1080 screenshots of ITB, StS, Balatro and Monster Train, with URLs in `refs/SOURCES.txt`. They are copied from the project's existing Steam-store set (`D:/rc_tmp/combat_critic/refs/`), not freshly downloaded.

## 5. Changes
**Tower**
- Plate changes (W / P / N / S):
  1. Draw a short red arrow from each packet landing this turn into the exact slice it will hit, with the result chip (STOP or -N to you) on that slice. The player then never has to work out port, facing and step in their head.
  2. Cut the side "hits" lists down to icons, since they repeat the ring. Make the port numbers on the gates 2x larger, and fan out packets stacked on the same port.
  3. Make the packet HP bar readable (2x height, white outline). In p3, show the shield wear as a large remaining number instead of a 1-px tick.
- Rules changes (D / C):
  1. Raise the value of planning two turns ahead. For example, Lock holds the facing for 2 turns at 2 RAM, or the printed step varies (+1 / +2, shown 3 turns deep), aiming to lift the two-turn share above 35 %.
  2. Make a slice breaking a big, campaign-visible event: the broken slice's ability is lost until repaired, and its repair price shows on the map's camp. Then C is felt during the fight, not only read in a log.

**Lanes**
- Plate changes:
  1. Put the collision and kill lines in the event log so the total adds up.
  2. Seat the Adjuster wholly inside lane 2 and draw which empty lanes' daemons can reach it.
  3. Label the DAEMON bar "after Wipe" and show the daemon that will be wiped as a ghost on the board.
- Rules changes:
  1. Add something that carries over: firewall or daemon losses persist as rig damage, or a Trace/Heat meter fed by LOUD cards (Purge, Reroute).
  2. Raise the HP actually taken from 7 % to at least 12 % per turn, for example by letting Payout pierce one Firewall, so C is felt.

**Waves**
- Plate changes:
  1. Replace the four stacks of ring tags with one "lands here" band per sector on the rim (now / next, as dot counts), and fade the outer rings.
  2. Fix the p2b tooltip ("lands in 2: 24 on BURST"), ring the hovered unit, and restore the +1 / now orbit labels.
  3. Spread out the lower-left unit cluster with leader lines, restore the per-ring chevron colors, and update the header HP and Adjuster values at resolve.
- Rules changes:
  1. Cut to 3 rings, or give all rings one shared rotation, so the landing can be predicted without hovering.
  2. Fix the dead cards (Pull 1 %, Scramble 5 %) and lengthen fights (now 5.8 turns), so the Adjuster's 2-of-3-turn window rewards two-turn plays (now a 25 % share).

## 6. Ceiling (unlimited polish)
- **Tower ~39/50** (W8 P8 N7 D8 C8).
  - P is capped by a hidden turret targeting rule ("nearest within one port, earliest arrival, own port first").
  - N is capped by about 7 packets x 3 values each.
  - D is capped by the census (two-turn share 34 %, decided_before_act 1 %); it rises only with rules change 1.
- **Lanes ~36/50** (W9 P8 N8 D7 C4 without new rules).
  - C stays at about 4-5 because nothing carries and little damage lands.
  - D is capped because greedy play already wins 79 %.
  - Fit and Novelty stay low: a known genre, with no wheel.
- **Waves ~32/50** (W7 P7 N5 D7 C6).
  - N is capped by the structure itself: what lands is not what you see. Four independent rotations need a hover or a legend whatever the art does.
  - P is capped because certainty needs a hover per unit.

## 7. Unverified
- The low-fi selftests (`sim.py --selftest`) were not re-run; I did not run any concept code. "Preview == result" is taken from census.md and the selftest claims.
- Lanes scores (line A 51.8, line B) were not recomputed. The tower turret's target in p2 line B (the KILL) was not traced step by step.
- The tower README says the Adjuster was tuned at 120 HP, while rules.md and the plates use 117. I used rules.md (117); which value is current is unverified.
- The Waves header "landing 28" (sum of the next landing) was not recomputed.
- Frames f4 and f5 were not reviewed. Plates are static, so no timing or motion was judged.
- The reference screenshots were copied from the existing project Steam set rather than freshly fetched. The URLs are listed, but I did not re-download them to check they are still live.
