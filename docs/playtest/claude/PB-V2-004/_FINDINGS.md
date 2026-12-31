# Playtest findings — PB-V2-004 · build 3517f50cb203c23d76a1d66d570a761c83a9bc36 · 2026-11-01

> Synthesised from 5 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **Progress regressed from PB-V2-002. No tester completed a netrun** (previously up to 5).
  - Testers started 34+ netruns and lost 35 operatives. Everyone stayed on Site T1.
  - No raid resolved for anyone. A STORY RAID was only ever queued.
  - byte_rat and deadreckon ended at Heat 100 (PURGE).
  - copperjack abandoned on a soft-lock.
- **Stuck points, in order of time lost:**
  - The route-map picker: forced Elites, grey CONFIRM, missing rooms. This is recurring PB-V2-002 B2 (4 testers).
  - Quit loops. cinder_ivy lost about 20 minutes, byte_rat about 6 minutes, and blue_hour reported loops too.
  - Continue restoring a blank or unpressable route map (copperjack, cinder_ivy).
- **Fights are still played blind.**
  - The end-turn preview contradicts the real HP result (3 testers). This recurs in a new form from PB-V2-002 B6.
  - Soak, SET NEXT/THEN, "printed" and slices are never taught (4 testers).
  - The motion tester confirms that card plays, nudges and spins show almost no cause and effect.
- **Every tester landed 0.00 Perfects per turn.** All deaths, HP attrition and Heat spirals are tester skill-limited (§4).
- **Recurring from PB-V2-002:**
  - Route picking (B2 → B3 here)
  - Preview (B6 → B1)
  - Readout mismatches (B3 → B8)
  - Placeholder and blank loot cards (B7 → B6)
  - Esc with a card armed (B11 → B10)
  - Quit input (B1 → B5)
  - Fight vocabulary (C5 → C1)
  - Route map clarity (C1 → C2)
  - Heat (C3 → C3)
  - UNDO and REWIND (C8 → C5)
  - Clipping (C6 → C7)
  - Motion items M1–M7
- **Not re-reported this batch:**
  - The missing title tutorial (B4). blue_hour did see a tutorial panel.
  - The HUD Heat lag (B5)
  - The 0-living roster (B8)
  - The raid PLAN soft-lock (B13). No tester reached a raid, so this is untested rather than fixed.

| Metric | This batch | Previous (PB-V2-002) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 2 / 2 / 0 / 1 (the motion tester, blue_hour, is intermediate) | 2 / 2 / 1 / 1 |
| Furthest progress | Site T1, 0 netruns completed, 0 raids. Heat 100 PURGE (byte_rat, deadreckon). | Site T1, up to 5 netruns completed (deadreckon), at most 3 raids survived |
| Avg enjoyment (1–10) | 3.0 | 3.2 |
| Avg RNG fairness (1 fair – 5 cheated) | 4.0 (n=4) | 3.4 |
| Bugs reported (deduplicated) | 12 (48 raw) | 14 (67 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | rules | **The end-turn preview contradicts the real outcome.** **HP 0 or lethal shown, player survived:** rows read "HP 0" or lethal, but the player survived with HP to spare. **Rows vs card preview:** the two disagree (-4 vs -5, -7 vs -10, -3 vs 0). **Preview vs HUD:** the preview reads "HP 0 (now 0)" while the HUD shows 15. Recurring PB-V2-002 B6 in a new form. | byte_rat, deadreckon, copperjack | **byte_rat:** 2.5m, 13.9m, 27.6m. Run-3 Clinic Gate turn 5 read lethal at 17 HP, and the tester survived at 7. **deadreckon:** Clinic Gate at 14.4–14.7m showed "HP 0 after End Turn" while real HP went 29→21→12. **copperjack:** Elite, Brace on slice 1 at RUN HP 15 (17.1m). | byte_rat §2, §7#1 0110, 0113, 0208, 0428; deadreckon §2, §7#1 0107–0109; copperjack §2, §7#2 0117 | confirmed (3 agree) |
| B2 | P1 | screens | **Continue after Quit does not restore the netrun.** **copperjack:** the map stays blank, only MENU and VIEW LOADOUT are pressable, and Abandon Run (which costs the Breaker) is the only way out. **cinder_ivy:** after Continue, no room nodes are pressable. | copperjack, cinder_ivy | **copperjack:** Quit to Main Menu mid-Elite (18.3m), then Continue (18.5m). Repeated about 23 times up to 23.3m. **cinder_ivy:** Continue at HP 2/30 (25.8–26.4m). | copperjack §5, §7#1 0137, 0159; cinder_ivy §7#2 0352.png | confirmed (blocks progress) |
| B3 | P1 | city | **Route-map picking is unreliable.** **CONFIRM:** stays grey with a room picked. **Missing room:** the plain L3 Fight shown in OVERVIEW is not selectable, so only the Elite is offered. **Enter:** on an Elite room it starts the fight with no confirm step. **Overlay:** covers the rooms. Recurring PB-V2-002 B2. | byte_rat, cinder_ivy, deadreckon, copperjack | **byte_rat:** at HP 9 (17.1–20.3m), only the Elite was offered. **cinder_ivy:** Cache L2 at 2 HP, then CONFIRM, Enter and number keys (14.4–15.4m). **deadreckon:** room 4 (30.0–31.4m); picking another room worked. **copperjack:** Enter on the Elite room (17.0m); overlay after JACK IN (11.8m). | byte_rat §7#4 0131, 0145; cinder_ivy §7#1 0135.png; deadreckon §7#3 0243–0246; copperjack §7#4 0116, #9 0078 | **Missing room and Enter-starts-Elite:** single per case. **Grey CONFIRM:** unconfirmed-input. deadreckon got past by switching rooms, and cinder_ivy's Clinic Gate CONFIRM worked on a retry. Needs a human repeat. |
| B4 | P2 | combat | **Soak, no-soak and SET rows ignore clicks.** Space or a later press is needed. In one fight, SET NEXT showed no change and later lit yellow. | byte_rat, deadreckon, cinder_ivy, copperjack | **byte_rat:** 3.5m, 20.6m, 61.8m. **deadreckon:** 9.0m, 16.8m, 32.2m, 44.2m; SET at about 19m. **cinder_ivy:** SET NEXT chips. **copperjack:** 12.6–13.6m (thinks it was probably a misread). | byte_rat §7#2 0029, 0149, 0490; deadreckon §7#2 0065, 0126, 0253, 0356, 0145–0149; cinder_ivy §2; copperjack §7 confusion | unconfirmed-input (needs a human repeat) |
| B5 | P2 | screens | **Quit loops between the pause menu, the title and the confirm dialog.** QUIT [A] refuses clicks. The game closes and is restarted by the harness about 8 times. The restarts may be the harness relaunching after a successful quit. Recurring PB-V2-002 B1 (quit confirm). | cinder_ivy, byte_rat, blue_hour | **cinder_ivy:** press QUIT [A] (27–45m). **byte_rat:** repeated QUIT for about 6 min (final minutes). **blue_hour:** "quit/title loops". | cinder_ivy §6, §7#3 0414.png; byte_rat §7 confusion; blue_hour §3 | unconfirmed-input. A harness check is needed. |
| B6 | P2 | screens | **Loot sheet card faces go blank after the pick.** CONTINUE is greyed, and Enter does nothing. Recurring PB-V2-002 B7. | byte_rat, cinder_ivy, copperjack, blue_hour | **byte_rat:** 8.7m, 35.8m. **cinder_ivy:** 6.1m. **copperjack:** Enter on the pick (6.9m). **blue_hour:** reward slots stay blank grey. | byte_rat §7#10 0071, 0285; cinder_ivy §7#6 0049.png; copperjack §7#8 0048; blue_hour motion/0016_reward_choice.png | confirmed |
| B7 | P2 | screens | **The title Continue line shows stale run data** ("run 1 Heat 22/33/55", "run 1 Heat 100"). | byte_rat, cinder_ivy | **byte_rat:** 64.8m. **cinder_ivy:** 9.2m. | byte_rat §7#8 0517; cinder_ivy §3, §7#7 0077.png | confirmed |
| B8 | P2 | rules | **Readouts disagree with the result.** **Wellness Kiosk:** floating "-10 HP" while HP climbs 18→28. **Rest:** label "Heal 30%" vs +6 HP. **Flatline Heat:** "+15" shown while the fight log says 13. **Result screen:** FLATLINED with "TURN 6 LOST". **Fight log:** the journal says lost at HP 5 while the screen says WON at HP 7. Recurring PB-V2-002 B3. | blue_hour, byte_rat, copperjack, deadreckon | **Kiosk option:** blue_hour. **Rest node:** byte_rat at 60.8m. **Result screens:** copperjack at 4.2m and 11.2m. **Fight log:** deadreckon at 21.5m. | blue_hour motion/0027_map_choice.png; byte_rat §7#7 0479; copperjack §3, §7#10 0021, 0073; deadreckon §7#5 0175, 0176 | single per case |
| B9 | P2 | screens | **JACK IN at HQ: the first press does nothing visible.** The second press works. There is no press state within 0.77 s. | byte_rat, blue_hour | **byte_rat:** 29.8m, 50.7m. **blue_hour:** JACK IN bursts. | byte_rat §7#11 0238, 0414; blue_hour §4#7 motion/0003_hq_or_city.png, 0023, 0030 | unconfirmed-input |
| B10 | P2 | combat | **Esc with a card armed opens the pause menu** instead of disarming. Recurring PB-V2-002 B11. | byte_rat | Esc in a fight with a card armed (21.1m). | byte_rat §7#6 0156 | single |
| B11 | P2 | combat | **Hand arming:** key 3 for Strike leaves the highlight stuck on card 1, with dashes in slots 1 and 3. | copperjack | 10.3–10.6m. | copperjack §7#5 0065 | single |
| B12 | P2 | screens | **Keyboard gaps:** **Loot:** PROCEED is not in the pressable list. **Overview:** Z does not close it despite the [Z] label. **Wellness Kiosk:** no continue key. **Staged Brace:** Z, Shift+Z, Backspace and Esc do not clear it. | copperjack | **Overview:** 16.0m. **Staged Brace:** 17.3–18.2m. | copperjack §4, §7#3 0119, 0132, #7 0113 | unconfirmed-input |

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible) · unconfirmed-input (a click or drag that "did
nothing": posted input is not a real mouse; needs a human repeat before any fix).

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | **Fight vocabulary and cause and effect are never taught.** **Undefined terms:** SOAK, SET NEXT/THEN, "printed", "lands in 2 turns", slices, WAVES LEFT, Nudge, Twist, Shove. **Soak rows:** they differ by about 1 HP, so soaking teaches nothing. **Cards:** costs are unreadable, and there is no deck, draw or discard view. **Cards played:** show no visible result. Recurring PB-V2-002 C5. | 4 of 5 (cinder_ivy, byte_rat, deadreckon, blue_hour) | Never resolved. | cinder_ivy §2, §7 confusion 2.1m; byte_rat §2, §4 0025, 0066, 0254; deadreckon §2; blue_hour §2 | Add plain-words definitions in the preview and codex, a first-fight teach step, and an in-fight pile view. Fix B1 first. |
| C2 | city | **The route map does not explain itself.** **Unavailable nodes:** greyed with no reason given. **Overview vs map:** labels mismatch (Clinic Gate is listed twice). **Overlay:** OVERVIEW hides the room list. **Visibility:** low contrast and a small legend. **Repetition:** the same Router repeats at L1, and REST sits behind a fight. Recurring PB-V2-002 C1. | 4 of 5 (byte_rat, cinder_ivy, deadreckon, copperjack) | byte_rat ~3 min, and Save & quit did not help. cinder_ivy unresolved. | byte_rat §3, §4, §7#9 0055, #12 0477, 0481; cinder_ivy §3, §4; deadreckon §3; copperjack §3 | State why a node is unavailable. Make the overview match the map. Show the node type and REST on the main view. |
| C3 | city | **Heat changes and thresholds are unexplained.** **Jumps:** +11 per flatline, plus unexplained add-ons (+2, +4, +13). **Thresholds:** NOTICED and PURGE effects are not explained in the Lexicon. **Notation:** the arrow notation is cryptic. **Cooling:** no visible way to lower Heat. The Site card's "IF FLATLINED +11" did match. Recurring PB-V2-002 C3. | 4 of 5 (byte_rat, cinder_ivy, deadreckon, copperjack) | Unresolved. | byte_rat §3, §5; cinder_ivy §3, §7 confusion 11.1m; deadreckon §3, §5; copperjack §3 | Show each Heat delta where it is charged. Add Lexicon entries for the bands. Signpost any cooling action. |
| C4 | combat | **On a losing turn, the first END TURN press shows nothing.** The red "every soak and SET loses" warning confuses the player. | 4 of 5 (byte_rat, cinder_ivy, copperjack, deadreckon) | Resolved each time by a second press. | cinder_ivy §7#4 0022.png; copperjack §7#6 0020; deadreckon §7#4 0053, 0289; byte_rat §4 | Make the first press visibly open a confirm with a plain reason. |
| C5 | combat | **UNDO and REWIND are greyed with no reason,** at the moment the player wants them. Recurring PB-V2-002 C8. | 3 of 5 (byte_rat, cinder_ivy, copperjack) | Unresolved. | byte_rat §7#3 0019, 0485; cinder_ivy §2; copperjack §7#11 0067 | Give a reason when greyed. |
| C6 | combat | **Stars and challenges read like riddles.** Testers could not tell which challenges they met, so the challenges did not steer play. | 3 of 5 (cinder_ivy, byte_rat, copperjack) | n/a | cinder_ivy §2; byte_rat §2; copperjack §2 | Track progress live, in plain wording. |
| C7 | screens | **Clipping and tiny text.** **Soak list:** clipped, and in one fight hidden under another button. **Small text:** the Adjuster ring, the "Space: SKIP" prompt and the STORY RAID tooltip are tiny. Recurring PB-V2-002 C6. | 2 of 5 (byte_rat, cinder_ivy) | Unresolved. | byte_rat §2 0325, §4 0216, 0248; cinder_ivy §4, §7#5 0094.png | Do a layout pass at 1280×720. |
| C8 | city | **HQ defense and MAP KEY are opaque.** **DEFENSE tab:** Armory 0/6 with no way to fill it. **MAP KEY:** does not define DOWN or TAKEN, has no raid icons, and goes blank after Esc. | 2 of 5 (cinder_ivy, deadreckon) | Unresolved. | cinder_ivy §3, §5, §7#8 0033.png; deadreckon §3, §4 | Explain how the Armory fills. Complete the key. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Deaths and HP attrition, all tester skill-limited.** **Deaths:** byte_rat 13, deadreckon 11, blue_hour 5, cinder_ivy 4, copperjack 2. **Alignment:** every tester landed 0.00 Perfects per turn. **Failed to read or do:** the preview (B1), soak and SET (C1, B4), undo and rewind (C5), the ADJ flags, challenges (C6). | all 5 | Combat skill table; byte_rat §2; cinder_ivy §2 | Observation only. Hold difficulty until a batch shows aligned play. |
| D2 | **Low HP with no heal before forced Adjuster or Elite rooms** (tester skill-limited). HP carries between rooms, and "the run's end heals fully". Same as PB-V2-002 D2. | byte_rat, cinder_ivy, deadreckon, copperjack | byte_rat §6; cinder_ivy §3; deadreckon §3; copperjack §3 | (a) Keep. (b) Guarantee a heal or REST before a forced elite. (c) Reveal elites earlier so the player can route around them (ties to C2). |
| D3 | **The Heat spiral from repeated flatlines** (tester skill-limited). It reached 100 PURGE for two testers. No cooling action was found. | byte_rat, deadreckon, cinder_ivy | byte_rat §3; deadreckon §3, §5; cinder_ivy §3 | (a) Keep. (b) Add or signpost a way to lower Heat. (c) Revisit after C3 is fixed. |
| D4 | **Choices with one real option.** Only Site T1 was offered, the same Router repeated at L1, and routes were often single-path. Same as PB-V2-002 D4. | byte_rat, cinder_ivy, deadreckon | byte_rat §3; cinder_ivy §3; deadreckon §5 | (a) Keep for the early campaign. (b) Offer a second Site sooner. (c) Ensure 2+ legal routes per layer. |
| D5 | **The economy feels out of reach.** Shop prices are 50–100 Cycles against 15–25 Cycle payouts. After one 15-Schematic buy, the tester could afford nothing. | byte_rat, deadreckon | byte_rat §3; deadreckon §3, §5 | (a) Hold until testers survive longer. (b) Review shop and payout ratios. |
| D6 | **Card opinions are low evidence.** The "overpowered" counts are the op_picks field listing picks, not opinions. The "Spin 2 weak" call came from missing feedback (M2), not from its effect. | byte_rat, deadreckon, copperjack | byte_rat §2, §8; batch statistics | (a) Hold until an aligned batch. |
| D7 | **Length signals are confounded.** No netrun was completed, and wall-clock time went to B3, B5 and B2. | all 5 | Batch statistics | Re-ask after the P1 fixes. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Card played (Strike) | no animation seen | motion/0019_combat_turn_start.png, 0020 | No travel, hit effect or damage number. The card looks like an instant swap. Recurring PB-V2-002 M1. |
| M2 | Nudge / spin / Brace | unreadable | motion/0010_combat_mid_turn.png, 0011, 0012, 0013, 0037 | It is unclear what moved or by how much. The first ~0.15 s shows no response. |
| M3 | End Turn playout | unreadable | motion/0035_combat_mid_turn.png | A 2.6 s sweep with tiny numbers and no focal point. The outer arc jumps at 1.40–1.68 s. Recurring PB-V2-002 M2. |
| M4 | Fight won → reward screen | glitch | motion/0015_combat_result.png | Black for ~0.4 s, then everything pops in. The layout rescales at 0.8–1.2 s. |
| M5 | Map node pick / fight entry | glitch | motion/0018_map_choice.png | No pulse or path on the click. The cut from black is followed by the wheel rescaling until ~0.46 s. Recurring PB-V2-002 M3. |
| M6 | Wellness Kiosk option | unreadable | motion/0027_map_choice.png | Floating "-10 HP" with a pink smear while HP rises (see B8). |
| M7 | JACK IN | unreadable | motion/0003_hq_or_city.png, 0023, 0030 | No press state (see B9). |
| M8 | Reward pick | polish | motion/0016_reward_choice.png, 0026 | No card lift or dimming of the others, and the slots are blank. Recurring PB-V2-002 M4. |
| M9 | HQ → city flythrough | glitch | motion/0039_hq_or_city.png | A near-empty dark frame at 0.78 s, edge pop-in and ~1 s dead at the end. Recurring PB-V2-002 M5. |
| M10 | Tutorial Space / flatline Continue | polish | motion/0006_dialog_or_tutorial_text.png, 0040, 0021_combat_result.png, 0038 | No acknowledgement of the input. Recurring PB-V2-002 M6 and M7. |

## 6. What worked (keep)

- **Healing nodes:** the Wellness Kiosk, Unlicensed Medbay and Rest were the clear recovery moments (byte_rat, copperjack, deadreckon).
- **Intro sequence:** the connect → city flythrough → skyline sequence is coherent and skippable (blue_hour, byte_rat).
- **Result banners:** the victory and defeat banners are clear, and the typed "OURS NOW" text lands (deadreckon, blue_hour, cinder_ivy).
- **Heat warnings:** the Site and HQ Heat warning ("IF FLATLINED +11") matched the actual flatline cost (deadreckon, byte_rat).
- **Route planning:** OVERVIEW reads well as a planner (byte_rat).
- **Look and story:** the cyberpunk look and the story dispatch (cinder_ivy).
- **Undo:** Z undo worked on a play (byte_rat, copperjack).

## 7. Proposed actions

1. **Slice items.**
   - **P1 bugs:** B1, B2, B3.
     - Get a human repeat on the grey-CONFIRM half of B3.
   - **P2 bugs:** B4, B5, B6, B7, B8, B9, B10, B11, B12.
     - Get a human repeat on B4, B5, B9 and B12.
     - Check whether B5's restarts come from the harness.
   - **Clarity, by tester count:** C1, C2, C3, C4, C5, C6, C7, C8.
2. **Checkpoint items for the designer.**
   - **D2:** (a) keep, (b) guarantee a heal before forced elites, or (c) earlier elite reveal.
   - **D3:** (a) keep, (b) add or signpost Heat cooling, or (c) revisit after C3.
   - **D4:** (a) keep, (b) an earlier second Site, or (c) 2+ routes per layer.
   - **D5:** (a) hold, or (b) review shop and payout ratios.
   - **Observations only:** D1, D6 and D7. Hold difficulty, card and length tuning.
3. **Next batch.**
   - Re-test Quit/Continue mid-fight (B2) and route picking (B3) with a bug-hunt tester.
   - Restore an expert tester, instructed explicitly to align for Perfects, because every tester logged 0.00 again.
   - Keep the motion tester to re-judge M1–M3 once feedback lands.
   - Include a raid-focused tester only after B3 is fixed, so raids are actually reached. The PB-V2-002 B13 raid PLAN soft-lock is still unverified.
   - Have a human repeat B3 (CONFIRM), B4, B5, B9 and B12 on the same build.