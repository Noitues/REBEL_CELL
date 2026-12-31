# Playtest findings — PB-V2-005 · build 50288b46de20fd589b71020e581bcc2efdafb91a · 2026-11-01

> Synthesised from 3 Claude playtest reports, their screen audits and motion judgements
> (docs/process/05_CLAUDE_PLAYTESTER.md §9). Every finding names the testers who hit it and the
> evidence (report section, shot or contact sheet). Ingest per doc 04 §3: bugs and clarity items
> become slice items; balance and design items go to the checkpoint for the designer's ruling.

## 1. Headline

- **No progress again. No tester completed a netrun** (same as PB-V2-004).
  - Testers lost 27 operatives in total: halfmoon 6, softcrash 11, static_fox 10.
  - Everyone stayed on Site T1, and no raid played. A STORY RAID was only ever queued.
  - softcrash and static_fox both ended at Heat 100 (PURGE).
  - The raid-focused tester (static_fox) never reached a raid, so the raid focus is untested.
- **The end-turn preview still contradicts what lands.**
  - All 3 testers reported it.
  - It recurs from PB-V2-004 B1 and is the single biggest reason fights feel unfair.
- **Fights are still played blind.**
  - Soak, SET, "printed" and the THIS END strip are not taught.
  - The motion tester confirms that Strike, Brace and Trigger show no hit or block, and that the end-turn playout fires everything at once.
- **Every tester landed 0.00 Perfects per turn.** All deaths, HP attrition and Heat spirals are tester skill-limited (§4).
- **Recurring from PB-V2-004:**
  - Preview (B1 → B1)
  - Soak and SET rows ignoring input (B4 → B2)
  - Quit input (B5 → B3)
  - Blank loot faces (B6 → B5)
  - Esc with a card armed (B10 → B6)
  - Kiosk readout (B8 → B7)
  - Route-map single room (B3 → B4)
  - Keyboard gaps (B12 → B8)
  - Fight vocabulary (C1)
  - Heat (C3)
  - Rewind (C5)
  - Motion M1–M3, M8
- **Not re-reported:**
  - Continue failing to restore a netrun (B2). halfmoon's Continue from the title restored HQ correctly, but nobody re-tested Continue mid-fight.
  - The stale title Continue line (B7).
  - The JACK IN first press (B9).
  - Hand-arming highlight (B11).

| Metric | This batch | Previous (PB-V2-004) |
|---|---|---|
| Testers (novice / intermediate / expert / motion) | 0 / 3 / 0 / 1 (the motion tester, halfmoon, is intermediate) | 2 / 2 / 0 / 1 |
| Furthest progress | Site T1, 0 netruns completed, 0 raids. Heat 100 PURGE (softcrash, static_fox). | Site T1, 0 netruns completed, 0 raids. Heat 100 (byte_rat, deadreckon). |
| Avg enjoyment (1–10) | 3.3 | 3.0 |
| Avg RNG fairness (1 fair – 5 cheated) | 4.0 (n=2) | 4.0 (n=4) |
| Bugs reported (deduplicated) | 10 (28 raw) | 12 (48 raw) |

## 2. Bugs (→ slice items; P1 = fix before the next gate, P2 = next slice)

| ID | Sev | Area | Bug | Testers | Repro (from the reports) | Evidence | Confidence |
|---|---|---|---|---|---|---|---|
| B1 | P1 | rules | **The end-turn preview contradicts the real outcome.** **Self-contradiction:** "run HP 0 now, 3 next turn" at 3 HP. **Flips:** lethal ↔ -1 in one fight, and HP 0 ↔ -3 all fight. **Under-reports:** -1 on every row while 5–7 HP is lost per turn. **Static:** stays at about -13 whatever is played. **Rows vs total:** a Nudge preview says HP 0 while the rows say -3. **Turn counter:** reads TURN 4 on turn 3. Recurring PB-V2-004 B1. | softcrash, static_fox, halfmoon | **softcrash:** 34.0–34.5m at 3 HP. Adjuster fight at 39.8–40.3m. **static_fox:** Elite Adjuster, Breaker 9 (46.4–47.1m). Breaker 4 Router (16.4–17.3m). Breaker 1 turn 4 (4.6–5.1m). Nudge on turn 1 (0224). **halfmoon:** "previews contradicted themselves" (summary). | softcrash §2, §7#3 0302, #4 0360, 0320; static_fox §2, §7#1 0026, 0126, 0376, 0224; halfmoon §4#2, §8 | confirmed (3 agree) |
| B2 | P2 | combat | **Soak and no-soak rows ignore the first press.** SET chips do not respond reliably, and 1–6 only "sometimes" work. | softcrash, static_fox, halfmoon | **softcrash:** 44.6m, 52.0m, 55.4m. 0218–0225 took about 8 steps. **static_fox:** 9.3–9.8m, 40.5m. **halfmoon:** soak row presses gave no visible reaction. | softcrash §4, §5 Q2, §7#6 0397; static_fox §4, §7#2 0065–0067, 0331; halfmoon §3 | unconfirmed-input (all 3 got through on repeat presses; needs a human repeat) |
| B3 | P2 | screens | **Quit confirm ignores input.** SAVE & QUIT [A] is reported "covered", and the A key does nothing for about 30 presses. static_fox's clicks were ignored until a later press worked. Recurring PB-V2-004 B5. | softcrash, static_fox | **softcrash:** 58.5–60.1m, pressing A. Never resolved. **static_fox:** 56.6–56.9m. | softcrash §7#1 0543; static_fox §7#8 0454–0460 | unconfirmed-input. static_fox got past it, and halfmoon quit via the in-game Quit. |
| B4 | P2 | city | **The route map offers a single room (Fight, Elite or ADJ) at low HP,** with no alternative branch. Recurring PB-V2-004 B3 (missing room). May be intended routing; see D2. | static_fox, softcrash | **static_fox:** 6.0m, 15.8m, 46.0m, 50.3m, 55.1m. **softcrash:** at 7 HP (0144) and 16 HP (0475), and also 0143, 0347, 0392. | static_fox §2, §7#9 0039, 0121, 0374, 0408, 0442; softcrash §2, §3 | confirmed (2 agree). Whether it is a bug or design is unknown. |
| B5 | P2 | screens | **Loot sheet card faces go blank (grey) after the pick.** One pick also showed no selection feedback. Recurring PB-V2-004 B6. | static_fox, halfmoon | **static_fox:** 10.2m, 33.0m, 36.6m. **halfmoon:** reward pick. | static_fox §4, §7#5 0077, 0276, 0303; halfmoon §2, §4#9 motion/0020_reward_choice.png | confirmed |
| B6 | P2 | combat | **Esc with a card armed opens the pause menu** instead of disarming. Recurring PB-V2-004 B10. | softcrash | 24.7m, 51.6m (0215, 0453). | softcrash §4, §7#2 0215 | single (repeated twice; now recurring across 2 batches) |
| B7 | P2 | rules | **Wellness Kiosk readout contradicts the result.** The popup reads "-10 HP / +2 Heat" and then "-2 Heat", while HP rises 7→17. Recurring PB-V2-004 B8 / M6. | halfmoon | Choose the Kiosk option. | halfmoon §4#4 motion/0029_event_choice.png | single (recurring) |
| B8 | P2 | screens | **Keyboard gaps.** **No working or printed key:** JACK IN, hire rookie, runner pick, loot picks, BACK TO HQ, Spin direction rows, Quit and Abandon Run. **Missing from the pressable list:** CONTINUE/PROCEED on loot and defeat screens, and route Confirm (id truncated). Recurring PB-V2-004 B12. | softcrash, static_fox | **softcrash:** 15.8m, 17.7m, 47.4m. **static_fox:** route Confirm at 3.2–3.5m and 26.8m; worked around with Enter. | softcrash §4, §7#7 0153; static_fox §4, §7#6 0010, 0011, 0221 | unconfirmed-input |
| B9 | P2 | combat | **Rewind and number keys dead.** **Shift+Z:** does nothing, and rewind is greyed. **Keys 4/5:** dead for several turns. Recurring PB-V2-004 C5. | softcrash, static_fox | **softcrash:** Shift+Z at 11.9m. Keys 4/5 at 39.7–40.1m and 42.7m. **static_fox:** Shift+Z at 11.5m. Key 5 at 0148. | softcrash §7#5 0357, #10 0110; static_fox §4, §7#7 0088 | unconfirmed-input. The greyed rewind may be by design (no card played). |
| B10 | P2 | combat | **The no-soak row vanishes from the lethal preview.** | static_fox | 38.2m. | static_fox §4, §7#4 0310–0312 | single |

Area = combat | city | screens | rules (docs/process/agent_rules). Confidence: confirmed (2+ testers
or clean steps) · single (one tester, plausible) · unconfirmed-input (a click or drag that "did
nothing": posted input is not a real mouse; needs a human repeat before any fix).

## 3. Clarity and UX (→ slice items, ranked by how many testers it cost)

| ID | Area | Problem | Testers (of n) | Time lost / what resolved it | Evidence | Suggested direction |
|---|---|---|---|---|---|---|
| C1 | combat | **Fight cause and effect is never shown or taught.** **Undefined terms:** "printed" vs SET, the THIS END strip, "nothing lands in 2 turns". **Invisible effects:** Brace and soak barely move the preview. **Missing views:** no deck, draw or discard pile found. Strike and Trigger target numbers are not printed on the field. Recurring PB-V2-004 C1. | 3 of 3 (softcrash, static_fox, halfmoon) | Never resolved. Lexicon lacks entries. softcrash spent about 8 steps reading the side list (51.3–51.8m). | softcrash §2, §4, §5 Q1 0056, 0448–0458; static_fox §2, §7 confusion 11.0m, 0027–0028; halfmoon §2, §4#2–3 | Plain-words definitions, target numbers on the field, a pile view, a Lexicon entry for printed/SET. Fix B1 first. |
| C2 | city | **Heat and PURGE are unexplained, and no cooling action is visible.** +11 to +15 per flatline. The Site card's warning did match. Recurring PB-V2-004 C3. | 2 of 3 (softcrash, static_fox) | Unresolved (static_fox 47.5m). | softcrash §3; static_fox §3, §7 confusion 47.5m | Lexicon entries for the bands. Signpost any way to lower Heat. |
| C3 | combat | **Challenge tags (DOSE, MEND) are unexplained**, almost never met, and do not steer play. | 2 of 3 (softcrash, static_fox) | Unresolved. | softcrash §2 0247; static_fox §2, §3, §7 confusion | Live progress tracking with plain wording. |
| C4 | city | **The route map gives no warning of a coming single-room layer**, and shows no HP or arrival info. **Visibility:** dark, with tiny numbered nodes (screen audit). **Confirm label:** names a room when none is selected. | 2 of 3 (softcrash, static_fox) | Unresolved. | softcrash §4, §5 Q1, §7#9 0347, 0499; static_fox §3 0039 | Show upcoming layer shape and REST location on the main view. Do a contrast pass. |
| C5 | combat | **On a losing turn, END TURN needs a second press,** and the key does not say so. | 2 of 3 (softcrash, static_fox) | Resolved by a second press. | softcrash §4, §7#8 0432; static_fox §4 | Make the first press visibly open a confirm with a reason. |

## 4. Balance and design signals (→ checkpoint items for the designer; never straight into tuning)

| ID | Signal | Testers | Evidence | Question for the designer |
|---|---|---|---|---|
| D1 | **Deaths and HP attrition, all tester skill-limited.** **Deaths:** softcrash 11, static_fox 10, halfmoon 6. **Alignment:** every tester landed 0.00 Perfects per turn. **Failed to read or do:** the preview (B1), soak and SET (C1, B2), printed vs SET, challenges (C3), rewind (B9). | all 3 | Combat skill table; softcrash §1; static_fox §1 | Observation only. Hold difficulty until a batch shows aligned play. |
| D2 | **Low HP with no heal before forced Adjuster or Elite rooms** (tester skill-limited). REST sits at L4–L5. Same as PB-V2-004 D2. | static_fox, softcrash | static_fox §3, §6; softcrash §3 | (a) Keep. (b) Guarantee a heal or REST before a forced elite. (c) Show single-room layers earlier so the player can route for HP (ties to C4). |
| D3 | **Heat spiral to 100 PURGE from repeated flatlines** (tester skill-limited). Free rookies make permadeath feel like "a tax" or "cheap". | softcrash, static_fox | softcrash §3; static_fox §3 | (a) Keep. (b) Add or signpost Heat cooling. (c) Revisit after C2. |
| D4 | **Choices with one real option:** only Site T1 offered, and identical Clinic Gate fights at L1. Same as PB-V2-004 D4. | softcrash, static_fox | softcrash §3; static_fox §3 | (a) Keep for the early campaign. (b) An earlier second Site. (c) More L1 variety. |
| D5 | **Card opinions are low evidence.** The Nudge, Brace and Spin "weak" calls come from invisible preview effects (B1, C1, M2), not from their outcomes. The "overpowered" Breaker / Breaker 4 entries are the op_picks field, not card opinions. | softcrash, static_fox | softcrash §2 0019; static_fox §2; batch statistics | Hold until an aligned batch. |
| D6 | **Length signals are confounded.** No netrun was completed. | all 3 | Batch statistics | Re-ask after B1 is fixed. |

## 5. Motion and feel (→ the animation pass queue)

| ID | Moment | Verdict | Sheets | Problem |
|---|---|---|---|---|
| M1 | Strike, Trigger, Brace played | unreadable | motion/0010_combat_turn_start.png, 0011_combat_mid_turn.png, 0014_combat_turn_start.png, 0024 | No hit flash, damage number or block visual, and Trigger does not show which unit died. Recurring PB-V2-004 M1, M2. |
| M2 | Nudge / spin | hard to follow | (no sheet cited) | The tower rotates, but there is no anchor for what moved or why. Recurring PB-V2-004 M2. |
| M3 | End-turn resolution | unreadable | motion/0009_combat_mid_turn.png | Flare, rotation, popups and red marks all fire at once over about 2.3 s, and the numbers are not tied to targets. Recurring PB-V2-004 M3. |
| M4 | Enemy pointer attack | hard to follow | (no sheet cited) | The hit is only a small red wedge, with no flash or number. |
| M5 | Continue after victory / confirm fight | slow | motion/0018_combat_result.png, 0006_map_choice.png | About 0.85 s and 0.7 s of pure black, then a hard cut into combat. It looks like a hang. Recurring PB-V2-004 M4, M5. |
| M6 | Defeat → Flatlined | polish | motion/0025_combat_result.png | The panel pops in, the backdrop shifts and edge noise appears. The defeat has no weight. |
| M7 | Victory | polish | motion/0040_combat_mid_turn.png | A dim, late fade-in at about 1.6 s. The win feels small. |
| M8 | Reward pick | unreadable (one pick) | motion/0020_reward_choice.png | No selection feedback, and the slots are blank afterwards (see B5). Recurring PB-V2-004 M8. |

## 6. What worked (keep)

- **Heat warning:** the Site card's "IF FLATLINED" warning predicted the Heat jump (softcrash, static_fox).
- **Wellness Kiosk keys:** the Kiosk event rows print keys 1–3, the clearest keyboard screen (softcrash). Its readout is still wrong (B7).
- **Reward pick motion:** the card flies to the deck counter, the counter ticks up and a toast confirms (halfmoon, motion/0021_reward_choice.png).
- **Theme:** the jack-in typed command and glitch dissolve fit the theme, and the intro is skippable with Space (halfmoon, softcrash).
- **Clear screens:** the VICTORY and DEFEAT banners read clearly (halfmoon), and the permadeath screen is clear about the cost (softcrash).
- **Save:** Continue from the title restored HQ correctly (halfmoon).
- **Good-feeling cards:** Pull and Trigger felt good (static_fox).

## 7. Proposed actions

1. **Slice items.**
   - **P1 bug:** B1.
   - **P2 bugs:** B2, B3, B4, B5, B6, B7, B8, B9, B10.
     - Get a human repeat on B2, B3, B8 and B9.
     - Get a design ruling on whether B4 is intended.
   - **Clarity, by tester count:** C1, C2, C3, C4, C5.
2. **Checkpoint items for the designer.**
   - **D2:** (a) keep, (b) guarantee a heal before forced elites, or (c) earlier layer-shape reveal.
   - **D3:** (a) keep, (b) add or signpost Heat cooling, or (c) revisit after C2.
   - **D4:** (a) keep, (b) an earlier second Site, or (c) more L1 variety.
   - **Observations only:** D1, D5 and D6. Hold difficulty, card and length tuning.
3. **Next batch.**
   - Restore an expert tester, explicitly instructed to align for Perfects. This is the second batch in a row at 0.00.
   - Add a bug-hunt tester to re-test B1 with logged preview vs landing, and Quit/Continue mid-fight (PB-V2-004 B2, not re-tested).
   - Keep the motion tester to re-judge M1 and M3.
   - Hold the raid-focused tester until testers survive past L3. The PB-V2-002 B13 raid PLAN soft-lock is still unverified.
   - Have a human repeat B2, B3, B8 and B9 on this build.