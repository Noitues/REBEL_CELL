# Playtest feedback — copperjack · PB-V2-004 · build 3517f50cb203c23d76a1d66d570a761c83a9bc36 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** copperjack
- **Persona / focus / quirks:** Keyboard-first player / Bug hunting and edge cases / hoards Cycles and Schematics
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 3517f50cb203c23d76a1d66d570a761c83a9bc36
- **Total playtime:** 23 minutes (173 steps, 237 actions, about 24 Quit/Continue cycles from the title)
- **Campaign setup:** corporation not shown in my notes, ICE not shown, home server variant not shown, starting roster Breakers 1–3 (the Continue slot read "Solace"), campaign code not shown
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: soft-lock. After Quit to Main Menu from an Elite fight, Continue always gave a blank netrun map.)
  - Netruns: 3 started, 0 completed, 2 operative deaths (Router layer 1, Elite Adjuster layer 2). The third run (Breaker 3) was stuck in the Elite fight at the time of the Quit.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 0 survived; a story raid was queued at Heat 26 but never played
  - Final Heat: 28 (NOTICED) · Home server integrity: not shown
- **Overall enjoyment (1–10):** 3 — Two operatives died quickly, and the third run ended in a blank map I could not leave.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read which slices each wave would hit and when? Partly. The preview rows were readable, but the damage swings were large (HP 30 to 7 in one fight).
  - Did the end-turn preview differ from what happened? Possibly. Breaker 3 turn 1 showed "HP 0" on every row, yet the real HP after turn 2 was 23. I could not tell whether I misread it.
  - Did Z / rewind and the SET dial feel safe? Z undo worked in one fight. REWIND was greyed out at HP 7 on the Elite, when I wanted it. At 15 HP on the second Elite, Z, Shift+Z, Backspace and Esc did nothing to the staged Brace.
  - Brace and soak, guns and REPAIR: Brace helped little (turn 2 saved about 3 HP). Soak rows vanished once the fight was lethal. That is explained only by "ends the fight" text.
  - The Adjuster flag on the map: it did not change my route, because the Elite was the only reachable room both times.
  - Stars and the lineup strip: they did not steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: none confirmed.
- **Synergies & archetypes:** No strategy came together. I picked Strike, Shove and Brace, which is a random pile at this depth.
- **Card text & clarity:** Mixed. The loot sheet card faces rendered blank once, after taking Strike. The armed-card highlight did not follow the card I armed.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short (fights lasted 5–6 turns before death); whole campaign not judgeable.
- **Netrun map & encounters:** I only saw Routers, one Event (Wellness Kiosk), one Cache and two Elites. The route forced an Elite at layer 3 when HP was low, twice.
- **City Grid & HQ:** I saw only the HQ screen with Breaker selection. Recruiting, installing and Schematic spending were not encountered. I hoarded 20 Schematics.
- **Heat:** It rose 11 → 13 (kiosk) → 26 (Elite flatline, shown as +15 while the fight log said 13) → 28. It was hard to predict.
- **Tide raids:** Not played, only queued.
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 4 — Being forced into an Elite at 13–15 HP with no alternative path felt unfair.
- **Permadeath & meta-progression:** Losing Breakers 1 and 2 felt harsh, and the second death felt forced by the route.

## 4. UI, controls & audio

- **Information in combat:** RAM, HP and the preview were visible. The preview's "HP 0 (now 0)" contradicted RUN HP 15 in the top bar.
- **Information outside combat:** The overview toggle shows [Z], but Z did not reliably close it.
- **Controls:** Number keys, Space, Enter, and Esc mostly worked. Keyboard gaps:
  - the loot PROCEED / CONTINUE button was not in the pressable list and Enter did nothing (loot screen);
  - closing the overview needed the mouse CLOSE button;
  - the Wellness Kiosk had no visible continue key;
  - key 3 arming of Strike did not register cleanly in the Elite fight.
  - The first Space on a lethal end turn showed no change, and a second press was needed.
- **Visual feedback:** The black transition screens showed only the SAVED chip. The route map once had all rooms covered by an overlay and could not be pressed.

## 5. Focus questions (Bug hunting and edge cases)

1. **Every bug with exact steps** — see section 7. Main blocker: Elite fight at 15 HP, then Quit to Main Menu (17.5–18.4m), then Continue gives a blank map (18.5m onward).
2. **Did Quit then Continue restore a different state?** Yes. The HUD restored (HP 15/30, Heat 28, Cycles 65) but the fight or route did not. The map area was blank. About 23 tries (Resume, Esc, Loadout, daemon tray) never brought it back. Loadout opened fine (deck 15).
3. **Input lost or applied twice?** Lost: the first Space on a lethal end turn (4.1m, 10.9m); the loot Enter (6.9m); Z, Shift+Z and Backspace on the staged Brace (17.3–18.2m); Z closing the overview (16.0m). Applied twice: none confirmed. Brace re-staged on each toggle press.

## 6. Open feedback

- **Favourite moment or build:** The Wellness Kiosk heal. It was the one clear recovery option.
- **Biggest frustration:** The blank map after Continue. Abandon Run was the only way out, and it costs the Breaker.
- **One thing to change or add right now:** Make Continue rebuild the route or fight from the save, and put a key on every button.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Netrun map after Continue | Quit to Main Menu mid-Elite (18.3m), Continue (18.5m), repeated to 23.3m | Fight or route restored | Blank map, only MENU and VIEW LOADOUT pressable | blocker | 0137, 0159 |
| 2 | Elite fight preview | Brace on slice 1 at RUN HP 15 (17.1m) | Preview matches HP | "HP 0 (now 0)" with HUD at 15 | wrong | 0117 |
| 3 | Elite fight undo | 17.3–18.2m | Z / Shift+Z / Backspace / Esc clears staged Brace | Nothing visible, UNDO greyed | wrong | 0119, 0132 |
| 4 | Elite entry | Enter on the Elite room (17.0m) | Confirm step | Fight started at once | wrong | 0116 |
| 5 | Hand arming | Key 3 for Strike (10.3–10.6m) | Strike armed, highlight follows | Highlight stuck on card 1, dashes in slots 1 and 3 | wrong | 0065 |
| 6 | Lethal end turn | First Space at 4.1m and 10.9m | Prompt or end turn | No visible change, second press needed | wrong | 0020 |
| 7 | Route overview | Z presses (16.0m) | Close overview | Needed the CLOSE button | wrong | 0113 |
| 8 | Loot sheet | Enter on the pick (6.9m) | Pick or Proceed | Nothing; cards rendered blank after Strike | wrong | 0048 |
| 9 | Route map after JACK IN | 11.8m | Rooms pressable | Overlay covered the rooms | wrong | 0078 |
| 10 | Result screen | 4.2m, 11.2m | Matching numbers | FLATLINED with "TURN 6 LOST" in the bar; Heat +15 against a logged 13 | cosmetic | 0021, 0073 |
| 11 | Elite fight | At HP 7 (10.7–10.8m) | Rewind available | REWIND greyed out | wrong | 0067 |

**Confusion log:**
- 6.5m — Router fight — the soak rows vanished at HP 11 — resolved by reading the "ends the fight" text.
- 12.6–13.6m — Router fight — soak presses looked inert — about 1 minute, unresolved. It was probably my misreading.
- 18.4–23.3m — title / blank map — no way back in — never resolved.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: copperjack
persona: PB-V2-004
focus: bug-hunting-edge-cases
build: 3517f50cb203c23d76a1d66d570a761c83a9bc36
outcome: ABANDONED
netruns_completed: 0
operative_deaths: 2
raids_survived: 0
playtime_min: 23
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: too short
text_clear: no
op_picks: Strike, Shove, Brace
weak_picks: none
bugs: 11
top_frustration: Continue after Quit from an Elite fight left a permanently blank netrun map
top_change: Restore the route or fight on Continue and give every button a key
```