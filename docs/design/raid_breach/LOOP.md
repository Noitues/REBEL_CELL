# Raid mock P: autonomous critic loop (designer 2026-12-18)

Designer: "I want you to implement, critic, and iterate on their feedback till [either] you stall 3 rounds in a row or hit
the target 8 score. You make a call on the choices, and take none of the out of the box ideas. We want [to] see how far we
can take this idea."

**Cycle:** spec in MOCKS.md -> build agent -> merge, check.js, browser check, artifact -> three fresh critics (TD,
deckbuilder, autobattler) -> CRITICS_Pn.md with the calls made -> next spec. No designer questions in between.

**Score** = mean of the three critics' fun scores. **Stop** when the mean reaches 8.0, or after 3 rounds in a row that do
not beat the best mean so far. Then report.

**Limits:** earlier designer rulings stay (raids never won; every effect adds, multiplies or adds an effect; the corp never
reads the build; held morale very low; signs not a side panel of tuning; 2 relocations; BURN_MIN 0.5, depth cuts 6 / 9%;
LOCKDOWN the hard commander; Terror the pure attacker; no predictive indicators). Critics' out-of-the-box ideas are
recorded, never built. The critic brief never tells critics the target, the history or that a loop is running.

| round | fun c1 / c2 / c3 | mean | best so far | stalls |
|---|---|---|---|---|
| 12b (baseline) | 6 / 5.5 / 6 | 5.83 | 5.83 | 0 |
| 13 | 6.5 / 7 / 6 | 6.5 | 6.5 | 0 |
| 14 | 7 / 6.5 / 6.5 | 6.67 | 6.67 | 0 |
| 15 | 7 / 7.5 / 7 | 7.17 | 7.17 | 0 |
| 16 | 7 / 6.5 / 7 | 6.83 | 7.17 | 1 |
| 17 | 6.5 / 7 / 7.5 | 7.0 | 7.17 | 2 |
| 18 | 8 / 6.5 / 6.5 | 7.0 | 7.17 | 3: loop ends |
