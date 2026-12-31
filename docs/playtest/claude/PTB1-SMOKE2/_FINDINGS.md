# Playtest findings: PTB1-SMOKE2 · build 65c489823f4c2c32ef46077873b52a536d924a4f · 2026-12-11

> Synthesised from 1 Claude playtest report, its screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- This is a smoke batch with one novice tester (quietcarrier, impatient-skimmer, pacing focus). Treat every finding as single-tester.
- Two campaigns were wiped in 10 minutes. The tester won 1 of 5 fights, and that one was the guided tutorial. No street run was completed, 0 sites were claimed and there were 0 raids. The tester was **skill-limited**: they say they never read the forecast and spammed the leftmost attack wedge.
- The dominant problem is clarity. The forecast is illegible at a glance. Nothing explains why a fight was lost or why Heat rose by 13. JAMMED is unexplained, and the street and map give no prompt.
- One possible rules bug: the Firebreak defeat banner appeared with the operative at 10 HP.
- No previous batch to compare against.

| Metric | This batch | Previous (none) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 1 / 0 / 0 / 0 | — |
| Furthest progress | Campaign 2, 2 street runs (both lost at Firebreak), Heat 26, 0/15 sites | — |
| Avg enjoyment (1–10) | 3.0 | — |
| Avg RNG fairness (1 fair – 5 cheated) | 2.0 | — |
| Bugs reported (deduplicated) | 2 in §2 (6 logged; 4 reclassified to §3) | — |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P2 | rules | Firebreak fight ends in DEFEAT while the operative shows 10 HP. The cause may be a real loss condition that is never shown to the player. | quietcarrier | Campaign 2, Firebreak fight, actions.log ≈8.1m. Replay the session's `act` lines up to the defeat. | §7 #1, §2, §6; 0041.png | single |
| B2 | P2 | screens | After the first start, the screen shows a blurred map with no UI, menu or prompt. | quietcarrier | First start of the session ("early" in actions.log). | §7 #5; 0002.png | single |

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | The forecast is unreadable at a glance. The legend text is dim, and "you gain" and "helps" use identical swatches. | 1 of 1 | 3.1m onward; never resolved | §2, §4, §7 confusion; top frustration | Give the forecast a distinct, high-contrast legend and state the per-wedge effects plainly. |
| C2 | rules | Nothing explains why a fight was lost or why Heat rose (+13 per lost fight). | 1 of 1 | 3.6m and 8.1m; never resolved | §3, §6, §7 confusion; 0017.png, 0042.png, 0041.png | Show the loss cause and the Heat breakdown on the defeat and extraction screens. |
| C3 | combat | JAMMED, "free losses" and "signature virus" are unexplained. Card costs are small and dim. The tutorial prompt "Play AMP on your ATTACK wedge" doesn't mark the wedge. | 1 of 1 | Whole session | §2; 0006.png | Add term tooltips or glossary text, highlight the tutorial target, and increase cost contrast. |
| C4 | city | The street and map show no avatar, objective or marked sites. Rooms 11/12/13 are unexplained, map labels (E3.T3) are unreadable, and the dispatch panel only says "Hover a site." | 1 of 1 | 2.0m onward; never resolved | §3, §4, §7 #6 and confusion; 0008.png, 0035.png | Show the current position, room contents and a next-step prompt. Make the dispatch text describe the site choice. |
| C5 | screens | The campaign-over screen reads "THREAT NEUTRALIZED / CASE CLOSED" on a loss. | 1 of 1 | 5.1m | §3, §7 #3; 0025.png | Use loss-specific wording. |
| C6 | combat | The HUD says TURN 4 while the wheel says 2 (polish). | 1 of 1 | 9.4m | §7 #2; 0049.png | Use one source for the turn count. |
| C7 | screens | A sticky note covers the implant name on operative select (polish). "Operative", "Crew", "Roster" and "5 SLOTS" overlap in meaning. | 1 of 1 | 1.3m | §4, §7 #4; 0003.png | Unclutter the implant label and settle on one set of terms. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | Lost 4 of 5 fights and both campaigns in about 10 min. **Tester skill-limited**: they never read the forecast, spammed Range/Amp/Overclock on the leftmost wedge, and made no deck choices. Nothing shows they played the preview's best line. What they failed to read or do is covered by C1–C3. | quietcarrier | FIGHT table (novice, 1/5 won, 2.4 avg HP lost); §2, §3 | Not a difficulty signal. Should the next batch include an intermediate or expert tester before difficulty is judged? |
| D2 | "Campaign too short" came only from repeated deaths (tester skill-limited). | quietcarrier | §3, §5 | No action until a tester completes a run. Re-ask once one has. |
| D3 | Heat +13 per lost fight felt unpredictable. This is mainly a clarity issue (C2). | quietcarrier | §3; 0017.png, 0042.png | Once the cause is shown on screen, should the Heat cost of a loss (a) stay as is, (b) be previewed before committing to a fight, or (c) be reviewed after more testers? |
| D4 | The stats list Ozzy and Lux as "overpowered", but the report says "Overpowered: none seen". The field looks like operative picks, not a balance call. | quietcarrier | Batch stats; §2; §8 op_picks | No balance signal. Should the summary field be relabelled so picks aren't read as overpowered calls? |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Victory and defeat banners over the wheel | too slow | none (report §4, §5) | The tester wanted to skip them. The defeat banner covers the wheel (0024.png). |
| M2 | Continue box after banners, extraction summary | friction | none (report §4, §5) | An extra confirm step plus a wall-of-text summary. |

## 6. What worked (keep)

- Guided Training Wheel fight: won in 3 turns with no damage (quietcarrier, §2, §6).
- The tester wanted to restart right away after the wipe (quietcarrier, §3).

## 7. Proposed actions

1. Slice items: B1, B2 first, then C1, C2, C3, C4, C5, C6, C7.
2. Checkpoint items for the designer:
   - D1: add a stronger tester to the next batch, yes or no?
   - D3: for the Heat cost of a loss, keep it, preview it before the fight, or defer the decision?
   - D4: relabel the op_picks summary field, yes or no?
3. Next batch: add at least one intermediate or expert tester so difficulty can be read. Keep a novice skimmer to confirm the fixes for C1, C2 and C4. Confirm B1 by having a tester reach Firebreak and check the loss condition against the on-screen HP.