# Combat round D4: 2 entries (and Packet Lanes as the reference)

Designer, 2026-10-27: "One more round with D4 and a pass at E to fix its shortcomings. E just seems to have the
higher design space and growth, so I want to give it another round. When those come back, we can look into doing a
main game integration for the top options to see how they each score in real game."

One fresh critic scores both entries side by side with **D2_C Packet Lanes (36)** and the current game, so critic noise
(about ±2 between critics) drops out of the comparison. Same common fight, census, frames, selftest and targets as
D3 (`D3_CONCEPTS.md`), plus:
- **Lookahead-2 wins 80-88 %** (not 99 %): the fight must stay hard for a good planner; greedy 55-75 %.
- **The best line uses a wave-bending card on 35-65 % of turns** (where the entry has them): neither lever dominates.
- Plans capped on at most 5 % of turns (prune equivalent plans).
- The f3 log reports every change the sim makes (slice HP, wall HP, Adjuster HP); a frame check asserts the log and
  the drawn bars agree (D3 critics found two mismatches).

## H1. Code-base Tower (critic's pick: D3_C + D3_D's Lock + D3_A's Trace)
- D3_C's clockwork tower: 6 ports, a per-operative code base (`codebase.md`), waves printed 3 turns ahead, the tower
  turns a printed step each turn, cards turn it further.
- **Lock** (from D3_D): the tower skips its printed step next turn (hold a facing for a planned wave).
- **Packets grow**: a packet that is stalled or survives a turn gains +2 (printed on it), so waiting costs.
- **Trace** (from D3_A): LOUD cards (Overclock, Pull, Burst-boost) add Trace; at 8 the core locks down (a big hit);
  the final Trace becomes campaign Heat.
- **Code-base cost on the preview**: each line shows "−N slice HP (repair X)" and the score counts lost slice HP, so
  breaking a slice for damage is a visible trade.
- Threat: non-shield absorb 2 → 1 (or Claim 13 → 14) so HP taken is at least 12 % per enemy turn.

## E2. Shifting Waves, second pass (designer's pick for design space)
Keep E's core: the tower never turns on its own; concentric wave rings, 3 visible, each moving inward and turning by
its own printed amount; wave-bending cards versus tower-turning cards. Fix what the D3 critic and builder found:
- **Readability (N 4):** only rotation as ring motion (drop "shuffle"); one arrow per ring with its step number; at the
  tower rim, a **landing preview** per sector for each of the next 2 turns (small pips: "what hits this slice
  next turn / the turn after"). At most 4 unit types, each a distinct silhouette (packet, worm, jammer, payload).
- **Threat (6 % HP taken):** bigger slices (no ×0.3 scaling) and bigger units, so HP taken reaches 12 % with greedy
  55-75 %; **unhandled units grow** +2 per ring they travel without being hit (printed).
- **Wave cards near-dominant (88 %):** wave cards cost more or are LOUD (Trace, as in H1) and the cheap tower turns
  (Nudge, Spin) get a rider (Brace: the facing slice takes −2 this turn) so both levers compete; drop Reverse (dead);
  target wave-card use 35-65 %.
- **Adjuster:** it stays in the outer ring and moves in on a printed cycle, so it is in BURST range a predictable
  2 of every 3 turns; show its next-in-range turn.
- **Code-base cost on the preview** as in H1; slice damage carries past the fight.
- **Plan cap:** prune equivalent plans (10.6 % capped in D3).
- Fix the f3 log (it reported "slice −1" for a broken 4-HP shield and missed the Firewall's damage).

## Build delivers
As D3, under `D:/rc_tmp/combat_concepts/D4_<H1|E2>/` (with `codebase.md`, `wavestat.json` for E2 and H1).
