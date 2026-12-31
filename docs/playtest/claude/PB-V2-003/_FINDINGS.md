# Playtest findings — PB-V2-003 · build 3dc8fe70d2e92c70647381cccfd93b470fe8abe4 · 2026-10-30

> Synthesised from 5 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **Progress regressed from PB-V2-002.**
  - No tester completed a netrun (previous batch: up to 5). Nobody got past Site T1 and nobody reached a raid.
  - Four testers ran out of time (INCOMPLETE). deadreckon abandoned on a route-map soft-lock.
  - Enjoyment fell to 2.6 (previous 3.2).
- **Input and navigation still eat the session.**
  - The SET panel ignored clicks for 5 of 5 testers. For cinder_ivy it soft-locked two fights.
  - The route-map CONFIRM stayed greyed or loaded the wrong room for 3 testers. This recurs from PB-V2-002 B2.
  - Quit failed for 3 testers.
- **No tester understood the fight.**
  - Tower, ring, slice, SET NEXT, printed, soak, PAY/PAC and ADJ are never defined. Codex search for "tower" and "printed" returns 0 results.
  - The end-turn lethal warning was wrong several times (2 testers).
  - Heat jumps (+11 per flatline, up to 100 for openloop) were unexplained for all 5 testers.
- **Every tester landed 0.00 Perfects per turn.** All 20 deaths, the HP attrition and the Heat spiral are tester skill-limited (§4).
- **Recurring from PB-V2-002:**
  - Missing title TUTORIAL (B4, 3 testers again)
  - Route CONFIRM (B2)
  - Preview not moving with SET (B6)
  - Blank loot faces (B7)
  - Dead clicks and Quit (B1)
  - Esc opening pause (B11)
  - Route map (C1), Heat (C3), fight vocabulary (C5), clipping (C6), REWIND greyed (C8)
- **Not testable this batch:** the raid items (PB-V2-002 B10, B13, C2, D3) and 0-living (B8), because no tester reached a raid. The Heat HUD lag (B5) was not clearly re-reported. deadreckon's "Loot said Heat added 0" (§5 Q1) may be a recurrence.

| Metric | This batch | Previous (PB-V2-002) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 3 / 2 / 0 / 0 | 2 / 2 / 1 / 1 |
| Furthest progress | Site T1, 0 netruns completed, 0 raids. Most netruns started: openloop 10 | Site T1, up to 5 netruns completed, up to 3 raids survived |
| Avg enjoyment (1–10) | 2.6 | 3.2 |
| Avg RNG fairness (1 fair – 5 cheated) | 3.4 | 3.4 |
| Bugs reported (deduplicated) | 12 (45 raw) | 14 (67 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | combat | **The SET NEXT chips and wheel ignore clicks.** Q, W and E only move the highlight. cinder_ivy was soft-locked twice with END TURN warning of a loss. For gridlock, SET NEXT later jumped to +2 on its own, so the input was lost or delayed. Part of recurring PB-V2-002 B1. | cinder_ivy, byte_rat, openloop, gridlock, deadreckon | **cinder_ivy:** Adjuster turn 4, ~50 clicks (19.2–30.7m); first run 9.6m; third run turn 3 at HP 4 (39.1–40.6m). **byte_rat:** 5.8m, 25.0m, 27.8m, 43.7m. **openloop:** 3.5–3.9m, 49.1m. **gridlock:** 57.0–57.8m, 59.9–60.1m. **deadreckon:** random SET clicks, §2. | cinder_ivy §7#4 0235.png, #5 0115.png, #7 0449.png; byte_rat §7#3 0071.png; openloop §7#1 0025.png; gridlock §7#8 0389.png, 0418.png; deadreckon §2 | unconfirmed-input. P1 because it blocked progress. Needs a human repeat. |
| B2 | P1 | city | **The route-map selection, side panel and CONFIRM disagree.** **Grey CONFIRM:** stays greyed after 20+ clicks (deadreckon soft-lock). **Snap-back:** the selection snaps to Elite L3 while the panel says Clinic Gate, and CONFIRM reads "Elite fight" and loads the Elite at 19 HP. **Wrong node:** a lower-left node click enters the Elite. **No confirm step:** the map loops, then a fight starts with no confirm. Recurring PB-V2-002 B2. | deadreckon, gridlock, cinder_ivy | **deadreckon:** 34.0–45.0m; earlier loops at 5.4–8.5m, 14–18m, 22.7–24.7m. **gridlock:** netrun 2 layer 3, ~11–39m; later at 50–51m. **cinder_ivy:** 4.9–6.3m, 36.2–37.5m. | deadreckon §7#1 0273–0311, #2 0055–0064; gridlock §7#1 0122, 0163, 0187, #2 0297, 0298; cinder_ivy §7#3 0063.png, #6 0404.png | **Panel/label mismatch and wrong room loaded:** confirmed (gridlock and cinder_ivy agree on state changes without a valid confirm). **Grey CONFIRM after a click:** unconfirmed-input, because it took at other times. |
| B3 | P1 | rules | **The end-turn "ends the fight" warning is wrong.** Every soak row is previewed as lethal, but the player survives. At other times the same warning was correct. | openloop, gridlock | **openloop:** 15.0m (15 HP, rows -7/-6, ended on 10 HP and won); 38.7m, 56.2m, 61.3m (survived at 7–13 HP). It was correct at 40.8m, 49.8m and 59.1m. **gridlock:** Elite turn 2 at 13 HP showed -6/-7 lethal, and HP stayed 13 into turn 3 (54–56m). | openloop §2, §5 Q1; gridlock §2, §7#9 0357, 0358 | confirmed (2 testers agree) |
| B4 | P1 | rules | **The end-turn preview does not change when SET changes.** It shows the same "loses the fight" and HP line for every SET value. Recurring PB-V2-002 B6. | byte_rat, deadreckon, openloop | **byte_rat:** turns 2–3 at 4 HP, then 1 HP (28.4–43.6m). **deadreckon:** SET +1/+2 with no warning change (§2). **openloop:** could not see what SET changed (§2). | byte_rat §2, §7#8 0341.png, 0405, 0530–0533; deadreckon §2; openloop §2 | confirmed (3 agree). May be masked by B1. A dev check is needed on whether the line should move. |
| B5 | P1 | screens | **No TUTORIAL entry on the title screen.** It is absent from both the title and MORE. Recurring PB-V2-002 B4. | byte_rat, cinder_ivy, gridlock | Open the title screen and check MORE (byte_rat and cinder_ivy at 0.5–1.1m). | byte_rat §7#1 0004.png; cinder_ivy §7#1 0004.png; gridlock §1 | confirmed |
| B6 | P1 | screens | **Quit does not close the game.** **openloop:** the Quit/Save & quit confirm reappeared dozens of times, then the game closed and restarted by itself, and the loop repeated. **gridlock:** title QUIT and its confirm gave no response. **byte_rat:** QUIT confirm ignored click and A; Tab then Enter worked. Recurring PB-V2-002 B1 (quit part). | openloop, gridlock, byte_rat | **openloop:** 64.7–70.1m. **gridlock:** 61.2–65.6m. **byte_rat:** 44.4–44.7m. | openloop §7#5 0659.png; gridlock §7#12 0480, 0491; byte_rat §7#9 0556.png | **Dialog loop and auto-restart:** confirmed (openloop). **Ignored clicks:** unconfirmed-input. |
| B7 | P2 | combat | **Clicks on cards, card targets, soak rows, tower targeting and END TURN are ignored.** Number keys and Space usually worked as a fallback. | byte_rat, gridlock, openloop, deadreckon | **byte_rat:** Strike target 14.1m; soak rows 40.7–40.8m. **gridlock:** 7.5–7.7m, 44.9–46.4m. **openloop:** Nudge/Spin on the tower at 44–46m; END TURN at 49.1m. **deadreckon:** Adjuster turn 4 at 19.4–20.2m. | byte_rat §7#4 0497.png, #5 0170.png; gridlock §7#5 0067, 0254, 0274; openloop §7#2 0437.png, #4 0476.png; deadreckon §7#6 0147 | unconfirmed-input (needs a human repeat) |
| B8 | P2 | screens | **Menu and event clicks are ignored before taking.** JACK IN needed 3–5 clicks. CREW gave no response. The Wellness Kiosk option ignored clicks (key 1 worked). Recurring PB-V2-002 B1. | deadreckon, gridlock, cinder_ivy, openloop | **deadreckon:** JACK IN at 0.7–1.1m, 9.8–10.0m, 20.7–21.0m; CREW at 26.2–27.0m. **gridlock:** JACK IN at 1.6–2.2m and 34.7–35.0m; Kiosk at 10.8m. **cinder_ivy:** JACK IN at 1.6m. **openloop:** Kiosk at 7.9m. | deadreckon §7#3 0013/0086/0162, #4 0207–0214; gridlock §7#3 0042, 0173, #4 0094; cinder_ivy §7#2 0017.png; openloop §7#3 0057.png | unconfirmed-input (every control eventually responded) |
| B9 | P2 | screens | **The loot sheet shows blank card faces.** It also shows a "drag onto CARDS" tooltip (drag is not available), a "+1 = 74" note against 13/14 cards, and a "x1 CARD TAKEN" banner before any pick. Recurring PB-V2-002 B7. | cinder_ivy, deadreckon, openloop, gridlock | **cinder_ivy:** 4.5m, 17.6m, 34.1m. **deadreckon:** 12.0m, 12.3m. **openloop:** after wins at 15.4m, 24.7m, 47.4m. **gridlock:** 8.8m. | cinder_ivy §7#8 0182.png; deadreckon §7#5 0104, 0107; openloop §7#6 0360.png; gridlock §7 confusion | confirmed |
| B10 | P2 | combat | **Trigger is armed but Scorch targets are listed** (~10 min lost). Later, Trigger was missing from the hand with no reason given. | gridlock | 40.1–40.8m; Elite turn 2 at 51.6–55.5m. | gridlock §7#6 0194, 0204, #7 0304, 0348 | single |
| B11 | P2 | combat | **Esc in a fight opens the pause menu** instead of disarming the card. Recurring PB-V2-002 B11. | gridlock, cinder_ivy | In a fight with a card armed, press Esc. | gridlock §4; cinder_ivy §4 | confirmed |
| B12 | P2 | rules | **Two HP values on the route map:** the top bar shows 16/30 and the panel shows 19/30 (they matched later). Related to recurring PB-V2-002 B3. | gridlock | 11.0m. | gridlock §7#10 0096 | single |

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible) · unconfirmed-input (a click or drag that "did
nothing": posted input is not a real mouse; needs a human repeat before any fix).

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | city | **Heat and its triggers are unexplained.** **Jumps:** +11 per flatline (openloop reached 100, PURGE). **Undefined terms:** STORY RAID, FRONT, R0, "D 0". **Warning shown too late:** the flatline cost was noticed only after it hit (deadreckon). The Kiosk +2 is in fine print. Recurring PB-V2-002 C3. | 5 of 5 (deadreckon, openloop, byte_rat, gridlock, cinder_ivy) | Never resolved. cinder_ivy found the "+11 on flatline" note clear. | deadreckon §3, §5 Q1 (0202); openloop §3; byte_rat §3, §7 confusion 18.2m; gridlock §4; cinder_ivy §3, §7#9 0121.png | Show the Heat delta on JACK IN and in every result. Define STORY RAID, FRONT and R0 in the HUD and the Codex. |
| C2 | combat | **Fight vocabulary is never taught.** **Undefined terms:** tower, ring, slice, sector, SET NEXT / THIS END / THEN, printed, soak (Burst/Shield/Turret/Repair), PAY/PAC, "END TURN asks twice", the ADJ slice. **Codex:** search for "tower" and "printed" returns 0. **Small text:** the hand text is unreadable at 1280×720. Recurring PB-V2-002 C5. | 4 of 5 (byte_rat, cinder_ivy, openloop, deadreckon) | byte_rat ~18 Codex loops and ~25 min on SET. cinder_ivy ~3 min on SET. Never resolved for any tester. Only the fight log helped (byte_rat ~10m). | byte_rat §5, §7#6 0060.png, 0446, 0448; cinder_ivy §2, §7 confusion; openloop §2, §5 Q3; deadreckon §2 | Add a one-line definition per term on the first-fight screen. Add Lexicon entries for each term. Ties to B5. |
| C3 | city | **The route map does not label its risks.** **Elite/ADJ:** rooms read as plain fights, and the ADJ flag is hard to parse. **Clinic Gate:** reads as a heal but is a fight. **REST:** not found or far away. **Room numbers:** "press its number" but none are readable. **Legend:** too dense. Recurring PB-V2-002 C1. | 5 of 5 (openloop, byte_rat, cinder_ivy, gridlock, deadreckon) | openloop died in an unrecognised Elite (resolved after the loss). byte_rat never found REST. | openloop §3, §7 confusion 9.2m; byte_rat §3, §7 confusion 19.0m; cinder_ivy §2; gridlock §4; deadreckon §4 | Use plain ELITE/ADJUSTER and HEAL labels. Show visible room numbers. Rename or tag Clinic Gate. |
| C4 | combat | **No visible feedback when a card or target lands.** **Hand:** the hand changes and the card is lost track of. **Targets:** no change when one is armed. **Brace:** seemed not to stop a hit. **Soak rows:** read identical. Related to PB-V2-002 M1. | 4 of 5 (byte_rat, cinder_ivy, openloop, deadreckon) | openloop never resolved Brace (3.1m) or the flat soak rows (13.6–14.4m). | byte_rat §4; cinder_ivy §4; openloop §2, §5 Q2, §7 confusion; deadreckon §4 | Add a hit marker per slice and a preview delta after each play. Re-judge with a motion tester. |
| C5 | screens | **Clipping and small text.** **Setup:** START is hidden at the top right of a cut-off setup panel. **Fight:** preview rows are clipped on the right, and ring numbers are tiny. **Labels:** the HEAT label is overlapped by its numeral. **Pause menu:** Abandon Run sits next to Quit. Recurring PB-V2-002 C6. | 4 of 5 (byte_rat, openloop, gridlock, cinder_ivy) plus deadreckon (tiny rings) | byte_rat spent minutes finding START. | byte_rat §7#2 0018.png; openloop §2 (6.1m); gridlock §4, §7#13 0426; cinder_ivy §7#9 0121.png; deadreckon §4 | Do a layout pass at 1280×720. Keep START in view. Separate Abandon Run from Quit. |
| C6 | combat | **REWIND is greyed or does nothing, with no reason given.** Recurring PB-V2-002 C8. | 2 of 5 (cinder_ivy, gridlock) | Unresolved. Z did undo a Pull for gridlock. | cinder_ivy §2; gridlock §2 | Give a reason when greyed. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Deaths and HP attrition, all tester skill-limited.** **Deaths:** openloop 10, deadreckon 5, gridlock 3, cinder_ivy 2, byte_rat 0. **Alignment:** every tester landed 0.00 Perfects per turn. **Failed to read or do:** SET (C2, B1, B4), soak (C2, C4), tower turning (C4), ADJ and Elite flags (C3), the lethal preview (B3). | all 5 | Combat skill table; §1 of every report | Observation only. Hold difficulty until a batch shows aligned play. |
| D2 | **Low HP with no heal before forced or unrecognised Adjuster elites** (tester skill-limited). Recurring PB-V2-002 D2. | openloop, byte_rat, gridlock, deadreckon | openloop §3, §6; byte_rat §3; gridlock §6; deadreckon §1 | (a) Keep. (b) Guarantee a heal before a forced elite. (c) Reveal elites earlier (ties to C3). |
| D3 | **Heat climbs +11 per flatline into a spiral** (to 100 PURGE for openloop). Tester skill-limited, because it is driven by deaths. | openloop, deadreckon, gridlock, cinder_ivy | openloop §3; deadreckon §3; gridlock §3; cinder_ivy §1 | (a) Keep, and fix the clarity first (C1). (b) Cap or decay the flatline Heat cost early in the campaign. (c) Revisit after an aligned batch. |
| D4 | **New runs start at low run HP** (cinder_ivy at HP 5, openloop "every new run at low HP"). It is unclear whether this is intended. | cinder_ivy, openloop | cinder_ivy §3; openloop §6 | Is run HP meant to carry over to a fresh rookie? (a) Yes, and say so on JACK IN. (b) No: a dev check for a bug. |
| D5 | **Challenges (stars) steered nobody's play.** | all 5 | §2 of each report | (a) Keep as optional. (b) Surface them in the fight HUD. (c) Hold until C2 is fixed. |
| D6 | **Card opinions are low evidence.** "Breaker overpowered" ×4 is the op_picks field naming the only class played. Weak picks: Pull (gridlock), Nudge, Spin and Twist (openloop), tied to C4 feedback. | gridlock, openloop | gridlock §2; openloop §2 | (a) Hold until an aligned batch. (b) Review the feedback on Pull and Nudge first. |
| D7 | **Length signals are confounded.** Netrun "too long" ×3, mostly from stalls (B1, B2). Campaign "too long" ×3, but nobody reached the end. | all 5 | Batch statistics; cinder_ivy §5 Q1 | Re-ask after the P1 fixes. No tuning now. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Post-fight transition to the loot sheet or map | polish (report-based) | none (no motion tester this batch); shots gridlock 0278, 0421; openloop 0360.png | The screen goes near-black for a while after a win, and CONTINUE is greyed. cinder_ivy wanted to skip it (§5 Q2). |
| M2 | Card play onto the wheel | not re-judged | none | PB-V2-002 M1 is still open. See C4. |

## 6. What worked (keep)

- **Writing and fiction:** the Codex and Lexicon write-ups, the city signs and the cyberpunk look (byte_rat, cinder_ivy).
- **Wellness Kiosk:** a clearly priced choice of +10 HP for +2 Heat (gridlock, openloop, deadreckon).
- **Readable combat text:** the fight log (byte_rat), Brace's card text (cinder_ivy), and the won/lost banners (openloop).
- **Free rookie after a wipe:** a gentle recovery (gridlock, deadreckon, openloop).
- **HQ market tooltips** (gridlock).

## 7. Proposed actions

1. **Slice items.**
   - **P1 bugs:** B2, B3, B4, B5, B6, B1.
     - Get a human repeat before fixing B1, the grey-CONFIRM half of B2, and the click half of B6.
     - Check whether B4 survives once B1 is fixed.
   - **P2 bugs:** B7 and B8 (human repeat), then B9, B10, B11, B12.
   - **Clarity, by tester count:** C1, C3, C2, C4, C5, C6.
2. **Checkpoint items for the designer.**
   - **D2:** (a) keep, (b) guarantee a heal, or (c) earlier elite reveal.
   - **D3:** (a) keep with clarity, (b) soften early flatline Heat, or (c) revisit later.
   - **D4:** is run HP meant to carry over to the rookie?
   - **D5:** (a) keep challenges optional, (b) put them in the HUD, or (c) hold.
   - **D6:** (a) hold, or (b) review the feedback first.
   - **Observations only:** D1 and D7.
3. **Next batch.**
   - Restore the title TUTORIAL (B5) and rerun the onboarding focus.
   - Add an expert tester instructed to align for Perfects, so difficulty can be read.
   - Restore the motion tester, to judge M1/M2 and C4.
   - Add a navigation-focused tester to verify B2.
   - Have a human repeat B1, B7, B8 and the Quit path on the same build.