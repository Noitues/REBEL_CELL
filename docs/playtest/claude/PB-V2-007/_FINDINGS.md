# Playtest findings — PB-V2-007 · build 00f053c9fc0f0ac20adceb740028018d0daa3ec9 · 2026-11-01

> Synthesised from 1 Claude playtest report, its screen audit and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **No netrun was completed, for the fourth batch in a row.**
  - glasswing lost 14 operatives in about 15 starts and never left Site T1.
  - No raid played. Heat ended at 100 (PURGE).
  - The STORY RAID stayed queued from about Heat 26 onward (recurring PB-V2-006 B4).
- **The top complaint is that the preview cannot be read.**
  - It never shows where each unit lands or what the Adjuster will do (C1).
  - The tester felt fights were decided by turn 2–3.
- **Two listed moves were refused right after they were listed.**
  - Trigger at 14.7m and Strike on the Adjuster sector at 26.7m (B3).
  - Under GA1 these are gameplay bugs. Their repro needs the actions.log lines, which the report does not quote.
- **Perfects per turn were 0.00, so all 14 deaths and the HP attrition are tester skill-limited (§4).**
  - The tester never learned what slices, soak, SET, Heat or DOSE do (C1–C3).
- **Recurring from PB-V2-006:**
  - Preview vs result (B11 → B4)
  - Undo (B7 → B2)
  - Event not closing (B10 → B5)
  - STORY RAID (B4 → B6)
  - Fight cause and effect (C1)
  - Route map (C2 → C6)
  - Forced Adjuster rooms (D2)
  - Heat spiral (D3)
- **PB-V2-006 B1, B2, B5 and B8 are retired from this document under GA1.**
  - They were key, click and covered-control reports. Our own tools now check those.

| Metric | This batch | Previous (PB-V2-006) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 0 / 1 / 0 / 0 | 0 / 2 / 1 / 1 |
| Furthest progress | Site T1, 0 netruns completed, 0 raids. Heat 100 PURGE (glasswing). | Site T1, 0 netruns completed, 0 raids. Heat 100 PURGE (cinder_ivy). |
| Avg enjoyment (1–10) | 3.0 | 3.3 |
| Avg RNG fairness (1 fair – 5 cheated) | 4.0 (n=1) | 3.3 (n=3) |
| Bugs reported (deduplicated) | 6 (4 per the summary field, 7 rows in the log; the 3 cosmetic rows moved to §3) | 11 (32 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P2 | combat | **Escalate loops on the same turn-5 screen** in the Elite Adjuster fight. The fight only ended after the tester opened the pause menu. | glasswing | Elite ADJ fight, turn 5. Escalate was repeated at 5.6–6.1m. The act lines up to 6.1m are in actions.log. | glasswing §7#1, confusion 6.1m, 0058.png | single |
| B2 | P2 | combat | **UNDO and REWIND look unavailable after Pull,** so the play cannot be taken back. Recurring, linked to PB-V2-006 B7 and PB-V2-005 B9. | glasswing | Router fight, turn 3. Play Pull, then UNDO at 14.3m (actions.log to 14.3m). | glasswing §2, §7#2, confusion 14.3m, 0126.png | single (never resolved) |
| B3 | P2 | combat | **Listed moves are refused right after being listed.** <br>• **Trigger:** refused at 14.7m. <br>• **Strike:** refused on the Adjuster sector at 26.7m, with "the move list had changed". | glasswing | **Trigger:** actions.log to 14.7m. **Strike:** Adjuster fight, turn 3, Strike on the Adjuster sector, actions.log to 26.7m. The report does not quote move ids or the log lines; pull them from actions.log. | glasswing §4, §7#3, 0240.png | single (upgrade to confirmed when the log shows the refusal) |
| B4 | P2 | rules | **The preview disagrees with the result.** <br>• **Breaker 7 Router:** at 11 HP the preview read 0 on every line, and the tester won at 11 HP. <br>• **Breaker 11 Router:** the preview kept promising small losses, and the tester won at 6 HP (hp_lost 23). <br>The Clinic Gate case is told inconsistently: §2 says it read as a sure loss, §5 says 11 or 12 against a result of 12. Recurring PB-V2-006 B11 and PB-V2-005 B1. | glasswing | Breaker 7 Router at about 20m. Breaker 11 Router (time not given). Compare the preview against the HP in actions.log. | glasswing §2, §5 Q1 (no shot) | single (the tester was unsure) |
| B5 | P2 | screens | **The Night Shift event screen still offers help after the heal is taken.** Recurring pattern from PB-V2-006 B10 (Kiosk did not close). | glasswing | Take the Night Shift heal, then view the screen (41.3m). | glasswing §7#4, 0363.png | single |
| B6 | P2 | rules | **The queued STORY RAID never resolves.** It was queued from about Heat 26 to the end of the session. Recurring PB-V2-006 B4, which was P1 there with 3 testers in agreement and is still awaiting a ruling on the intended trigger. | glasswing | Queued from about Heat 26 through Heat 100. | glasswing §1, §3, §4 | single this batch (recurring, confirmed in PB-V2-006) |

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible). GA1 (designer 2026-11-01): testers play through game
moves, never clicks or keys, so there is no input class: a listed move that did nothing (NOTHING CHANGED)
or was refused right after it was listed is a gameplay bug; its repro is the session's moves log
(`actions.log`: the `act` lines up to it). Clicks, keys and hit areas are checked by our own tools.

Not reported, input class under GA1:
- The repeated in-game Quit confirm steps.
- The "done" signals ignored "before the time box". This is harness behaviour, not the game.

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | **The preview hides where hits land and what the Adjuster does.** <br>• **Breaks only:** it lists breaking slices and an HP number, but no landing sector per unit. <br>• **Adjuster:** its intent and lash target are never shown. <br>• **Outer ring:** hard to read. <br>• **No response:** the numbers barely moved when cards were played. <br>Recurring PB-V2-006 C1. | 1 of 1 | The whole session. Never resolved. | glasswing §2, §4, §5 Q1, Q3, §6 | Mark each unit's landing sector on the ring, show the Adjuster's intent, and update the preview visibly per play. |
| C2 | city | **Heat's effects are not explained.** <br>• **Adjuster at 75+:** the Adjuster runs every Router at Heat 75+, learned only from a run-end panel. <br>• **PURGE:** no visible consequence. <br>• **Readouts:** the Heat bands and "FRONT 5.5" are unexplained. | 1 of 1 | About 8 flatlines (seen at 27.2m). | glasswing §2, §3, §4, confusion 27.2m | Explain Heat thresholds before the first netrun and on the HQ Heat readout. |
| C3 | combat | **Slice effects, soak, SET and DOSE are not taught.** <br>• **SET:** rows often show identical numbers. <br>• **Soak:** shows saving 1 HP for a broken slice. <br>• **Slices and DOSE:** their effects are never explained. <br>Recurring PB-V2-006 C1. | 1 of 1 | Never resolved. The tester defaulted to the no-soak row. | glasswing §2, §3, §5 Q2 | Lexicon entries, and a reason shown when SET rows tie. |
| C4 | combat | **Card and Firmware text omits what it affects.** <br>• **Spin and Twist:** the text does not say which sectors get hit. <br>• **Rest rewire:** the Firmware list gives no effects. <br>The tester picked Pull instead of Spin or Twist. | 1 of 1 | Never resolved. | glasswing §2, confusion 35.2m, 36.2m | Name the affected sectors, and show each Firmware's effect. |
| C5 | city | **The route map is hard to read.** <br>• **Numbers:** only 1–2 nodes are numbered. <br>• **Icons:** the legend icons are tiny. <br>• **Raid tag:** the "STORY RAID after this netrun" tag is easy to miss. <br>Recurring PB-V2-006 C2. | 1 of 1 | Not resolved. | glasswing §4, §7#5, 0320.png, 0323 | Number every pickable room, enlarge the icons, and make the raid tag prominent. |
| C6 | screens | **Mainframe shop cues are cryptic.** The red price locks, the "Top 3 ONLY" scrawl and stray Bulwark text are unclear. | 1 of 1 | Not resolved. | glasswing §4, §7#6, 0319.png | Give a plain affordability label and remove the stray text. |
| C7 | screens | **The main menu shows BREACH locked with no reason,** and the BREACH and OVERTHROW stickers are unlabeled. | 1 of 1 | Not blocking. | glasswing §7#7, 0002.png | Show the unlock condition and label the modes. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Deaths and HP attrition are tester skill-limited.** <br>• **Record:** 14 deaths, 11 wins in 33 fights, 14.1 average HP lost, and 0.00 Perfects per turn. <br>• **Failed to read or do:** landing sectors and Adjuster intent (C1), Heat thresholds (C2), slices, soak, SET and DOSE (C3), and Spin/Twist and Firmware effects (C4). <br>• **Play pattern:** the tester mostly ended on the leftmost no-soak row. | glasswing | Combat skill table; glasswing §2, §5 Q2 | Observation only. Hold difficulty until a batch shows aligned play. |
| D2 | **Forced Adjuster or Elite rooms, tester skill-limited.** <br>• **Layers:** L2 and L3 offered only Adjuster fights. <br>• **Low HP:** an Elite at 18 HP, and at 6 HP after a Cache. <br>Recurring PB-V2-006 D2. | glasswing | glasswing §2, §3 RNG, §6 | (a) Keep as intended. (b) Guarantee a heal or REST before a forced Adjuster. (c) Offer an alternative branch per layer. (d) Reveal single-room layers earlier. |
| D3 | **Heat spiral to 100 PURGE, tester skill-limited.** About +11 Heat per flatline. PURGE had no visible consequence beyond the Adjuster. Recurring PB-V2-006 D3. | glasswing | glasswing §3 | (a) Keep. (b) Signpost or add Heat cooling. (c) Give PURGE a visible consequence. (d) Revisit after aligned play. |
| D4 | **Permadeath stakes.** The tester said the free rookie after each wipe "removes the stakes". | glasswing | glasswing §3 | (a) Keep free rookies. (b) Add a cost or limit to RECOVER. (c) Revisit once netruns complete. |
| D5 | **Mainframe prices were out of reach.** The tester had 32 Cycles against prices of 54–70. Schematics went to 0 after a Field Kit. | glasswing | glasswing §2, §3 | (a) Keep. (b) Revisit the economy once netruns complete. |
| D6 | **Card opinions are low evidence.** <br>• **Overpowered:** the summary lists Strike, Scorch and Pull, but §2 says "none seen" (these were simply the most picked). <br>• **Weak:** soak, Spin and Twist are tied to C3 and C4. <br>• **Length:** "too short" means a wipe. | glasswing | Batch statistics; glasswing §2, §3 | Hold until an aligned batch completes netruns. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Card played in a fight | tester note (no motion judge this batch) | none | Previews did not visibly respond to plays, and cards "felt weightless". This is consistent with PB-V2-006 M2, so re-judge with a motion tester. |

## 6. What worked (keep)

- **Healing events:** Wellness Kiosk, Unlicensed Medbay and Night Shift were clear and the best part of the session (glasswing).
- **Intro:** the intro cityscape is moody and atmospheric (glasswing).
- **After-wipe hire:** the HQ step to hire a free rookie via RECOVER was easy to find (glasswing).
- **Preview when checked:** the preview matched in some cases, such as Router 22→14 and Adjuster 2→0 (glasswing).

## 7. Proposed actions

1. **Slice items.**
   - **P2 bugs:** B3, B4, B1, B2, B5 and B6.
     - **B3:** pull the actions.log lines for 14.7m and 26.7m to confirm the refusal and get move ids.
     - **B6:** escalate if it stays unruled, since it was P1 in PB-V2-006.
   - **Clarity:** C1, C2, C3, C4, C5, C6, C7.
2. **Checkpoint items for the designer.**
   - **D2:** (a) keep, (b) a guaranteed heal before forced Adjusters, (c) an alternative branch per layer, or (d) an earlier layer reveal.
   - **D3:** (a) keep, (b) signpost or add Heat cooling, (c) a visible PURGE consequence, or (d) revisit later.
   - **D4:** (a) keep free rookies, (b) a cost or limit on RECOVER, or (c) revisit later.
   - **D5:** (a) keep, or (b) revisit the economy after completed netruns.
   - **B6:** should a queued STORY RAID fire after a failed netrun?
   - **Observations only:** D1 and D6.
3. **Next batch.**
   - **Mix:** return to 3+ testers, including an expert instructed to align for Perfects. This is the fourth batch at 0.00.
   - **Motion:** add a motion tester to judge card-play feedback (M1).
   - **Bug-hunt focus:**
     - Log the preview against the landing on every turn (B4).
     - Have testers quote the actions.log lines for any refused or NOTHING CHANGED move (B3).
     - Re-test UNDO and REWIND after Pull (B2).