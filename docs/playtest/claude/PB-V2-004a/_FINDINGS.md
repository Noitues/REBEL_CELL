# Playtest findings — PB-V2-004a · build 8ce2fb879cb0e4bd81e88da4bdf0753ba87ccd07 · 2026-10-31

> Synthesised from 1 Claude playtest report, its screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- One novice tester (nullpoint, pacing focus) stalled on Router turn 5 of the first netrun (T1 Clinic Gate) and abandoned after 10 minutes. 0 netruns were completed.
- The stall took about 6 of the 10 minutes. The tester saw no visible response from SET NEXT or the soak buttons over about 70 presses, and END TURN was flagged as a loss at 4 HP. Input is simulated, so this needs a human repeat before it is treated as a soft-lock.
- The main cost was clarity. The tester never learned what SET, soak or the "lands in 2 turns" line mean, and could not read the truncated sector names (REPA, BURS, SHIE, TURR).
- The title screen showed no TUTORIAL entry, although the tester's brief said there would be one.
- No combat skill data exists (no FIGHT lines). The HP attrition to 4 HP is tester skill-limited.
- Trend vs previous batch: no previous batch was provided.

| Metric | This batch | Previous (none) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 1 / 0 / 0 / 0 | — |
| Furthest progress | Netrun 1, Router fight turn 5 (T1), abandoned | — |
| Avg enjoyment (1–10) | 2.0 (n=1) | — |
| Avg RNG fairness (1 fair – 5 cheated) | 3.0 (n=1) | — |
| Bugs reported (deduplicated) | 2 (1 bug, 1 missing entry point; the route-map item is clarity, see C3) | — |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | combat | SET NEXT chips (+0/+1/+2) and the soak / no-soak buttons gave no visible response on Router turn 5. The preview never changed and END TURN stayed flagged as a loss. A pause/resume and a quit + Continue did not change this, so progress was blocked. | nullpoint | T1 Clinic Gate, Router fight, turn 5 at 4 HP. From 3.0m to 9.5m: press SET NEXT +0/+1/+2, the soak lines, no-soak and END TURN. Only +1 stayed highlighted. | nullpoint §4 Controls, §7 #1. Shots 0019–0105 | unconfirmed-input (single tester; no one got past these controls. It may also be a real mechanic the tester did not grasp, see C1) |
| B2 | P2 | screens | No TUTORIAL entry on the title screen. The MORE panel lists only Campaign Slots, Codex, Stats, Options and Quit. | nullpoint | 0.8m: open the title screen, then open MORE. | nullpoint §4 Info outside combat, §7 #2. Shot 0003 | single (check whether the tutorial exists in this build or the brief was wrong) |

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | The tester never learned what SET NEXT and soak do, could not compare soak lines, and could not tell what breaking a slice costs. "Lands in 2 turns" and the step strip were unread. | nullpoint (1/1) | ~6 min on turn 5. Never resolved. | nullpoint §2 Waves, §2 Card text, §7 confusion 2.5m / 2.6m / 3.0m | Give each control in-context explanations in plain language, and show a visible preview change when SET or soak is pressed |
| C2 | combat | Sector names are truncated (REPA, BURS, SHIE, TURR). The forecast text is small, dim and dense. | nullpoint (1/1) | Contributed to the turn 5 stall | nullpoint §2 Card text, §4 Info in combat | Use full or legible labels and give the forecast more contrast and size |
| C3 | city | All route-map nodes look alike, so room types cannot be told apart. The ADJ tag cannot be read, and the legend is collapsed. | nullpoint (1/1) | No time lost; it did not change the route. | nullpoint §3 map, §2 Adjuster, §7 #3. Shots 0009, 0010 | Make node types distinct and explain ADJ, either with a legend that is open by default or a tooltip |
| C4 | screens | The boot terminal prompt lists no controls. The Space: SKIP prompt on the intro is tiny and easy to miss. | nullpoint (1/1) | Resolved at 1.6m when the skip prompt was found. | nullpoint §5 Q2, §7 confusion 1.6m | Show a control hint on the boot prompt and make the skip prompt larger |
| C5 | city | The "STORY RAID after this netrun" tooltip was not understood. | nullpoint (1/1) | No time lost | nullpoint §3 Heat | Reword the tooltip in plain language |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | Tester skill-limited: by turn 4 every soak line showed HP -13, and by turn 5 the tester was at 4 HP with no safe line. The tester is a novice with no FIGHT lines and gave no sign of aligning for Perfects. What the tester failed to read or do: SET, soak, slice forecasts and sector names (C1, C2). | nullpoint | nullpoint §3 RNG, §6 Biggest frustration | Can a turn legitimately reach a state where every option loses? Options: (a) accept it as a skill outcome; (b) always offer one surviving line; (c) warn the player earlier, before the position becomes unwinnable. |
| D2 | Pacing: the netrun was rated too long, but the length came from the single stalled turn. Turns 1–4 took about 1 minute. | nullpoint | nullpoint §3 Pacing, §5 Q1 | Treat this as a symptom of B1/C1, not of netrun length? Options: (a) re-measure after the fixes; (b) also review the intro and boot length (C4). |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Cityscape intro and boot splash | felt slow (tester opinion) | none | The tester most wanted to skip these transitions. No motion tester was in this batch. |
| M2 | Pressing a SET NEXT chip or a soak button | no feedback | none (shots 0019–0105) | No click feedback; only the +1 chip highlight was seen. |

## 6. What worked (keep)

- The route map's look and its "pick a room, then CONFIRM" instruction were clear (nullpoint).
- The first four combat turns moved quickly, in about 1 minute (nullpoint).

## 7. Proposed actions

1. Slice items: first, B1 (P1), after a human repeat of the turn 5 inputs; then B2, C1, C2, C3, C4, C5.
2. Checkpoint items for the designer:
   - D1: should a turn be allowed where every line loses? Options: accept / guarantee one surviving line / warn earlier.
   - D2: re-measure pacing after B1 and C1 are fixed? Options: re-measure only / also trim the intro and boot.
3. Next batch:
   - Run 3+ testers across tiers, including an intermediate or expert who logs FIGHT lines, to see whether anyone gets past SET and soak.
   - Add a motion tester.
   - Have one human repeat B1 on the same campaign code: RC1-solace-0-1-home_standard-breaker.