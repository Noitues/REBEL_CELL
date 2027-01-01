VERDICT: The combat screen is a readable spin puzzle: it previews honestly but explains little, and full preview makes most turns a lookup. 27/50 (W6 P6 N6 D4 C5).

Evidence: D:/rc_tmp/combat_critic/base_scr (scrambled, read first; notes in critic_b0/n_notes.md), D:/rc_tmp/combat_critic/base, D:/rc_tmp/combat_critic/story 06-12. Rules: GDD 2, 6, 9.2; content/classes/breaker.tres, content/hub_cores/breaker_core.tres, content/enemies/billing_daemon.tres; DECISIONS 2026-10-18 (W1 N9) checked with grep.

## Scores

| Axis | Score | Reason (frame / rule) |
|---|---|---|
| W what/why/when | 6 | **What:** the pointer badge, the tier tag (PERFECT/GOOD/WEAK) and the hover ghost ("1 LANDS HERE", landing on 7 in combat_hover) make what each wheel will do clear. **When:** one SEND IT, everything resolves at once, which is clear. **Why:** this is weak. The multipliers that turn the slice number into the result are not on the wheel: WEAK x0.5 (start: slice 5 becomes GUARD +3), the Breaker Perfect retrigger (after: slice 6 becomes HP -12), the inner ring x2 (ring_busy: 5 WEAK becomes GUARD +5) and the Billing Daemon RAM drain (start: RAM -2 with no visible source). |
| P predictability | 6 | The chips agree with the outcomes wherever I could check. combat_start predicts 12 - 3 = 9 and combat_after shows "-9 HP · 3 BLOCKED". In combat_refused, 6 PERFECT x2 = 12 matches 42→30. In story 09, 12 - 5 = 7 matches HP -7. Three things cost points: the player has to trust a chip whose number disagrees with the slice; the RAM cause is mislabelled (see P1); and there are two text/tag collisions. |
| N no-words | 6 | In the scrambled frames, the two wheels read well: icon plus number per slice, a pointer, my wheel against theirs. So do the ghost landing, the yellow aim scribble, the refusal banner and the victory/defeat stamps. The 5-6-chip forecast row (base_scr combat_start, clutter) does not read: only colour separates "loss", "blocked", "guard" and "RAM". The 1/0 NULL glyph reads as a score or ratio. The cw/ccw arrows on the cards are hard to tell apart; only the number reads. |
| D decision depth | 4 | The hand is mostly "spin N clockwise" (3x Jolt 3, Brute Spin 6, Fine Tune ±2, plus a free nudge; combat_start, story 11). With exact preview on hover, each turn becomes "hover until the chip is best". The usual best is enemy on NULL and me on OVERFLOW/PERFECT. Three of the six slices on each wheel are the same SHIM value, so many lines tie. Good and Perfect are both 1.0x (GDD 2.4), so precision matters only at WEAK or for the class hook. |
| C consequences | 5 | The HP deltas are small and honest. The "LAST TURN: -9 HP · 3 BLOCKED · +3 BLOCK · RAM +2" line is the right idea but it is 9 px and grey (combat_after). The win/loss stamps land (FIGHT WON/DELETED, OURS NOW). Weight is lost elsewhere: block expires and every wheel respins each turn (GDD 2.2), so a turn leaves only HP and RAM behind; and the T4 boss has 1638 HP against hits of 6-12 (clutter, boss_p2/p3), so the numbers stop meaning anything. |
| **Total** | **27/50** | |
| S spectacle | 5 | combat_resolving has a binary-digit stream and a block arc, and nothing else; the turn's result has no impact beat. The helix boss backdrop is the one striking image. |
| V visuals vs AAA | 7 | The wheels are strong (inked, coloured by owner) and the city backdrop is rich. The UI chips are flat and crowded and sit beside painterly wheels. |
| Fit | 7 | Terminal vocabulary (SEND IT, turn_resolve.exe, BILLING DAEMON invoices you in RAM) fits a cyberpunk deckbuilder; the wheel-as-ICE metaphor holds. |

## P1 (wrong or confusing info, disagreeing numbers, bugs)
- P1 legend RAM line, wrong cause: the legend says "SEND IT itself changes your RAM ... (a CORRUPTED slice bites RAM)" (scripts/ui/kit/combat_legend.gd:62). The bite was retired on 2026-10-18 (W1 N9). In every T1 frame the real cause of "RAM -2 AT SEND IT" is the Billing Daemon drain (an OVERFLOW drains 2, a SHIM drains 1; billing_daemon.tres). combat_start shows RAM -2 with no source on screen.
- P1 the shown slice value disagrees with the result, with no visible multiplier (four frames):
  - combat_start: the pointer badge and slice say 5, but the chip says GUARD +3 (WEAK x0.5).
  - combat_after: slice 6 PERFECT, but HP -12 (Breaker retrigger).
  - combat_ring_busy: slice 5 WEAK, but GUARD +5 (inner x2, undrawn).
  - combat_boss_p2: slice 6 GOOD, but HP -12. I found no visible cause for this one (unverified).
- P1 combat_resolving: the "PERF" and "WEAK" tags stack over each other on my pointer. Two contradictory tiers are shown at the same moment.
- P1 combat_refused: the RAM header text runs into itself ("(-2 AT SEND IT)NEED 4 · HAVE 2"), and the refusal toast covers the RAM chip and the enemy RESIST chip.
- P1 combat_hover / combat_aiming: the RAM header says "-2 THIS PLAY" while the chip says "RAM -1". Both are correct (1 for the card + 1 for the drain), but two RAM numbers in one frame disagree with no split shown.
- P1 combat_boss_p2: "HP 1004→992" has a stray superscript "6" fused onto 992 ("9926"), and the -12 chip overlaps it.
- P1 GDD 2.9 CORRUPTED (3 self-damage, -1 RAM) disagrees with the legend (RAM costs double, no damage). The legend matches DECISIONS 2026-10-18, so the GDD is stale (doc drift).
- P1 combat_boss_p2 vs combat_boss_p3: the phase change is invisible. The only difference is HP 1004 against 431; same pointers, same slices.

## P2 (readability and layout, ranked)
1. The forecast chip row is the preview (GDD 9.2) but it is 5-7 chips of similar weight in one line under each wheel (clutter: two rows plus "DRONE / LETHAL"). Put the final HP delta first and large; fold the rest into the breakdown.
2. The "LAST TURN" line and the "12 - 3 = 9" formula are the best explanation on the screen, but they are tiny and grey (combat_after). Promote them.
3. The inner ring is invisible on the default frames. It only shows in ring_busy (thin inner icons plus pink rotate buttons labelled OUTER), yet it changes outcomes.
4. The legend lists text codes (SHIM/OVFL/BLCK), but the wheels show icons (sword/burst/wall). The legend never shows the icon for any slice.
5. The 1/0 NULL glyph reads as a fraction.
6. The enemy rotate buttons have no key labels; the player's have Q/E.
7. The card arrows only differ by a small cw/ccw curl. Mirror Flip and spin look alike at hand size.
8. Firmware/satellite chips in clutter (numbered circles orbiting the wheel) crowd the rim and the HP text ("1638/1638" under the chips).

## Barriers (rules, not UI)
- **B1, full preview plus small reach = solved turns (caps D).** Every outcome is shown on hover, and the hand's spin values (3/3/6/±2 plus the free nudge) reach most of the 30 ticks. So the best line is almost always findable by scanning, and it is usually the same goal: enemy on NULL, me on OVERFLOW or PERFECT.
  - Lever: shrink the reach (fewer, larger slices, or spin values coprime with 5 so that landings cost tiers), or make resolution order matter (sequential pointers, where my result changes their slice before it resolves).
  - Sim: over N seeded start states × hands, enumerate all legal lines within RAM. Measure the share of turns where one line strictly dominates, the number of Pareto-optimal lines per turn, and the gap between the best and second-best lines.
- **B2, Good = Perfect output (caps D).** Precision only matters at ±2 (WEAK) or through class hooks, so aiming for the centre is rarely a choice.
  - Lever: tiers of 1.5 / 1.0 / 0.5, or a Perfect bonus for every class.
  - Sim: the share of optimal lines that change when Perfect pays more.
- **B3, start-of-turn respin of every wheel plus block expiring (caps C and D).** Nothing about the wheel state carries over, so this turn's positioning cannot set up the next one.
  - Lever: respin only the enemy wheel, or keep the player's rotation (Freeze/Anchor becomes the default and Respin a choice). Shield carry-over already exists, so lean on it.
  - Sim: compare win rate and mean turns with carry-over on and off. Measure the "setup value": the EV difference between the greedy line and the best two-turn line.
- **B4, three identical SHIM slices per wheel (caps D).** Many landings are equivalent, so rotation choices collapse into ties.
  - Lever: distinct values or types per slice (a gradient around the wheel), so that neighbours differ.
  - Sim: the mean number of distinct outcomes reachable per turn.
- **B5, simultaneous resolution, defence first (GDD 2.2; caps P "why" and D).** The order is fixed and hidden, so no decision depends on it.
  - Lever: an explicit order (e.g. by pointer tick, or player first) that the player can manipulate.
  - Sim: how often the optimal line changes under an alternative order.
- **B6, boss HP scale (caps C).** 1638 HP at T4 (400 × 1.6^3, tests/integration/test_m3_answers.gd:121) against wheel values of 6-24 means 70+ hits. Unverified whether deck scaling closes the gap.
  - Sim: turns-to-kill distribution per tier with the expected deck at that tier.

## Top 5 changes
1. Draw the multiplier on the pointer badge: "5 ×0.5 → 3", "6 ×2 PERF", plus the drain icon on the enemy slice that costs RAM. Raises W +2, P +1.
2. Fix the P1 text bugs: stacked tier tags, the RAM header collision, the 9926 overlap, and the stale legend RAM line. Raises P +1.
3. Rule lever B1+B2, measured first in a headless sim: a Perfect premium (1.5x) and fewer far-reach spin cards, so the best line is not always reachable. Raises D +2.
4. Make the turn's result an event: a big HP delta stamp on each wheel at resolve, and the "LAST TURN" line promoted to a readable size. Raises C +1, S +1.
5. Telegraph boss phases: pointer migration or flicker, a phase banner, and a slice change at the HP threshold (GDD 2.11). Raises C +1, W +0.5.

## Unverified
- The source of HP -12 from 6 GOOD in combat_boss_p2, and of HP -31 against me there (14 GOOD plus the syringe pointer).
- The breakdown tooltip on the final-damage chip (GDD 2.10). It is not in any frame, so whether it already explains the multipliers is unchecked.
- Whether the inner ring is equipped in the T1 frames. It is installed at Rank 1 per breaker.tres, but I saw no ring art outside ring_busy.
- The boss HP balance against deck growth.
- Motion and feel of the resolve; I had stills only.
