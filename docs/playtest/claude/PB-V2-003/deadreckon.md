# Playtest feedback — deadreckon · PB-V2-003 · build 3dc8fe70d2e92c70647381cccfd93b470fe8abe4 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** deadreckon
- **Persona / focus / quirks:** Impatient skimmer / City Grid, HQ and Heat / never uses undo or rewind; avoids Elite Routers unless forced (I was forced into several by the map).
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 3dc8fe70d2e92c70647381cccfd93b470fe8abe4
- **Total playtime:** 45 minutes (578 actions, 1 session)
- **Campaign setup:** corporation Solace Biosystems (home server Solace), ICE not shown, starting roster Breakers (6 Breakers used, numbered 1 to 6), campaign code not shown
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: soft-lock. On the netrun map at layer 1 of a netrun with Breaker 6, CONFIRM stayed greyed after 20+ clicks on Clinic Gate L1 and the L2 fight node. Escalated at about 39 minutes.)
  - Netruns: 6 started, 0 completed, 5 operative deaths (Router: Breaker 1, Breaker 5; Elite Router (the Adjuster): Breaker 2, Breaker 3; Router at HP 1: Breaker 4). Breaker 6 was alive but stuck on the map.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 0 survived, 0 nodes lost. A STORY RAID was queued but never played.
  - Final Heat: 61 (FLAGGED) · Home server integrity: not shown
- **Overall enjoyment (1–10):** 2 — I got killed by fights I couldn't read and then locked out by a map that wouldn't confirm.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? No. The ring map was tiny numbers and I never worked out SET or SHIFT.
  - Did the end-turn preview ever differ from what happened? Not noticed. I mostly ignored it, and its "END TURN loses the fight" warnings did come true several times.
  - Did Z / rewind and the SET dial feel safe to experiment with? Not tried. I never used undo, and I clicked SET +1/+2 at random without seeing the warning change.
  - Brace and soak, guns and REPAIR: not understood. I played Brace, Strike, Trigger and Spin 3 blind.
  - The Adjuster flag on the map: it didn't change my route, because I took the nearest room. The Adjuster Elite killed two of my Breakers (0078, 0155). The lash didn't read clearly to me.
  - Stars (challenges) and the lineup strip: they didn't steer me. I read the challenges box once, at 32.8m, and found it was just objectives.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: can't judge. I took Shove, Spin 3, Scorch and Twist unread.
- **Synergies & archetypes:** No strategy came together. Each Breaker died within one or two fights, so I never had a real deck.
- **Card text & clarity:** No. Tooltips and the preview felt like a wall of text. The SET strip and slice icons were opaque to me.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too long for how little happens (~5 min of fights before each death); campaign length can't be judged (about 45 min with no netrun completed).
- **Netrun map & encounters:** I met Routers, one Terminal (Wellness Kiosk) and Elite fights. Nothing else was seen, because the map kept stalling me.
- **City Grid & HQ:** I only had T1 Site S-01 to choose from. I hired a free rookie Breaker each time. I never used repair, CLEAN, COOL, install or station. Schematics were not encountered.
- **Heat:** I couldn't manage it. Flatlining added Heat in big jumps: 0 to 11, 13 to 26 after the second flatline, then 26 to 39, 39 to 50 and 50 to 61. The Wellness Kiosk scan gave +10 HP and +2 Heat. Nobody told me up front.
- **Tide raids:** not encountered. A STORY RAID kept showing as queued, and I never learned what it did.
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered. I only saw the crew panel after netrun failures.
- **RNG & fairness (1–5):** 3 — the Adjuster Elite was forced on me by the map, and I never knew what was coming.
- **Permadeath & meta-progression:** It felt unearned, because I didn't understand the rules. The cost was bigger than the loss of a Breaker, because every flatline also jumped Heat by about 11. I did not want to start over. I hired a rookie Breaker each time.

## 4. UI, controls & audio

- **Information in combat:** Run HP and RAM were visible. The rings and the printed steps were tiny. The red "END TURN loses the fight" line was the clearest thing on screen, and I still couldn't act on it.
- **Information outside combat:** I couldn't find what Heat does or what a STORY RAID is. The Site card Heat math and the route legend were too dense to read quickly.
- **Controls:** JACK IN often ignored 3 to 5 clicks before it took (0008–0014, 0082–0087, 0160–0163). CREW sometimes did nothing (0207–0214). Netrun-map CONFIRM often stayed greyed after I picked a room, and Enter did nothing. Sometimes a later click suddenly worked. In one fight (0147–0154) clicks seemed to change nothing for about 7 steps.
- **Visual feedback:** The loot card faces were blank at 0104 and 0107. Otherwise I can't say much about impact.

## 5. Focus questions (City Grid, HQ and Heat)

1. Could you predict how much Heat an action would add or remove before doing it? Mostly no. The Site panel did show "Heat +11 to 61 if I flatline again" (0202), but I only noticed it after it had already happened to me. Early on, nothing warned me about the Heat cost of a flatline. The Elite +2 Heat showed on the confirm line. The Wellness Kiosk's +2 was in fine print. Loot said "Heat added 0".
2. Did you ever feel stuck with no good Site to take? Yes, but not for strategy reasons. Only T1 S-01 was ever offered, and the map eventually soft-locked me.
3. What did you spend Schematics on, and did it feel worth it? Nothing. I never saw Schematics, and I only spent Cycles on nothing at all.

## 6. Open feedback

- **Favourite moment or build:** None. Winning the Noodle route fight by accident at 30.4m was the best moment.
- **Biggest frustration / moment you wanted to quit:** The netrun map. CONFIRM stayed greyed through 20+ clicks at 34 to 45 minutes. I kept being told to pick a room, and I had.
- **One thing to change or add right now:** Fix the map CONFIRM and JACK IN dead clicks. Show the Heat cost of a flatline on the Site card before you jack in.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Netrun map, layer 2 and Clinic Gate L1 | Pick room, CONFIRM / Enter, 34.0–45.0m | CONFIRM lights up | Stayed greyed after 20+ clicks. Soft-lock. | blocker | 0273–0311 |
| 2 | Netrun map, earlier loops | 5.4–8.5m, 14–18m, 22.7–24.7m | Confirm after picking a room | Greyed for several loops, then eventually took | wrong | 0055–0064 |
| 3 | City map JACK IN | 0.7–1.1m, 9.8–10.0m, 20.7–21.0m | Starts the netrun | 3 to 5 clicks ignored first | wrong | 0013, 0086, 0162 |
| 4 | HQ CREW tab | 26.2–27.0m | CREW opens and a rookie can be hired | No visible response | wrong | 0207–0214 |
| 5 | Loot card pick | 12.0m, 12.3m | Card faces visible | Blank card faces | wrong | 0104, 0107 |
| 6 | Adjuster fight turn 4 | 19.4–20.2m | Clicks change the board | Seven steps with no visible change | wrong | 0147 |

**Confusion log:**
- 1.1m — routing screen — only Space moves it along — resolved by mashing Space.
- 2.4m — first Router fight — SET step and challenges — never resolved.
- 9.1m — Elite fight turn 4 — END TURN loses the fight — about 1 min of clicking SET, then lost.
- 32.8m — challenges box — finally read, just objectives.
- Heat 61 and the STORY RAID — never explained.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: deadreckon
persona: PB-V2-003
focus: City Grid, HQ and Heat
build: 3dc8fe70d2e92c70647381cccfd93b470fe8abe4
outcome: ABANDONED
netruns_completed: 0
operative_deaths: 5
raids_survived: 0
playtime_min: 45
enjoyment: 2
rng_fairness: 3
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 6
top_frustration: Netrun map CONFIRM stayed greyed after 20+ clicks, a soft-lock
top_change: Fix the dead CONFIRM and JACK IN clicks and show the Heat cost before every action
```