# Playtest findings — PB-V2-006 · build a4bcf981b1e8100188293328ecc41bd520eedeac · 2026-11-01

> Synthesised from 3 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **No tester completed a netrun, for the third batch in a row.**
  - 16 operatives were lost: cinder_ivy 9, mothball 3, saltlamp 4.
  - Everyone stayed on Site T1. No raid played, and the STORY RAID stayed queued for all 3 testers (B4).
  - cinder_ivy ended at Heat 100 (PURGE).
- **Fight input is the top complaint.**
  - Card number keys were silent for cinder_ivy and mothball.
  - Soak rows ignored presses, and saltlamp saw a freeze with the rows covered by another button.
  - All of these are unconfirmed-input and need a human repeat.
- **All 3 testers name forced Adjuster or Elite rooms at low HP as their top frustration** (D2). This is tester skill-limited.
- **The PB-V2-005 B1 preview contradiction was barely re-reported.**
  - cinder_ivy saw it "possibly once" (B11), and mothball "not noticed".
  - This may be an improvement, but it is unconfirmed.
- **Every tester landed 0.00 Perfects per turn, including the expert (mothball).** All deaths and HP attrition are tester skill-limited (§4).
- **Recurring from PB-V2-005:**
  - Soak rows (B2 → B2)
  - Blank loot (B5 → B3)
  - Keyboard gaps (B8 → B5)
  - Esc with a card armed (B6 → B6, third batch running)
  - Rewind (B9 → B7)
  - Quit input (B3 → B8)
  - Kiosk readout (B7 → B10)
  - Fight vocabulary (C1)
  - Challenge tags (C3 → C3)
  - END TURN second press (C5 → C5)
  - Motion M1, M3, M5 and M8
- **Single-room route (PB-V2-005 B4) moved to §4 as a design question (D2).**
  - All 3 testers hit it again.
  - It is still unknown whether it is intended.

| Metric | This batch | Previous (PB-V2-005) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 0 / 2 / 1 / 1 (the motion tester, saltlamp, is intermediate) | 0 / 3 / 0 / 1 |
| Furthest progress | Site T1, 0 netruns completed, 0 raids. Heat 100 PURGE (cinder_ivy). | Site T1, 0 netruns completed, 0 raids. Heat 100 (softcrash, static_fox). |
| Avg enjoyment (1–10) | 3.3 | 3.3 |
| Avg RNG fairness (1 fair – 5 cheated) | 3.3 (n=3) | 4.0 (n=2) |
| Bugs reported (deduplicated) | 11 (32 raw) | 10 (28 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | combat | **Card number keys do not play cards.** **cinder_ivy:** keys were silent on most turns, and key 4 (Trigger) sometimes only changed the screen. **mothball:** there was no visible change until the control was pressed first. Recurring PB-V2-005 B9 (keys 4/5). | cinder_ivy, mothball | **cinder_ivy:** from 3.0m, worst at 23.0m, 42.2m, 51.0m. The mouse list worked. **mothball:** 2.7m, 3.1m, 15.3m. Worked after a control press. | cinder_ivy §4, §5 Q3, §7#1 0169, 0323, 0395; mothball §4, §7#5 0014.png | unconfirmed-input. Steps agree across 2 testers; needs a human repeat before any fix. |
| B2 | P1 | combat | **Soak and no-soak rows ignore input, and fight controls freeze.** **cinder_ivy:** no visible change after several presses, and no key for the rows. **saltlamp:** input stopped for many steps, the soak rows were covered by another button, and the freeze returned on turn 4. This ended the session. Recurring PB-V2-005 B2. | cinder_ivy, saltlamp | **cinder_ivy:** 3.1m, 12.1m, 20.3m, 25.4m. **saltlamp:** run 5, Elite fight, turns 2–4. | cinder_ivy §4, §7#2 0014, 0084, 0143, 0187; saltlamp §1, §4#12 (no capture) | unconfirmed-input. saltlamp's overlap report gives a concrete lead. |
| B3 | P1 | screens | **The loot sheet renders blank or black.** **Blank faces:** grey card faces after or during the pick (cinder_ivy, saltlamp). **Black frame:** a fully black frame with the controls still live (mothball). **CONTINUE:** greyed after the pick (cinder_ivy). Recurring PB-V2-005 B5. | cinder_ivy, saltlamp, mothball | **cinder_ivy:** 4.6m, 16.1m, 17.3m, 39.1m. **mothball:** after fight 2, 7.1m. **saltlamp:** loot pick. | cinder_ivy §4, §7#7 0126, 0304; mothball §4, §7#1 0064.png; saltlamp §2 | confirmed (blank faces: 2 agree) |
| B4 | P1 | rules | **The queued STORY RAID never resolves.** The HQ chip reads "STORY RAID after this netrun", but no raid plays after netruns end, and the chip is unchanged. It may only fire after a *completed* netrun; if so, the chip text contradicts the rule. | mothball, cinder_ivy, saltlamp | **mothball:** HQ after netrun 3 (22.9m). **cinder_ivy:** queued from about Heat 26 to the end. **saltlamp:** the chip stayed queued. | mothball §3, §7#7 0224.png; cinder_ivy §1, §3; saltlamp §2 | confirmed (3 agree). Designer to confirm the intended trigger. |
| B5 | P2 | screens | **Keyboard gaps.** **No key, or none shown:** title OVERTHROW, setup START (Space works, undocumented), soak rows, the campaign-code copy button, and CONTINUE on loot and some victory screens. **No continue control listed:** result and defeat screens (Enter or Space work). Recurring PB-V2-005 B8. | cinder_ivy, mothball | **cinder_ivy:** setup at 1.7m. **mothball:** 4.6m, 6.9m, 22.6m. | cinder_ivy §4, confusion 1.7m; mothball §4, §7#2 0221.png | confirmed (missing hints). The dead keys are unconfirmed-input. |
| B6 | P2 | combat | **Esc with a card armed or in target select opens the pause menu** instead of disarming. This is the third batch running (PB-V2-004 B10, PB-V2-005 B6). | cinder_ivy | 28.6m, 33.7m, 25.5m. | cinder_ivy §4, §7#3 0217, 0261 | single (repeated, recurring) |
| B7 | P2 | combat | **Z after arming Twist says "No card played this turn"**, so there is no way to back out of an armed play by key. May be by design (armed is not played). Ties to PB-V2-005 B9. | cinder_ivy | 30.7–31.0m. | cinder_ivy §2, §7#4 0233 | single |
| B8 | P2 | screens | **Title QUIT (via the MORE menu) is refused repeatedly.** Esc opened the quit confirm instead. Recurring PB-V2-005 B3. | cinder_ivy | 53.3–54.6m. | cinder_ivy §5 Q3, §7#10 0439 | unconfirmed-input. A workaround (Esc) exists. |
| B9 | P2 | city | **The route overview highlights a different node from the one walked.** The Cache link shown came from another node. | mothball | 20.9m. | mothball §2, §7#3 0201.png | single |
| B10 | P2 | screens / rules | **The Wellness Kiosk event misbehaves.** **Readout:** the -10 HP / +2 Heat popups overlap, the Heat sign flips, and the HP tick arrives late (saltlamp). **Closing:** the screen stays up after the choice and closes only with Space (cinder_ivy). Recurring PB-V2-005 B7. | saltlamp, cinder_ivy | **cinder_ivy:** 10.8m. **saltlamp:** the Kiosk choice. | saltlamp §2, §4#8 motion/0026_event_choice.png; cinder_ivy §4, §7#6 0075 | single per symptom |
| B11 | P2 | rules | **Preview and turn counter may disagree with the log.** **HP:** the header read HP 2 on turn 5 after HP 12 was logged on turn 4, with no hit. **Turn banner:** the result banner read TURN 5 against a count of 6. A weak echo of PB-V2-005 B1. | cinder_ivy | **HP:** Breaker 5 fight, 31.6m. **Banner:** 15.7m, 34.6m. | cinder_ivy §2, §4, §7#8 0117, 0271 | single (the tester was unsure) |

Not a bug: cinder_ivy's "Heat +6" at 49.6m (§7#9, 0385) took Heat from 94 to 100, which is the PURGE cap. It is logged as clarity item C7.

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible) · unconfirmed-input (a click or drag that "did
nothing": posted input is not a real mouse; needs a human repeat before any fix).

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | **Fight cause and effect is not shown or taught.** **Undefined terms:** soak, SET and "no-soak printed" are hard to parse. **No state shown:** there is no armed or played state, and RAM changes with no visible effect. **No legends:** PAY/PAC and "defense card" are unexplained. **Motion:** cannot show why HP moved (M1, M2). Recurring PB-V2-005 C1. | 3 of 3 | Never resolved. cinder_ivy relied on the preview numbers. mothball resolved PAY/PAC by trial. | cinder_ivy §2, §4; mothball §2, §5 Q1, confusion 2.7m, 4.9m; saltlamp §2 | Plain-words Lexicon entries, a visible armed and played state, and a PAY/PAC legend. |
| C2 | city | **The route map does not show room links or upcoming forced rooms.** **Hidden plan:** the links are only in the Z overview. **Readability:** node icons are tiny and hard to tell apart. **Raid chip:** the STORY RAID chip is cramped. Recurring PB-V2-005 C4. | 2 of 3 (mothball, cinder_ivy) | Partly resolved by the Z overview (cinder_ivy). | mothball §4, §5 Q1 0202.png; cinder_ivy §4 | Draw links on the main map, enlarge and differentiate icons, and show REST distance. |
| C3 | combat | **Challenge stars and star rewards are unexplained.** The rewards were a STAR defense card (Tar Pit) and STAR MEND +2 HP, and the challenges were almost never met. Recurring PB-V2-005 C3. | 2 of 3 (cinder_ivy, mothball) | Unresolved. | cinder_ivy §2; mothball §2, §4 | Explain stars where they appear, and track progress live. |
| C4 | screens | **The loot flow hides picks.** A second pick sat open behind PROCEED. MEND +2 HP showed no visible HP change (still 25/30). | 1 of 3 (mothball) | Resolved by the leave warning. MEND is unresolved. | mothball §5 Q2, confusion 25.8m, 26.2m | Show all pending picks on one sheet and tick HP when MEND applies. |
| C5 | combat | **END TURN on a losing turn needs a second press, with two different prompts.** Recurring PB-V2-005 C5. | 1 of 3 (cinder_ivy) | Resolved by a second press. | cinder_ivy §4, §7#5 0040 | One confirm with a stated reason. |
| C6 | screens | **Controller wording on keyboard.** The Options hint row reads A / B / Y, and both quit-confirm buttons show [A]. | 1 of 3 (cinder_ivy) | Not blocking. | cinder_ivy §4, §7#11 0439, #12 0045 | Show keyboard glyphs when the input is keyboard. |
| C7 | city | **The failed screen does not say Heat is capped**, so +6 at 94 read as a miscount. | 1 of 3 (cinder_ivy) | Unresolved. | cinder_ivy §3, confusion 49.6m, 0385 | Label "capped at 100 / PURGE". |
| C8 | screens | **The HQ hire flow is inconsistent after a wipe.** Breaker 2 was auto-filled once, and a manual free-rookie hire was needed the next time. | 1 of 3 (mothball) | Resolved by a manual hire. | mothball §3, §7#6 0166.png | Use one consistent flow and say which applies. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Deaths and HP attrition, all tester skill-limited.** **Deaths:** 16 in total. **Alignment:** 0.00 Perfects per turn for every tester, including expert mothball. **Failed to read or do:** soak, SET and printed wording (C1), PAY/PAC (C1), challenges (C3), and undo (B7). They mostly ended on the no-soak row. | all 3 | Combat skill table; cinder_ivy §2; mothball §1 | Observation only. Hold difficulty until a batch shows aligned play. |
| D2 | **Forced Adjuster or Elite rooms at low HP with no heal** (tester skill-limited). **Testers:** cinder_ivy at 7–19 HP, mothball at 8–10 HP three times, and saltlamp. **Heal:** REST at L4–L5, and the Kiosk is the only heal. Moved from PB-V2-005 B4/D2. | all 3 | cinder_ivy §3, §7#13 0033, 0336; mothball §2, §3; saltlamp §8 | (a) Keep as intended. (b) Guarantee a heal or REST before a forced Adjuster. (c) Offer an alternative branch per layer. (d) Reveal single-room layers earlier (C2). |
| D3 | **Heat spiral to 100 PURGE from repeated flatlines** (tester skill-limited). About +11–15 Heat per flatline. Both testers called Heat predictable. | cinder_ivy, mothball | cinder_ivy §3; mothball §3 | (a) Keep. (b) Signpost or add Heat cooling. (c) Revisit after aligned play. |
| D4 | **Site choice is minimal:** one T1 Site, and only Solace, the Standard home server and Breaker unlocked. Same as PB-V2-005 D4. | cinder_ivy, mothball | cinder_ivy §3; mothball §3 | (a) Keep for the early campaign. (b) An earlier second Site. (c) An earlier unlock. |
| D5 | **Card opinions are low evidence.** **Weak calls:** Nudge ×2, Pull, Spin 2, Shove, Spin; they come from no visible preview change (C1, M2). **Overpowered:** "Breaker ×2" is the op_picks field, not a card opinion. | cinder_ivy, mothball | Batch statistics; cinder_ivy §2; mothball §2 | Hold until an aligned batch. |
| D6 | **Length signals are confounded.** No netrun was completed, so "too short" means a wipe. | all 3 | Batch statistics | Re-ask once netruns complete. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | End-turn resolution | unreadable | motion/0008_combat_mid_turn.png, motion/0009_combat_mid_turn.png | A 2.8–3.4 s sequence of simultaneous ring changes, with a late damage cue and no HP cue at impact. Recurring PB-V2-005 M3. |
| M2 | Pull, Trigger, Spin played | unreadable | motion/0006_combat_turn_start.png, motion/0007_combat_mid_turn.png, motion/0010_combat_turn_start.png, motion/0036_combat_mid_turn.png | **Pull:** no unit travel. **Trigger:** no visible change. **Spin:** no readable rotation. **Nudge 2:** nothing seen (no sheet). Recurring PB-V2-005 M1, M2. |
| M3 | Continue on victory | glitch | motion/0022_combat_result.png | About 0.6 s of black, and the final frame is still black. It looks like a hang. Recurring PB-V2-005 M5. |
| M4 | Route confirm / Connecting to HQ | slow | motion/0005_map_choice.png | **Route confirm:** a black hold of about 0.7 s with only a SAVED tag. **Connecting to HQ:** static for about 0.8 s with no progress cue (no sheet cited). |
| M5 | Loot pick | unreadable (2 of 3 bursts) | motion/0023_reward_choice.png, motion/0030_reward_choice.png | No pick feedback, and blank faces (see B3). Recurring PB-V2-005 M8. |
| M6 | Wellness Kiosk popups | unreadable | motion/0026_event_choice.png | The popups overlap, the sign flips and the HP tick is late (see B10). |
| M7 | Fight won / lost | polish | motion/0013_combat_result.png, motion/0031_summary_or_end.png, motion/0037_combat_result.png, motion/0038_combat_result.png | The banners are static from frame 1. A ~0.8 s black gap follows a defeat. |
| M8 | Rest PATCH heal | polish | motion/0039_event_choice.png | No HP tween or number pop. |
| M9 | Intro → route map | polish | motion/0020_other.png, motion/0029_dialog_or_tutorial_text.png | Everything pops in at once, then the nodes appear piecemeal, with no focal point. |

## 6. What worked (keep)

- **Save:** Quit then Continue restored the HQ state exactly (cinder_ivy at 6.6m and 53m; saltlamp at Heat 11).
- **Heat feedback:** Heat is predictable. The Site card shows the flatline outcome, and the failed screen breaks down the gain (mothball, cinder_ivy).
- **Route overview (Z):** it showed where REST was and was useful for planning (cinder_ivy, mothball).
- **Loot pick motion:** the card flies to the deck counter, the counter ticks 13 → 14, and a Taken toast confirms (saltlamp, motion/0024_reward_choice.png).
- **Jack-in:** the route trace with terminal text and the glitch dissolve fit the theme (saltlamp, motion/0001_hq_or_city.png).
- **Readable warnings:** the red "every soak and SET loses" warning is clear (mothball), and the Options Controls tab lists every binding (cinder_ivy).

## 7. Proposed actions

1. **Slice items.**
   - **P1 bugs:** B1, B2, B3, B4.
     - Get a human repeat on B1 and B2 first.
     - Get a design confirmation of B4's intended trigger.
   - **P2 bugs:** B5, B6, B7, B8, B9, B10, B11.
   - **Clarity, by tester count:** C1, C2, C3, C4, C5, C6, C7, C8.
2. **Checkpoint items for the designer.**
   - **D2:** (a) keep, (b) a guaranteed heal before forced Adjusters, (c) an alternative branch per layer, or (d) an earlier layer reveal.
   - **D3:** (a) keep, (b) signpost or add Heat cooling, or (c) revisit after aligned play.
   - **D4:** (a) keep, (b) an earlier second Site, or (c) an earlier unlock.
   - **B4:** should a queued STORY RAID fire after a failed netrun?
   - **Observations only:** D1, D5 and D6.
3. **Next batch.**
   - **Experts:** keep an expert, but explicitly instruct alignment for Perfects. mothball, the expert, still landed 0.00, the third batch at 0.00.
   - **Bug-hunt focus:**
     - Log the preview against the landing to confirm whether PB-V2-005 B1 is fixed.
     - Re-test Quit and Continue mid-fight (unverified since PB-V2-004 B2).
     - Probe the soak-row overlap from B2.
   - **Motion:** keep the motion tester to re-judge M1–M3.
   - **Raids:** hold the raid-focused tester until a netrun completes and B4 is ruled on.
   - **Human repeats:** have a human repeat B1, B2, B5 and B8 on this build.