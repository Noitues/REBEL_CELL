# Overnight 2026-10-28 → 29: game-v2 critic → fix loop

Branch `game-v2`, not pushed; main is untouched. Every call is logged in `docs/DECISIONS.md` under the 2026-10-29
entries.

## Scores (fresh full-game critic each round, ceiling 48)
| Round | Score | Main gaps it found | Review |
|---|---|---|---|
| v2_r1 | 34/60 | no retreat; stationing cost nothing; no combat tier axis; INFECTED counted three times (a Bloom cliff) | `REVIEW_V2_R1.md` |
| v2_r2 | 35/60 | the exit sat where deaths are not; Heat only goes up; INFECTED barely felt below T3; build hooks unmeasured | `REVIEW_V2_R2.md` |
| v2_r3 | 35/60 | Heat fills to 100 (estimate); raids mostly run on the clock; a lost Site is barely felt at T1-T2; mixed E11 and E12 numbers | `REVIEW_V2_R3.md` |

**The loop stopped on a flat score.** The top three changes in rounds 2 and 3 all need your rulings (Q1-Q4 below).
The text and numbers the loop could fix on its own are done.

## What changed in the design
- **Combat (E11 → E12):**
  - Run HP is 30 and carries over the netrun. Fights are 4 waves; REST heals 9.
  - **E12 adopted:**
    - In Router fights, Trigger fires ring +2 only.
    - At END TURN you set next turn's step (0 / +1 / +2).
    - Router climaxes are at most 3 wide.
    - Elite and Rack fights keep ring +1 reach.
  - **Why E12:** it gives the third printed turn value. Lookahead-3 beats lookahead-2 by +2.5 points (se 1.05,
    n 70); under E11 the gap was 0.
  - **What it costs:**
    - The gap is thin (seed blocks range from -0.3 to +6.7).
    - The okay-to-good gap at Routers shrinks from +4.0 to +1.5.
    - E11 comes back with one knob (`E_E12=off`).
- **Netrun:**
  - The Adjuster appears in every Elite, both Racks, and 1 Router in 3 (flagged on the map). Heat 50 and ICE 7 each
    raise that to 2 in 3.
  - **Jack out** is allowed after the layer-4 Rack and after layer 6, below 9 HP. The final Rack's lineup and a danger
    label are printed on the map.
  - Survival / clear under E11: good 92 / 83, okay 90 / 81, novice 36 / 9.
- **Tiers:**
  - T2-T4 levers (climax and wave density) give steps of ×1.31 / ×1.41 / ×1.36.
  - **B1:** a typical veteran's build closes those steps (2.87 / 2.88 / 2.89 pips against T1's 2.87).
  - The §6.1 chip sizing rule: about one +1-shot chip per tier step.
- **Campaign:**
  - **Stationing:** a stationed operative stays on post until the next raid. A clean defense gives +1 Rank; a TAKEN
    Site wounds them.
  - Rank = netruns completed.
  - DOSE is one object, and a Mainframe DOSE costs 60 Cycles.
  - The Bloom was retuned for Waves: INFECTED is capped at 2, and the start gap carries the tier.
  - Node upgrades now have effects.
  - Renames: retake → reclaim; DECOY → MIRROR; CACHE → BUFFER.

## Your questions (not applied; each reverses or reopens an earlier ruling)
- **Q1 Heat taxes raid skill:** a clean defense adds +5 Heat. Proposal: a clean defense lowers Heat instead, and Heat
  gained inside a raid never queues a raid. This touches the Tide rules you kept.
- **Q2 INFECTED as a Bug card in the combat deck (cap 2):** this reopens R-D.
  - Measured under E11 (B1): greedy T1 ×1.04 / ×1.11 HP per fight with 1 / 2 Bugs, survival 84 → 79 %.
  - At T3: ×1.22 / ×1.32, survival 61 → 44 %.
- **Q3 raid timing by Heat gained** (every R ≈ 15-20 Heat) instead of every 3 netruns. The raid pass owns this.
- **Q4 Heat fills to 100:** only the final Rack would add Rack Heat, and a major level would re-arm 10 below. M1 is
  measuring this.
- **Q5 one vocabulary:**
  - Rename the collisions: the unit Ring vs the rings, the Firewall card vs the Firewall Relay, Strike, JAM vs
    Jammer, SHIELD, ICE.
  - Merge the raid duplicates: DECAY with the unguarded fall, and REDEPLOY / DEPLOY / DIVERT into SHIFT.
- **Q6 tier feel for veterans:** a veteran now plays T2-T4 at T1's cost (greedy), or easier (lookahead-2). Should
  higher tiers still feel harder? The levers are chip strength and the tier table (GDD §13.13).
- **Final Rack Adjuster:** about 70 % of good and okay deaths still happen there. It is printed now; is the climax
  plus the Adjuster the boss you want, or should the Rack be lighter?

## M1 (landed about 06:25): one E12 source, and Heat measured
- **§2.10 under E12, with jack out:** good 88 / 75, okay 87 / 80, novice 33 / 8 (survival / clear). These replace the
  E11 figures quoted above.
- **Tier table under E12:**
  - Starting-deck steps are ×1.70 / ×1.69 / ×1.49.
  - The placeholder veteran now sits at ×1.3-1.6 of T1, with 78-81 % survival. So under E12 a veteran does feel each
    tier as harder, which bears on Q6. Tier levers are kept as they are.
- **Heat:** the average campaign reaches 100 at about run 14 (all campaigns), so the §11.4 target of a peak around
  85-90 is a measured miss.
  - With the Q1 + Q4 levers together, final Heat is 88 and 21 % of campaigns reach 100.
  - The fast path is fine: it ends at 84 and crosses 50 at run 6.
- Files: `docs/design/v2/netrun_m1/` (tables.md).

## Known misses
- The best tier cannot reach 0-3 % per fight.
- Good-player survival is 87-92 % (target near 100).
- Novice survival is 9 % without jack out (36 % with it).
- The GDD is ahead of the code; GDD §13.12 lists the port items.

## Commits (game-v2)
`6d1a1c72` E11 census · `53024eb1` round 1 fixes · `975020a3` Bloom retune · `915c5c56` N1 netrun census ·
`f1ecde7c` E12 candidate · `5558b979` round 2 fixes · `e5f941ee` jack out (N1b) · `df6e478e` E12 adopted ·
`d930ce1e` build hooks (B1) · `78ef305c` round 3 fixes + this report · plus the M1 fold.
