VERDICT: D2_C (Packet Lanes) and D2_D (Contested Bus) go forward. C has the deepest, most readable decisions and its numbers check out. D fits the game best and is the most novel, since every gate both attacks and defends and Trace carries into Heat. D2_A is close behind. D2_B has a preview-vs-result bug.

| Entry | W | P | N | D | C | /50 | Fit | Novelty |
|---|---|---|---|---|---|---|---|---|
| Anchor: current game | 5 | 8 | 5 | 6 | 5 | 29 | 7 | 6 |
| D2_A Charge and Release | 7 | 7 | 5 | 6 | 7 | 32 | 6 | 7 |
| D2_B Loaded Slots | 7 | 4 | 5 | 6* | 7 | 29 | 6 | 7 |
| D2_C Packet Lanes | 8 | 8 | 6 | 8 | 6 | 36 | 8 | 5 |
| D2_D Contested Bus | 7 | 6 | 4 | 7 | 8 | 32 | 9 | 8 |

\* B has no census (`census_run.log` is still 0 bytes and there is no `census.md`), so its D is unverified.

## Per entry

**Anchor (current game).** Works: the preview chips and the result card state the outcome exactly ("12 - BLOCK 3 = 9 -> HP 60->51"). Biggest flaw: the enemy wheel respins at random every turn, so you can't see what it will do next turn. Planning stays one turn deep: you align the needle now and that's it. N, scrambled: two wheels with icons and numbers. You can tell it's a duel; the plan doesn't read. Number check: 12 - 3 = 9, and 60 - 9 = 51. PASS.

**D2_A.** Works: you and the enemy follow one visible rule (each slice entered gains charge). The intent strip prints RELEASE turns, and choosing between holding and sending is a real tension. Lookahead wins 99 % against greedy's 64 %. Biggest flaw: real_choice is only 21 %, and the top plan beats the second by 30 % on 70 % of turns, so most turns have a clear answer. Threat runs at 33 % of max HP per enemy turn, which feels swingy. Cold N: "wheel vs wheel, before/after comparison". Charge squares and pips read; the meaning of "Redirect / Siphon" does not. Number check (turn 4, line A): OVER 10 x2 = 20, minus 8 enemy block = 12, and enemy 34 -> 22. Enemy: it passes slice 2 (HIT 10 x1) and lands on slice 3 (HIT 7 x charge 2 = 14), for 24 taken. PASS.

**D2_B.** Works: loaded cards stay on the wheel and gain charge. That makes persistent setup and deck thinning, the most deckbuilder-like idea of the four. Biggest flaw, a real bug: in `sim.py` `end_turn()`, the early `return` when the landing slot is Redacted also skips the passed-slot fires. f2 prints "enemy next: hit 10" (slot 2, passed). f3 then resolves "nothing fires, taken 0". So preview does not equal result, and Redact on the landing slot erases the whole enemy turn. That overvalues Redact in any census. Cold N: "slot cards into my wheel", the yellow dots read as "lands in N sweeps" only with the README. Number check: FAIL (preview hit 10, resolved 0).

**D2_C.** Works: each lane has a yellow incoming sum, packets print their countdown and hit, and the Adjuster's 4-step cycle and its target lanes are printed. Throttle + Reroute collisions are a real combo. It hits every D target: real_choice 41 %, two-turn share above 3 at 50 %, lookahead +13. Biggest flaw: actual HP taken is only 7 % of max per turn, because firewalls soak most of it, so consequences feel soft. The Adjuster went untouched in the sample turn (52 -> 52). Lane defense also has the least novelty: it reads like Plants vs. Zombies as a deckbuilder. Cold N: the best of the four ("lanes, enemies advance, my turrets and walls"). Number check (turn 3, line A): collision Ping 18 + Payload 18 = 36, plus daemons 4 + 4 + 8 = 16, gives dealt 52. Line B: a 12 HP firewall eats an 18 Ping with the overflow lost, so taken 0. PASS.

**D2_D.** Works: every gate is both damage (the signal path) and defense (it absorbs packets, then burns). Trace +1 per turn and per LOUD card, with lockdown at 8 and the final value becoming Heat, gives the campaign a real link. Line A vs line B is a real trade (Firewall for 2 less damage taken vs Cloak for -3 Trace). Biggest flaw: the signal math (SPLIT ceil, DELAY "previous store +2", empty -1, signals that add) is hard to predict without the receive numbers printed. N is weak. The census is a lower bound: the 5000-plan cap was hit on 41 % of turns, and two-turn gain is 20 % on only 71 turns. Cold N: "rows of circuitry with enemies on them". I couldn't tell which way anything flows. Number check (turn 3, line A): row 2 is 3, Firewall -1, plus SPLIT 2 = 4, AMP x2 = 8, for 8 at the core. Row 3: DELAY releases 3 + 2 = 5, -1, -1 = 3 -> 2. Total 10 = DEALT 10. Line B without the firewall gives 3 + 2 = 5 -> 10, + 2 = 12. PASS.

## Top 2 to take forward (3 changes each to reach 38+)

**D2_C Packet Lanes (36)**
1. Raise the real bite. Firewalls should overflow-carry, or Payout should pierce one firewall, so HP taken reaches at least 12-15 % of max per turn.
2. Make the Adjuster a target worth racing. A lane cleared this turn should give a "breach" bonus (for example, a daemon's damage doubles on the Adjuster), so you choose between defending and pushing.
3. Add something persistent across fights: Trace/Heat from D, or packets that get through filing debt. This lifts C and helps Novelty.

**D2_D Contested Bus (32)**
1. Simplify the signal grammar to 3 verbs (WIRE, AMP, FIREWALL, plus SPLIT as a rare card). Drop DELAY's "previous store" rule and keep the per-cell receive numbers always on screen. That gives P +2 and N +1.
2. Draw the flow direction: animate or arrow the signal left to right and the packets right to left, and color each row's projected core damage at the core edge, like C's yellow incoming boxes. That gives N +2 and W +1.
3. Fix the search cap and re-measure two-turn gain on all 200 fights. If it is still under 35 %, add a setup payoff that carries across turns (an AMP charges +1 per turn it survives).

## Hybrids

1. **C chassis + D's dual-use gates + Trace/Heat.** Keep C's lanes, countdown packets, per-lane incoming sums and the printed Adjuster cycle. Swap C's single-purpose daemons for D's rule that a program is both damage and a wall it can lose. Bring in D's Trace meter (LOUD programs, lockdown, final value = Heat). C's readability stays, D's consequence and fit come in, and the threat problem gets fixed, because burning your own damage hurts more than losing HP behind a firewall.
2. **C lanes fired by A's charge wheel.** The rig is A's needle wheel. Each slice is wired to a lane, and SEND IT fires the charged slice into its lane. The enemy Adjuster keeps A's printed charge-and-RELEASE rule. This keeps the game's spinning-wheel identity with C's spatial board, and A's hold-or-send tension adds turn-to-turn planning to C.

## unverified
- D2_B census: missing at the start and again at the end (log 0 bytes). Its D score and win rates are from the README only.
- D2_A's "hold: next turn Y" plate: not visible in the sample frame (it reads SENT).
- D2_D two-turn gain and lookahead numbers: the search was truncated on 41 % of turns.
- D2_C Adjuster wipe and Payout targeting over a whole fight: only one turn pair was inspected.

RECOMMENDATION: build Hybrid 1 (C's Packet Lanes, using D's dual-use gates and Trace->Heat) into the real game next, and fix D2_B's Redact early-return before reusing any of its census.
