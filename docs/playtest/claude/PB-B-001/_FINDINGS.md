# Playtest findings: PB-B-001 · build 085cfb10fa8e589d1082a17c188352676a747971 · 2026-12-11

> Synthesised from 5 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **All 5 testers lost the campaign in 7–13 minutes.** None reached a raid, a shop, a TERMINAL, the rack or a card reward. Furthest progress was T1 with 0 sites claimed.
- **The forecast was unreadable for 5 of 5 testers.** They could not tell which wedge each threat hits, and the stacked digits and LOSE marks were opaque. This is the dominant blocker to every decision in a fight.
- **No defeat was ever explained (5/5).** Two testers lost while still showing HP: ferrite reported hp_lost=0 at 11/15, and kilo_echo saw 11/15 on the defeat overlay.
- **Every pre-entry choice was blind (5/5).** Street rooms 11/12/13 and the T1 sites give no preview.
- **After the first loss, the HQ offered nothing actionable (4/5).** Testers had 0 credits, no visible way to earn credits and no visible way to recruit.
- **All difficulty signals are tester skill-limited.** No report shows a tester playing the preview's best line.

| Metric | This batch | Previous (none) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 2 / 2 / 1 / 0 | n/a |
| Furthest progress | T1, 0 street runs completed, 0 raids (patchwork's summary says netruns_completed 1, but the body shows none completed) | n/a |
| Avg enjoyment (1–10) | 3.2 | n/a |
| Avg RNG fairness (1 fair – 5 cheated) | 3.4 | n/a |
| Bugs reported (deduplicated) | 5 (19 raw) | n/a |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | city | The street view shows no room nodes. Kilo_echo saw dark slabs blocking the scene. Softcrash saw purple blocks or the city map, with only bare "fight" options. Ferrite also saw no clear interactable. | kilo_echo, softcrash (+ferrite) | Enter the street after the guided fight (kilo_echo 3.2m; softcrash 3.1m, 5.7m). | kilo_echo §7#1 0014; softcrash §7#2 0007, 0026; ferrite §4 | confirmed |
| B2 | P2 | combat | SEND IT was missing from the move list while it was on screen. It was refused as "no such move" on guided-fight turns 2–4, then offered again. | ferrite | Replay actions.log to 2.1m–2.9m (guided fight turns 2–4). | ferrite §4, §7#1; 0010, 0012–0014 | single |
| B3 | P2 | screens | The campaign-lost screen is headed "THREAT NEUTRALIZED" in green, which reads as a win. | ferrite | Lose the last operative (6.6m). | ferrite §7#3; 0038 | single |
| B4 | P2 | rules | Credits disagree: the top bar shows 0, while the Workshop shows "20 Credits". | ferrite | Open the HQ workshop after the first loss (4.7m). | ferrite §7#4; 0028 | single |
| B5 | P2 | screens | The pause menu shows two seeds: "SEED 2" in the header and "3" in the field. | softcrash | Open pause (5.4m). | softcrash §1, §7#5; 0024 | single |

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | The forecast is unreadable. Testers could not tell which wedge a LOSE value hits, the digits stack on top of each other (8/2/4/3), and the legend is tiny and low contrast. | 5/5 | Every fight; never resolved. | ferrite §2, §4; kilo_echo §2; neon_moth §2; patchwork §7 0023; softcrash §5 0013, 0016, 0051 | Add a per-wedge breakdown, remove overlapping digits, and use a readable legend. |
| C2 | combat | The cause of a defeat is never shown. Fights were lost with HP left (ferrite hp_lost=0; kilo_echo 11/15), the crew drop from 6 to 1 went unexplained, and the defeat banner hides the wheel. | 5/5 | Never resolved. | ferrite §7#2 0025, 0037; kilo_echo §7#3 0023; neon_moth §4; patchwork §3; softcrash §7#4 0021, 0053, 0022 | Add a defeat breakdown showing what hit which wedge and why crew was lost. Also verify that the loss condition matches what the game teaches. |
| C3 | city | Street rooms and T1 sites have no preview. Dispatch only says "Hover a site.", and only T3 sites carry labels. | 5/5 | Testers picked blind. | all §3; neon_moth §7#3 0049; patchwork 0015 | Label room and site contents, rewards and difficulty. |
| C4 | screens | After a loss the HQ offers nothing actionable. Testers had 0 credits, prices showed in red, and nothing explained how to earn credits or recruit. The dossier's "???" entry is unexplained. | 4/5 (ferrite, kilo_echo, neon_moth, patchwork) | Testers went back to the map. | ferrite §3; neon_moth §7#2 0033; patchwork §7 0030 | Give the HQ a primary action and a hint on where credits come from and how recruiting works. |
| C5 | screens | HUD terms are confusing. "Operative 15/15" next to "Crew 1/6" was misread, and the "HQ 20/20" and lone "LUX"/"TALLOW" labels are unexplained. | 3/5 (ferrite, kilo_echo, neon_moth) | Never resolved. | neon_moth §7#4 0058; ferrite §4; kilo_echo §4 | Label and explain each HUD term. |
| C6 | combat | Several terms are never explained: the wedge numbers, JAMMED, the speaker-x and virus badges, Demo, Bulwark Plate, DMG/SHOTS/REACH, and the "wedges 12:0" result. | 3/5 (ferrite, neon_moth, softcrash) | Never resolved. | ferrite §2; neon_moth §2, §7 9.3m; softcrash §2 0016 | Add in-context glossary tooltips in the move or detail text. |
| C7 | combat | Guidance stops after the guided fight, and "your ATTACK wedge" was ambiguous because several wedges showed swords. | 3/5 (ferrite, neon_moth, patchwork) | Testers guessed through later fights. | ferrite §4; neon_moth §2; patchwork §6 | Extend callouts into the first real fight and mark the player's own wedge. |
| C8 | rules | It is unclear whether HP regenerates between runs. The HUD showed 15/15 after a fight that ended at 5/15. | 2/5 (kilo_echo, softcrash) | Softcrash re-ran at 11/15 and lost. | kilo_echo §7#2 0014; softcrash §7 5.6m | State HP carry-over and healing explicitly. |
| C9 | screens | Text overlaps in two places. On the start pick, the Trash Filter text and the implant sticky notes overlap. In the workshop, "NEED 4 CREDITS" covers the price and prices cover the slot icons. A blurred start screen was also reported (polish). | 4/5 (kilo_echo, softcrash, ferrite, neon_moth) | Cosmetic. | kilo_echo 0004; softcrash 0003; ferrite 0028, 0002; neon_moth 0032 | Do a layout pass on the start-pick and workshop cards. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Tester skill-limited.** Testers won 4 of 15 fights, and every win was a guided fight; softcrash skipped the guided fight and won 0 of 2. Avg HP lost per fight was 0.0–9.0. No report shows the best line being played. The underlying cause is C1/C2: testers could not read the forecast or the loss reason. | all 5 | FIGHT table; all §2 | Should the preview surface the best line, for example by highlighting the greedy line from waves_bot.gd? Options: (a) a hint toggle, (b) highlighting only in early fights, (c) none. |
| D2 | **Tester skill-limited.** All 5 testers rated both the run and the campaign "too short", but every session was cut short by losses. | all 5 | Batch stats | Re-ask after C1/C2 ship. Is length judged only on runs that reach a raid? |
| D3 | A loss leaves the player with 0 credits and +13 Heat, which felt like an inescapable spiral. | ferrite, neon_moth, patchwork | ferrite §3; neon_moth §3 | Is the post-loss state meant to be recoverable? Options: (a) a credit floor after a loss, (b) a free recruit, (c) keep as is. |
| D4 | The "Called overpowered" list in the stats comes from op_picks, the operatives each tester chose. Every report says no overpowered picks were seen. | all | Reports §2 vs batch stats | No balance signal here. Should the aggregate stop labelling picks as "overpowered"? |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | VICTORY / DEFEAT stamps | landed (kilo_echo, neon_moth) | none in batch | The defeat banner covers the wheel (C2). No motion judgements were run this batch. |

## 6. What worked (keep)

- **Guided first fight.** The callouts and the VICTORY stamp landed (ferrite, kilo_echo, neon_moth, patchwork).
- **Extraction slip.** It made the Heat gain, Safety Net use and safety of banked credits clear (kilo_echo, neon_moth, softcrash).
- **Heat bar and campaign-end stats.** Both read clearly (kilo_echo, softcrash), and the pause menu was the cleanest screen (softcrash).

## 7. Proposed actions

1. **Slice items:**
   - Bugs: B1 (P1), then B2, B3, B4, B5.
   - Clarity: C1, C2, C3, then C4, C9, C5, C6, C7, C8.
2. **Checkpoint items for the designer:**
   - D1: should the preview surface the best line? (hint toggle / early fights only / none)
   - D3: should a loss be recoverable? (credit floor / free recruit / keep)
   - D2: re-measure length after the C1/C2 fixes.
   - D4: fix the "overpowered" label in the aggregate.
3. **Next batch:**
   - Rerun the same five personas after C1–C3 to see whether testers get past T1 and reach raids, shops and rewards.
   - Add one motion tester.
   - Have one tester deliberately replay the guided fight's SEND IT sequence to confirm B2.