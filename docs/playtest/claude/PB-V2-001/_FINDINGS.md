# Playtest findings — PB-V2-001 · build 1a2de54f5cddc2c9719aa29f72125c7064633338 · 2026-10-30

> Synthesised from 4 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- No tester completed a netrun. All four stopped at Site T1: 3 ran out of time and wrenchmouth abandoned with 0 living operatives. Average enjoyment was 2.8/10.
- Most session time went to screens that would not progress:
  - The blank netrun grid after jack-in hit 3 testers. By the actions.log it cost about 14 min (byte_rat) and about 21 min (wrenchmouth); the testers reported 25–30 min.
  - Cards would not play in the Router fight. deadreckon was soft-locked on turn 1.
  - Loot and route-map CONFIRM buttons did not respond.
- Fights were not being read. The replay ground truth shows a Perfect was reachable on 94–100% of turns. Testers landed one on 22–50% of those turns, which is about the same rate as doing nothing (21–50%). Damage dealt per turn was 3.7–10.0 against a best of 18.2–21.5, and damage taken matched doing nothing. All deaths are tester skill-limited (§4). The testers' own FIGHT lines (0.00 Perfects/turn) are superseded by the replay data.
- Testers acted on only 8–25% of turns. That overlaps with the card-play failure (B2), so some of the "skill" gap may be input.
- What landed: the tutorial, the ticker and terminal writing, and the HQ and Market price panels.
- This is the first batch on this build, so there is no trend.

| Metric | This batch | Previous (none) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 2 / 2 / 0 / 0 | — |
| Furthest progress | Site T1, 0 netruns completed; at most 3 raids survived (saltlamp), home 35/50 | — |
| Avg enjoyment (1–10) | 2.8 | — |
| Avg RNG fairness (1 fair – 5 cheated) | 3.5 | — |
| Bugs reported (deduplicated) | 13 (45 raw) | — |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | city | Netrun grid draws blank (floor and HUD only) after jack-in or after fights. Esc, Resume and Quit/Continue loops do not fix it. The only exit is abandon, which costs an operative and +11 Heat. | byte_rat, saltlamp, wrenchmouth | Jack in to Solace T1 (street_t1_a). Grid stays blank. Times: byte_rat 9.9–14.5m and 19.4–29.0m; wrenchmouth 10.9–31.8m, still blank after the watchdog recovery; saltlamp 23.1m, 51.5m, 59.5m. | byte_rat §7#5 0083.png; wrenchmouth §7#1 0102.png, 0155.png, §7#8 0217.png; saltlamp §7#13 0238.png | confirmed |
| B2 | P1 | combat | Router fight: cards do not play and RAM stays unchanged. | deadreckon, saltlamp (mouse and keys); wrenchmouth (keys only) | First Router fight (Clinic Gate), turn 1. deadreckon: clicks and key 1/3 + Enter on Nudge, Pull, Scorch and Shove, about 50 tries (4.9–7.7m), RAM 4/4. saltlamp: Nudge left the hand after about 20 clicks with RAM unchanged (10.0–11.6m, 19.0–21.2m). wrenchmouth: keys 1 and 1 dead, mouse worked (2.1–5.2m). | deadreckon §7#1 0049.png; saltlamp §7#2 0206.png; wrenchmouth §7#2 0006.png; ground truth turns_with_any_action 8–25% | Mouse: confirmed. Two testers' steps agree, and wrenchmouth's posted clicks did queue cards, so this is not a posted-input limit. Number keys: unconfirmed-input. |
| B3 | P1 | screens | Loot screen LOOT and CONTINUE ignore clicks. Enter or Space works. | byte_rat, saltlamp, wrenchmouth | LOOT needed 3–4 clicks (byte_rat 36.6m, 43.2m, 56.2m). CONTINUE ignored clicks (byte_rat 57.0m; saltlamp 36.4m, 84.0m, 107.0m). wrenchmouth: CONTINUE looked faded and ignored clicks until Enter (35.6m, 38.0m). | byte_rat §7#7–8 0289.png, 0448.png; saltlamp §7#5 0356.png; wrenchmouth §7#7 0258.png | confirmed (clicks eventually registered for byte_rat) |
| B4 | P1 | city | Route map CONFIRM stays grey after a room is clicked. Number key + Enter works. | byte_rat, saltlamp, wrenchmouth | Pick a room by click; CONFIRM stays grey. byte_rat 57.8–60.3m (session ended there); saltlamp 52.4–53.2m and 110.4–111.6m; wrenchmouth 36.2–37.7m (got past with key + Enter). | byte_rat §7#11 0461.png; saltlamp §7#12 0970.png; wrenchmouth §7#5 0255.png | unconfirmed-input (no tester got past by clicking) |
| B5 | P2 | screens | Other controls ignored a click or key once or more: grid nodes, HQ DONE, JACK OUT/BACK TO HQ, Wellness Kiosk choice (click and key 1), New Campaign, and Enter on the abandon confirm. | byte_rat, saltlamp, wrenchmouth | byte_rat 2.5m, 9.6m/19.1m, 39.0m/50.3m, 47.9–48.1m; saltlamp 77.4–78.0m (6 clicks); wrenchmouth 13.9m and 31.7m (needed a click-hold on BURN IT). | byte_rat §7#3, #6, #9, #10; saltlamp §7#15 0724.png; wrenchmouth §7#8 0217.png | unconfirmed-input |
| B6 | P1 | rules | Raid forecast says HOME loses 12, but the playout takes 15. | byte_rat, saltlamp | Raid PLAN shows "12 of 50 home" (HOLD eats 12). The raid resolves HOME 50→35. saltlamp: 15 lost to the beam alone (29.3–29.6m). | saltlamp §2, §7#8 0290.png; byte_rat §3 Tide raids | confirmed |
| B7 | P1 | screens | Campaign hub Start-netrun row (and Resume) ignores clicks on the row text. Only the arrow icon works, and only sometimes. Likely a hit-area problem. | byte_rat, wrenchmouth | byte_rat 7.0–8.7m and 17.0–18.0m (only Go to HQ worked); wrenchmouth 5.8–7.9m, about 8 tries. | byte_rat §7#4 0058.png; wrenchmouth §7#3 0063.png | confirmed (the arrow accepted posted clicks; the text did not) |
| B8 | P1 | screens | Loot toast reads "Taken: , added to your deck" with no card name. Loot card faces are blank. | saltlamp, wrenchmouth | Take a loot card (saltlamp 23.6m, 37.0m, 59.9m; wrenchmouth 38.0m). | saltlamp §7#4 0243.png; wrenchmouth §7#6 0261.png, §7#7 audit note | confirmed |
| B9 | P1 | combat | Router fight: Esc and the gear icon do not open the pause menu. The player has no way out of a stuck fight. | deadreckon | Esc and gear click, 7.2–7.7m, during the B2 soft-lock. | deadreckon §7#2 0067.png | unconfirmed-input (Esc did open the pause menu on the netrun grid for byte_rat and wrenchmouth, so a human repeat in a fight is quick) |
| B10 | P2 | combat | Wheel combat: clicking a wheel to apply Fine Tune, Jolt or Mirror Flip did nothing. | saltlamp | 90.7–93.4m and 105.5–106.2m. | saltlamp §7#10 0821.png | single (deadreckon's tutorial targeting worked, so this is not a posted-input limit) |
| B11 | P2 | combat | Router wave header stuck on "the Adjuster runs it" for several turns. | saltlamp | 67.2–69.7m. | saltlamp §7#6 0648.png | single |
| B12 | P2 | rules | Tutorial turn 1 preview shows "YOU 68→55" while HP reads 60/60. | deadreckon | Tutorial turn 1, preview box. | deadreckon §7#6 0021.png | single |
| B13 | P2 | screens | Pause menu QUIT TO DESKTOP did not exit for about 8 min (watchdog level 1). | saltlamp | 112.2–120m. | saltlamp §7#11 1115.png | unconfirmed-input |

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | The Router and wheel fight board is not readable or taught. **Board text:** wedge labels clipped (REPA, BURS, SHIE, TURR), PAY/PAC strip, ring dots and dashes with no legend, step-strip jargon. **Cards and enemies:** no right-click or hover tooltip on Router cards, and Resist is unexplained. **Adjuster:** "out of range" shown with no reason. **Unused tools:** SET dial left at default. | 4 of 4 | **byte_rat:** lost 3 fights, unresolved. **saltlamp:** Resist never resolved, sent turns blind; Adjuster range 31.1–32.3m. **deadreckon:** SET never understood. **wrenchmouth:** "committed on feel". Replay: Perfects reachable on ≥94% of turns, landed at about the no-action rate. | byte_rat §2, §7 confusion 6.4m; deadreckon §2, §4; saltlamp §2, §7#2, #9 0308.png; wrenchmouth §2; ground truth | Add a legend for ring markers, unclipped wedge labels and tooltips on Router cards. Add a first-Router-fight teach step using the tutorial's box format, which worked. |
| C2 | combat | The end-turn preview is not trusted. It is a wall of lines, shows "HP -0" on turn 1, and does not make clear which line applies. Testers disagree on whether Brace soak shows (saltlamp: never; wrenchmouth: yes). | 3 of 4 (deadreckon, saltlamp, wrenchmouth) | saltlamp about 1.5 min, resolved after queuing two Triggers. wrenchmouth stopped trusting it. | saltlamp §7#3 0555.png; wrenchmouth §7#9 0266–0267.png; deadreckon §2 | Highlight the line that will apply. Before filing as a rules bug, check wrenchmouth's Adjuster turn (0266–0267) against the replay; his session has no replay in the ground truth yet. |
| C3 | city | Heat costs are not explained where they are charged: +11 on jack-in, flatline and abandon. "FRONT" is unexplained. | 4 of 4 | Never resolved for byte_rat (30.2m) or deadreckon (4.4m). The +11 on abandon surprised wrenchmouth. | byte_rat §3; deadreckon §3; saltlamp §3; wrenchmouth §3 | Show the Heat delta on the JACK IN button and in the abandon dialog. Define FRONT. |
| C4 | screens | Text is clipped or overlapping at 1280×720. **Cards:** names and text clipped (BRUTE SPI, FIN...), cards overlap each other and the DECK/DISCARD counters, tooltip covers the hand. **HQ:** CREW, MARKET and DEFENSE tab labels clipped, HUD top bar clipped. **Map:** a toast covers the legend. | 4 of 4 | Not resolved. | byte_rat §7#13 0376.png; deadreckon §2; saltlamp §4, §7#14 0691.png; wrenchmouth §2, §3, §4 | Run a layout pass at 1280×720. Move toasts clear of the legend. |
| C5 | city | The route map does not explain itself. Nodes look identical, have no type labels and their numbers are not visible. "The Adjuster runs: L1N1, L1N2", L1N1 and FINAL RACK are raw codes. | 4 of 4 | Not resolved. The flag changed no tester's route. | byte_rat §2, §4; deadreckon §2, §4; saltlamp §2; wrenchmouth §3 | Add room-type icons and labels. Rewrite the Adjuster line in plain words. |
| C6 | screens | Transitions give no busy feedback. **JACK IN:** gets clicked repeatedly, flips to ON AIR, then a "> rout"/"routi" terminal prompt appears. **Other loads:** NEW CAMPAIGN sits on LOADING, and the "Connecting to HQ" splash takes 3 s or more. | 4 of 4 | Waits of about 0.4–0.5 min; all testers got through eventually. | byte_rat §7#1–2 0004.png, 0013.png; deadreckon §7#3 0038.png; saltlamp §7#1 0096–0097.png; wrenchmouth §5 | Show a launch or loading state and lock the button while busy. |
| C7 | screens | Raw ids and unexplained status terms. **Raw ids:** "broken_slices -> defense_card" and "clean -> other". **Status terms:** DOSE, ghost, "INFECTED 0 healthy 8", R0, D 0, and the BLOCKED and GUARD chips. | 4 of 4 | Never resolved. | deadreckon §7#4 0042.png; saltlamp §2, §5; wrenchmouth §3; byte_rat §4 | Replace ids with display strings. Add tooltips for status chips. |
| C8 | city | Raid PLAN locks to "12 of 12 DAMAGED" with controls greyed and no reason. Guard cards "held for response" are not explained. The raid briefing pages repeat on every raid. | 3 of 4 (byte_rat, saltlamp, wrenchmouth) | **wrenchmouth:** reported about 20 min; the log shows raid 1 at 8.0–10.1m with Guard clicks at 8.5–9.4m; resolved when the Forecast showed the cards held. **saltlamp:** about 2 min (45.2–47.4m, 62.8m), unlocked only by a FORECAST/BACK cycle, which may be a refresh bug worth checking. | saltlamp §7#7 0599.png; wrenchmouth §7#4 0076.png; byte_rat §3 | State why the plan is locked and what Guard cards do. Offer a skip for repeated briefing pages. |
| C9 | screens | Inconsistent names: Collections Agent vs Collections Drone; OVERVIEW vs GRID VIEW; operative, rookie, Breaker and crew; "flatline" used as both a Heat stat and a status. | 3 of 4 (byte_rat, deadreckon, saltlamp) | Not resolved. | deadreckon §7#5 0021.png; byte_rat §4; saltlamp §5 | Pick one term for each concept. |
| C10 | city | At 0 living operatives there is no end message and no recovery path from Raid 2 PLAN. saltlamp recovered from roster wipes through free rookie hires, so a path exists but is not signposted here. | 1 of 4 (wrenchmouth) | Never resolved, and wrenchmouth abandoned the session. | wrenchmouth §7#10 0297.png; saltlamp §1 | At 0 living, state whether the campaign is over and point to the free hire. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | Deaths, "fights drag" and HP attrition, all **tester skill-limited**. **Deaths:** byte_rat 2, saltlamp 10, wrenchmouth 3. **Fight length:** byte_rat 11–13 turns; saltlamp 14 turns vs the Billing Daemon. **What testers failed to read or do:** ring markers and wedge labels (C1), the preview (C2), the SET dial, undo and rewind (never used), Resist and statuses (C7). | byte_rat, saltlamp, wrenchmouth, deadreckon | **Replay:** Perfect reachable on 94–100% of turns. Testers landed one on 22/50/30% of reachable turns, against 21/50/27% by doing nothing. Dealt 3.7–10.0 vs best 18.2–21.5; taken 3.1–7.5 vs no-action 3.1–6.5. **wrenchmouth:** no replay; his FIGHT lines show 0 Perfects. | Observation only, no tuning question. Confirm that difficulty is held until a batch shows aligned play. |
| D2 | Heat ran up through repeated losses (saltlamp to about 74 near RAID AT 75; wrenchmouth to 30). This is tester skill-limited. | saltlamp, wrenchmouth | saltlamp §3; wrenchmouth §3 | Observation only; see C3 for the clarity side. |
| D3 | Abandon costs an operative and +11 Heat even when the netrun is broken (B1). | wrenchmouth | wrenchmouth §3, §6, §7#8 | Should a netrun that has not reached its first room have a cheaper exit? (a) keep as is and rely on the B1 fix; (b) free abandon before the first room; (c) abandon costs Heat but not the operative. |
| D4 | An Elite appeared on the next pick at 5 HP with no alternative route. wrenchmouth rated RNG 4 (cheated) because of it. | wrenchmouth | wrenchmouth §2, §3 | (a) keep; (b) guarantee a non-Elite option on layer 1; (c) reveal room types earlier so the player can see the Elite coming (ties to C5). |
| D5 | Card opinions, low evidence and skill-limited. **Weak:** Mirror Flip (blocked by any enemy Resist); Trigger ("dealt 0"). **Overpowered:** Siphon and Stim Patch appear in saltlamp's summary, but her §2 says none were overpowered; Breaker was named overpowered by deadreckon, who never played a card in a real fight. | saltlamp, deadreckon | saltlamp §2, §8; deadreckon §8 | Is Mirror Flip meant to be fully blocked by any Resist? (a) yes, and signpost it on the card; (b) partial effect through Resist; (c) revisit after an aligned batch. |
| D6 | 3 of 4 rated netrun and campaign length "too long". The time went mostly to dead screens (B1–B4), not play. | byte_rat, saltlamp, wrenchmouth | Batch statistics; wrenchmouth §5 | Re-ask after the P1 fixes before treating this as a pacing signal. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Combat hit and impact | not judged (no motion tester) | none | byte_rat: "fights looked like numbers ticking". wrenchmouth: impact "not really noticed". |
| M2 | Router card play confirmation | not judged (no motion tester) | none | saltlamp: card plays gave almost no visible confirmation, which also makes B2 harder to diagnose. |

## 6. What worked (keep)

- **Tutorial:** each mechanic gets its own box and the preview matched the result (deadreckon, saltlamp).
- **Writing:** the ticker, terminal and kiosk lines (saltlamp: "The voice giving the orders… I have the tapes", "Tell the Cell it was worth the Cycles"), and the jack-in routing text and first-netrun intro with a Space SKIP prompt (wrenchmouth).
- **HQ and Market:** prices and greyed-out reasons were clear, including Patch Home +15 for 15 (byte_rat, saltlamp, wrenchmouth). Market tooltips were useful (saltlamp).
- **Raids:** the DECAY and DRAW briefing panels were understandable (saltlamp, wrenchmouth), and the raid playout was fine to watch (wrenchmouth).
- **Crew:** the free rookie hire was well signposted (saltlamp, wrenchmouth).

## 7. Proposed actions

1. **Slice items.** P1 bugs first: B1, B2, B3, B4, B6, B7, B8, B9. Before fixing B2 (keys), B4 and B9, get a human repeat. Then P2 bugs: B5, B10, B11, B12, B13 (B5 and B13 also need a human repeat). Then clarity by tester count: C1, C3, C4, C5, C6, C7, C2, C8, C9, C10.
2. **Checkpoint items for the designer:**
   - D3: (a) keep, (b) free abandon before the first room, or (c) Heat-only cost.
   - D4: (a) keep, (b) a guaranteed non-Elite option on layer 1, or (c) earlier room-type reveal.
   - D5: should Mirror Flip be (a) fully blocked by Resist and signposted, (b) partially effective, or (c) revisited later?
   - D1, D2 and D6 are observations only. Hold difficulty and length tuning.
3. **Next batch:**
   - Re-run the same four foci on the build with B1–B4 fixed.
   - Add at least one expert tester who aligns for Perfects, so the batch produces a real difficulty signal.
   - Add a motion tester for M1 and M2.
   - Make sure every tester's fights are replayed; wrenchmouth is missing from the ground truth.
   - Have a human repeat B2 (number keys), B4, B5, B9 and B13 on the same build.