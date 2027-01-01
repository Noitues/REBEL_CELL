# Playtest findings — PB-V2-002 · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · 2026-10-30

> Synthesised from 6 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **Progress is up from PB-V2-001.** Three testers completed netruns: deadreckon 5, wrenchmouth 4 and static_fox 2.
  - The previous blocking bugs were not re-reported: the blank netrun grid (B1), cards not playing (B2) and the loot buttons (B3).
  - Everyone still stopped at Site T1.
  - saltlamp lost the campaign (home BREACHED). patchwork abandoned on a raid PLAN soft-lock. deadreckon abandoned looking for an end screen.
- **Navigation is now the main time sink.**
  - The route-map picker is the worst offender (4 testers). Number keys land on an Elite, and CONFIRM stays grey for 10–13 minutes.
  - Many single controls ignore clicks while the keyboard works (5 testers).
- **No tester understood the fight.**
  - Soak, "printed / next turn", SET NEXT and the step strip are never defined, and the codex has no entry for "soak" or "set next".
  - The end-turn preview often does not move when SET or cards change.
  - The motion tester confirms that card plays show almost no visible effect.
- **Every tester, including the expert, landed 0.00 Perfects per turn.** All deaths, HP attrition and "too hard" signals are tester skill-limited (§4).
- **Regression: no tester found a TUTORIAL entry on the title screen** (3 testers). The previous batch called the tutorial the thing that worked best.
- **Recurring from PB-V2-001:**
  - Route CONFIRM (was B4)
  - Raid PLAN lock clarity (was C8)
  - Heat clarity (was C3)
  - Clipping (was C4)
  - Quit dialog ignoring input (was B13)
  - 0-living state (was C10)

| Metric | This batch | Previous (PB-V2-001) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 2 / 2 / 1 / 1 | 2 / 2 / 0 / 0 |
| Furthest progress | Site T1. Up to 5 netruns completed (deadreckon), at most 3 raids survived (gridlock). saltlamp home BREACHED. | Site T1, 0 netruns completed, at most 3 raids survived |
| Avg enjoyment (1–10) | 3.2 | 2.8 |
| Avg RNG fairness (1 fair – 5 cheated) | 3.4 | 3.5 |
| Bugs reported (deduplicated) | 14 (67 raw) | 13 (45 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P2 | screens | Single controls ignore clicks or keys for a stretch. **Menus:** New campaign ignored ~8 clicks and Enter. JACK IN needed several clicks. CREW, ROUTE VIEW and the hire click were ignored. **Fights:** End Turn click ignored (Space worked). SET NEXT ignored mouse and Q. Number key + Enter played nothing. **Pause and quit:** Esc and gear ignored. Quit confirm ignored mouse and A/Enter for ~8 min (recurring PB-V2-001 B13). | deadreckon, wrenchmouth, static_fox, patchwork, saltlamp | **deadreckon:** 38.7–39.1m, 67.0m, 75.0–76.1m. **wrenchmouth:** 38.8m. **static_fox:** 37.3–39.8m, 71.0–72.9m, 76.1m, 106.8–110.9m. **patchwork:** 17.2m, 35.9m, 40.9m. **saltlamp:** 31.4m, 44.4m. | deadreckon §7#2 0346.png, #4 0633.png, #9 0648.png; wrenchmouth §7#3 0234.png; static_fox §7#3 0516.png, #9 0239.png, #15 0859.png, #18 0552.png; patchwork §7#2 0113.png; saltlamp §7#2 0323.png | unconfirmed-input (needs a human repeat) |
| B2 | P1 | city | **Route-map picking is unreliable.** Number keys select an Elite instead of the intended room, and Enter then starts the Elite. CONFIRM stays grey after a node is clicked ("pick a node first"). Enter on CONFIRM does nothing. Recurring PB-V2-001 B4. | deadreckon, static_fox, wrenchmouth, saltlamp | **deadreckon:** number keys gave Elite, 15.2–16.3m and 49.4m. **static_fox:** room-2 key left the selection on the Elite and Enter started the Elite fight (94.7–96.6m). The picker also looped ~10 min at large text (17.4–29.4m). **wrenchmouth:** CONFIRM greyed on Clinic Gate at 7.0m, 31m and 45–60m. **saltlamp:** Enter on CONFIRM at 13.3m and 29.4m. | deadreckon §7#3 0145.png; static_fox §7#2 0161.png, #4 0706.png; wrenchmouth §7#1 0306.png; saltlamp §7#1 0121, 0295 | **Wrong-room selection by key:** confirmed (deadreckon and static_fox agree). **Grey CONFIRM after click:** unconfirmed-input; clicks did work at times (wrenchmouth on Room 1, deadreckon on the lower-left room, saltlamp with the mouse). |
| B3 | P2 | rules | **HP and result readouts disagree within a fight.** Fight banner vs HUD HP. Soak rows vs end-turn text. Preview HP 0 then -14 with the same SET. LOST then WON in the same fight. Map HP shows 4 on the first frame instead of 14. | static_fox, wrenchmouth, saltlamp, patchwork | **static_fox:** 89.6m, 92.1m, 62.5m, 74.5m. **wrenchmouth:** 3.7m vs 5.5m. **saltlamp:** 13.7m. **patchwork:** LOST with CONTINUE at 39.3m, then the menu showed HP 60/60. | static_fox §7#6 0452.png, #7 0679.png, #8 0540.png; wrenchmouth §7#8 0032.png; saltlamp §7#6 0124; patchwork §7#4 0267.png | single per case (the steps differ) |
| B4 | P1 | screens | **No TUTORIAL entry is reachable from the title screen.** Only BREACH, OVERTHROW and MORE are shown. This is a regression from PB-V2-001, where the tutorial was praised. gridlock did capture a tutorial-text panel. | deadreckon, patchwork, static_fox | Open the title screen, then check MORE, Codex, Options and Slots (deadreckon 0.5m, patchwork 1.5–3.4m, static_fox 5.2–6.0m). | deadreckon §7#1 0003.png; patchwork §7#5 0004.png; static_fox §7#1 0033.png; gridlock motion/0006_dialog_or_tutorial_text.png | confirmed |
| B5 | P1 | rules | **The Heat HUD lags the campaign/HQ Heat by 11.** HUD 33/50/66 vs HQ 44/61/77. HUD 0 vs menu 11. Notes 11 vs readout 22. Loot payout says 0 while the header says 19. | saltlamp, patchwork, deadreckon | **saltlamp:** after HQ jack-in, 34.4m, 48.0m, 73.7m; payout at 19.9m. **patchwork:** netrun HUD vs campaign menu, 39.3m. **deadreckon:** 8.1m. | saltlamp §7#5 0350/0492/0709, #7 0190; patchwork §3, §7#4 0268.png; deadreckon §7#11 0085.png | confirmed |
| B6 | rules | combat | **The end-turn preview does not change with SET NEXT +0/+1/+2, Brace or Pull.** It stays at HP -7 (later -5) whatever is played. | deadreckon, patchwork, static_fox | Router fight. Change SET or play Brace/Pull, then watch the next-turn line (patchwork 7–10m and 29–38m; static_fox 14.0–15.0m and 32.5–33.4m; deadreckon from 2.2m). | patchwork §7#3 0043.png, 0230.png; static_fox §7#5 0209.png; deadreckon §2 | confirmed (3 agree). A dev check is needed on whether the line should move that turn. |
| B7 | P2 | screens | **Placeholder and raw strings.** Loot card faces are blank (recurring PB-V2-001 B8). Raw id "defense card honeypot_node". Cache tooltip says "placeholder text". Confirm dialog shows "reward(s)". | wrenchmouth, saltlamp, deadreckon | **wrenchmouth:** loot at 6.0m and 23.2m; confirm dialog at 29.7m. **saltlamp:** star reward at 48.0m. **deadreckon:** Cache at 13.6m. | wrenchmouth §7#6 0185.png, #7 0147.png; saltlamp §7#4 0491; deadreckon §7#8 0134.png | confirmed |
| B8 | P1 | city | **The roster reads "0 living" while a Breaker shows READY.** JACK IN with a flatlined crew fails silently. | static_fox, wrenchmouth | **static_fox:** hire flow 76.1–76.4m; silent JACK IN 101.5–104.4m. **wrenchmouth:** JACK IN ×5 at 19.7–21.5m. | static_fox §7#10 0743.png, #18 0552.png; wrenchmouth §3, §7#2 0135.png | confirmed |
| B9 | P1 | combat | **Trigger targeting does not confirm with Enter.** In one case the card vanished from the hand. Clicking the target label worked for deadreckon. For static_fox, ring clicks failed but keys worked. | deadreckon, wrenchmouth, static_fox | **deadreckon:** 83.8–86.0m. **wrenchmouth:** 34–35m. **static_fox:** ring clicks at 51.4–52.5m. | deadreckon §7#5 0707.png; wrenchmouth §7#4 0207.png; static_fox §7#13 0353.png | unconfirmed-input (the two testers' inputs contradict each other; needs a human repeat) |
| B10 | P1 | screens | **HQ raid-step DONE ignores mouse clicks.** The keyboard and Enter work. | saltlamp, static_fox | **saltlamp:** 22.7m. **static_fox:** 100.8–101.3m. | saltlamp §7#3 0223; static_fox §7#11 0740.png | unconfirmed-input |
| B11 | P2 | combat | **Esc or the Trigger key with a card picked opens the pause menu** instead of cancelling or playing the card. | deadreckon, static_fox | **deadreckon:** Esc at 23.8m and 68.1m. **static_fox:** Trigger key at 67.1–68.5m. | deadreckon §7#6 0201.png, 0562.png; static_fox §7#14 0480.png | single per input |
| B12 | P2 | screens | **Campaign end is unclear.** After a roster wipe, raids and HQ steps loop with no end screen. The final screen has no visible continue button, only "MORE BELOW". | deadreckon, saltlamp | **deadreckon:** 65.3–88.5m. **saltlamp:** 78.8m. | deadreckon §7#7 0733.png; saltlamp §7#10 0752 | single per case |
| B13 | P1 | city | **Raid 1 PLAN soft-lock.** Tray cards read "held for response" and ignore clicks. FORECAST stays LOCKED at 12/12 DAMAGED. The tester was stuck ~15 min and abandoned. Four other testers got through their raid PLANs (ghost on HOME, then commit). | patchwork | Click the GUARD, SHIFT and JAM cards, the K1 beam and keys, 40.8–55.2m. | patchwork §7#1 0334.png, 0365.png | unconfirmed-input (blocked progress; needs a human repeat on the tray-card path) |
| B14 | P2 | combat | **The soak list froze for ~4 min**, then cleared by itself. | static_fox | 62.5–66.4m. | static_fox §7#6 0452.png | single |

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible) · unconfirmed-input (a click or drag that "did
nothing": posted input is not a real mouse; needs a human repeat before any fix).

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | city | **The route map does not explain itself.** **Nodes:** "click a numbered room" but no numbers show, nodes are tiny, ADJ tags are illegible. **Hidden rooms:** REST is only visible on OVERVIEW, and the 3D view hides reachable rooms. **Names:** "Clinic Gate" is a fight, not a heal. **Availability:** no reason is given when a node is unavailable. Recurring PB-V2-001 C5. | 5 of 6 (deadreckon, saltlamp, static_fox, patchwork, wrenchmouth) | patchwork ~2 min, until OVERVIEW. saltlamp unresolved (53.3m). deadreckon ~4 min. wrenchmouth ~13 min (B2). | deadreckon §3; saltlamp §4, §7 confusion; static_fox §3, §4; patchwork §3; wrenchmouth §5 | Show visible room numbers and type labels. Rename or tag Clinic Gate. Show REST on the main view. Say why a node cannot be confirmed. |
| C2 | city | **Raid PLAN does not say why it is locked or what the levers do.** Every outcome shows DAMAGED, and guards and shifts change nothing. **Unexplained:** tray cards "held for response", DOWN vs TAKEN, routes A/B/C. **Controls:** COMMIT looks greyed until a row is selected. Recurring PB-V2-001 C8. | 5 of 6 (patchwork, saltlamp, wrenchmouth, deadreckon, static_fox) | patchwork soft-locked (B13). Only the ghost on HOME changed the outcome for deadreckon and static_fox. | patchwork §3, §5; saltlamp §3, §7 confusion 77.8m; wrenchmouth §3; deadreckon §3; static_fox §3 | State the lock reason. Point to the ghost and to what the hand cards do. Add codex entries for HOLD, SHIFT, JAM, DOWN and TAKEN. |
| C3 | city | **Heat jumps are unexplained.** **Jumps:** +11 per jack-in and per flatline, e.g. 25→36. **Undefined terms:** FRONT and "D 0". **Readability:** threshold text is tiny. Recurring PB-V2-001 C3. | 5 of 6 (deadreckon, patchwork, wrenchmouth, saltlamp, static_fox) | Never resolved. deadreckon was helped only by the "+11 on flatline" jack-in tooltip. | deadreckon §3, §4; patchwork §3; wrenchmouth §3; saltlamp §3, §4; static_fox §3 | Show the Heat delta where it is charged. Define FRONT and D. Fix B5 first so the numbers agree. |
| C4 | combat | **Cards are greyed or dashed with no stated reason.** Dashed slots look unavailable but are Pull variants. Trigger greyed or "Not playable now" with no reason. Hand slots look empty. | 5 of 6 (deadreckon, static_fox, saltlamp, patchwork, wrenchmouth) | deadreckon ~1 min on the dashed slots. Others unresolved. | deadreckon §2, §4; static_fox §2; saltlamp §2; patchwork §4; wrenchmouth §4 | Give a reason on hover (RAM cost, condition). Use a distinct style for variants. |
| C5 | combat | **Fight vocabulary is never taught.** **Undefined terms:** soak, printed / next turn, SET NEXT / THIS END / THEN, sector numbers, rings, challenges. **Codex:** search for "soak" and "set next" returns 0. **Piles:** draw and discard were not found. | 4 of 6 (deadreckon, patchwork, wrenchmouth, static_fox) | deadreckon ~40 min on soak, then only partial. Never resolved for the others. | deadreckon §5, §7#10 0261.png; patchwork §2, §4; wrenchmouth §2, §5; static_fox §2 | Add codex entries and in-preview definitions. Add a first-fight teach step (ties to B4). |
| C6 | screens | **Clipping, overlap and low contrast.** **Fights:** preview list clipped on the right, challenges box clipped. **Overlaps:** toasts cover the map legend, the shop tooltip covers the clerk, a loot popup covers the slots (wrong card taken). **Contrast:** small grey text. **Large text (2.0×):** clips map, codex, options, events and quit dialog. The text-scale slider will not reach 2.0× by mouse. Several states rely on colour alone. Recurring PB-V2-001 C4. | 4 of 6 (deadreckon, saltlamp, static_fox, wrenchmouth) | Not resolved. | deadreckon §4; saltlamp §7#8 0678, #9 0428; static_fox §5, §7#12 0332.png, #16 0277.png; wrenchmouth §7#5 0097.png | Do a layout pass at 1280×720 and at 2.0× text. Keep toasts clear of the legend. Add shape cues to colour-only states. |
| C7 | screens | **Too many steps between moments.** **Raids:** DECAY was a no-op every time, and the raid playout needs a SKIP click. **Post-fight:** too many screens (loot, pick, confirm, route). **Transitions:** jack-in and CONNECTING TO HQ get skipped after two views. | 3 of 6 (saltlamp, wrenchmouth, gridlock) | Wall-clock time per raid. | saltlamp §5; wrenchmouth §3; gridlock §3 | Add skip for repeat briefings and playouts. Collapse empty DECAY. |
| C8 | combat | **UNDO and REWIND are greyed with no reason.** Z both toggles the overview and rewinds, so it gets hit by accident (once into a fresh fight). Z showed no visible change for deadreckon. | 3 of 6 (static_fox, saltlamp, deadreckon) | saltlamp ~1 min. Unresolved whether rewind crosses fights. | static_fox §2; saltlamp §2, §7 confusion 6.8m, 0207/0208; deadreckon §2 | Give a reason when greyed. Split the Z bindings. |
| C9 | city | **Recovering from a flatlined crew is not signposted.** The rookie rule sits on a T1 card under the map, and no hire button was found. deadreckon found the same card clear. | 2 of 6 (wrenchmouth, static_fox) | wrenchmouth 5 clicks. static_fox ~3 min. | wrenchmouth §3, §5; static_fox §3 | Have JACK IN state the reason and link to the free hire. |
| C10 | rules | **The 0-living and LOST states do not say what happens next.** LOST still has CONTINUE. Raids keep coming with no end message. Recurring PB-V2-001 C10. | 2 of 6 (deadreckon, patchwork) | Never resolved. Both abandoned. | deadreckon §3; patchwork §3 | State whether the campaign continues and what the free rookie means. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Deaths and HP attrition, all tester skill-limited.** **Deaths:** saltlamp 9 (home breached), deadreckon 8, static_fox 6, gridlock 4, wrenchmouth 4, patchwork 1. **Alignment:** every tester, the expert included, landed 0.00 Perfects per turn. **Failed to read or do:** soak and the preview (C5, B6), the SET dial (C5), undo and rewind (C8; patchwork never used them), the ADJ flags (C1), why cards were unplayable (C4). | all 6 | Combat skill table. saltlamp §1 and §2 (first fight cost 27 of 30 HP, 0033). | Observation only. Hold difficulty until a batch shows aligned play. |
| D2 | **Low HP with no heal before forced Adjuster elites** (tester skill-limited). Clinic Gate does not heal. HP carries between fights. Same theme as PB-V2-001 D4. | saltlamp, deadreckon, wrenchmouth | saltlamp §6 (1/30 HP, 0582–0600). deadreckon §2. wrenchmouth §2 0113. | (a) Keep as is. (b) Guarantee a REST or heal option before a forced elite. (c) Reveal elites earlier so the player can route around them (ties to C1). |
| D3 | **Raid responses (guard, shift, jam) never change the forecast.** Only the ghost (+5 Heat) does. | saltlamp, static_fox, patchwork, wrenchmouth, deadreckon | saltlamp §3. static_fox §3. patchwork §5. | Is the ghost meant to be the only lever on a locked plan? (a) Yes, and say so on the PLAN. (b) Let guards shift some outcomes. (c) Revisit after C2 is fixed. |
| D4 | **Choices with one real option.** HQ step only PATCH HOME. Site always T1 Solace. Routes often single-path. | saltlamp, static_fox | saltlamp §3. static_fox §3. | (a) Keep for early campaign. (b) Ensure 2+ legal HQ options. (c) Offer a second Site sooner. |
| D5 | **Free rookies make operative death feel cheap.** | saltlamp, static_fox, deadreckon | saltlamp §3. static_fox §3. deadreckon §3. | (a) Keep. (b) Add a cost or delay to rookie hires. (c) Give veterans something to lose. |
| D6 | **Card opinions are low evidence and skill-limited.** "Breaker overpowered" ×4 is the op_picks field naming the only class played, not an opinion. **Weak (saltlamp):** Shove, Pull, Spin 2, Nudge are interchangeable filler. deadreckon said there was not enough evidence. | saltlamp, deadreckon | saltlamp §2, §8. deadreckon §2, §8. | Should commons feel distinct earlier? (a) Hold until an aligned batch. (b) Review common card text for clearer roles. |
| D7 | **Length signals are confounded.** Campaign rated "too long" ×4, but no one reached an end. Netrun length split. Wall-clock time went to B2, B1 and C7. Heat climbing to the 75 major-raid threshold is tester skill-limited. | all 6 | Batch statistics. saltlamp §3. | Re-ask after the P1 fixes. No tuning now. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Card played onto a wheel, Nudge/Shove/Spin | unreadable | motion/0020_combat_mid_turn.png, motion/0033_combat_mid_turn.png, motion/0032_combat_turn_start.png, motion/0011_combat_mid_turn.png | The card never leaves the hand, and there is no hit flash or number pop. A faint mark appears ~0.5 s late. wrenchmouth and static_fox also could not tell what plays did (was PB-V2-001 M1/M2, now judged). |
| M2 | End turn / SEND IT, enemy turn | no animation seen | motion/0017_combat_mid_turn.png | Only a chip highlight changes, with no damage shown. |
| M3 | Map node click | unreadable | motion/0003_map_choice.png | The marker vanishes with no travel, and entering a fight is a hard cut. |
| M4 | Reward pick | glitch | motion/0035_reward_choice.png, motion/0025_reward_choice.png, motion/0023_reward_choice.png | The counter ticks before the card lands, a stale Strike tooltip lingers, one pick hard-cuts in one frame, and the sheet jumps left at ~0.5 s. |
| M5 | Menu appear / loading | glitch / polish | motion/0038_summary_or_end.png, motion/0005_map_choice.png | The menu reflows after appearing. Loading shows a near-empty dark screen; deadreckon also read the dark post-fight screens as a stall. |
| M6 | Fight won/lost, event choice | polish | motion/0034_combat_result.png, motion/0022_combat_result.png, motion/0037_event_choice.png | Nothing animates on the result. The event outcome shows no HP or Heat number. |
| M7 | Tutorial panel, HQ glitch dissolve | polish | motion/0006_dialog_or_tutorial_text.png; shot 0262 (no sheet) | Space gives no visible response on the tutorial panel. The dissolve makes the panel text unreadable. |

## 6. What worked (keep)

- **Wellness Kiosk event:** clear green/red deltas on each choice (deadreckon, saltlamp).
- **Raid FORECAST:** honest and readable. Outcomes matched the forecast, and the ghost flip to 12/12 HOLDS was satisfying (static_fox, gridlock, deadreckon, patchwork).
- **HQ step:** greyed options with red reasons, clear Patch Home cost (deadreckon, static_fox, wrenchmouth).
- **Reward pick:** the card flies to the deck and the "added to your deck" toast confirms it (gridlock, patchwork).
- **Hire guidance:** the Site card telling the player to hire a free rookie (deadreckon).
- **Transitions:** jack-in routing text and the skippable cityscape intro (gridlock, saltlamp).
- **Overview / grid map as a planner** (saltlamp, patchwork).
- **Accessibility:** colour-blind modes with word tags, and High Contrast (static_fox).

## 7. Proposed actions

1. **Slice items.**
   - **P1 bugs:** B2, B4, B5, B6, B8, B9, B10, B13.
     - Get a human repeat before fixing B9, B10, B13 and the grey-CONFIRM half of B2.
     - Check whether B6 is a display bug or intended.
   - **P2 bugs:** B1 (human repeat), B3, B7, B11, B12, B14.
   - **Clarity, by tester count:** C1, C2, C3, C4, C5, C6, C7, C8, C9, C10.
   - **Recheck PB-V2-001 B6** (forecast 12 vs playout 15). static_fox and gridlock say the forecast matched this batch, but deadreckon, static_fox and wrenchmouth report HOME 50→35 under a "12" forecast.
2. **Checkpoint items for the designer.**
   - **D2:** (a) keep, (b) guarantee a heal before forced elites, or (c) earlier elite reveal.
   - **D3:** should the ghost be the only lever on a locked plan? (a) yes, signposted; (b) guards shift outcomes; (c) revisit after C2.
   - **D4:** (a) keep, (b) 2+ legal HQ options, or (c) an earlier second Site.
   - **D5:** (a) keep free rookies, (b) cost or delay on hires, or (c) veteran stakes.
   - **D6:** (a) hold, or (b) review common card roles.
   - **Observations only:** D1 and D7. Hold difficulty and length tuning.
3. **Next batch.**
   - Restore and verify the title-screen tutorial (B4), then rerun the onboarding focus.
   - Re-test route-map picking (B2) with a navigation-focused tester.
   - Keep the expert and add a second one with an explicit instruction to align for Perfects. Every tester logged 0.00 this time.
   - Keep the motion tester, to re-judge M1 and M2 after feedback is added.
   - Have a human repeat B1, B9, B10, B13 and the grey CONFIRM on the same build.