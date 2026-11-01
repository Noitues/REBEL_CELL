# Playtest feedback — byte_rat · PB-V2-004 · build 3517f50cb203c23d76a1d66d570a761c83a9bc36 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** byte_rat
- **Persona / focus / quirks:** Explorer / completionist, intermediate / Menus, navigation and information / quits to title and uses Continue once per session
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 3517f50cb203c23d76a1d66d570a761c83a9bc36
- **Total playtime:** 70 min (598 actions, 633 steps, 2 sessions: one Save & quit at 18.9m and Continue, one Quit to Main Menu near the end)
- **Campaign setup:** corporation Solace, ICE 0, home server Standard Home Server, starting roster Breaker (rookies hired free after each death), campaign code: shown on the pause menu, but I did not note the value
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**: home server **BREACHED** after <n> netruns, in a raid triggered by <cause>
  - [ ] Campaign **won**: final server breached after <n> netruns
  - [x] Campaign **abandoned** / could not continue (why: out of time, INCOMPLETE; the 4-hour box was cut to about 70 minutes of wall-clock)
  - Netruns: 14 started (roughly: one per Breaker 1-14), 0 completed, 13 operative deaths (Router and Elite Adjuster fights, layers 1-6; the 14th Breaker was still ready at HQ when I quit)
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: not encountered (a STORY RAID was queued from about Heat 26 but I never saw one resolve), 0 nodes lost
  - Final Heat: 100 (PURGE) · Home server integrity: 50/50
- **Overall enjoyment (1–10):** 3 — I loved cataloguing screens, but the unreadable previews and permadeath spiral wore me down.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Only partly. Ring labels are small, and the Adjuster ring was especially tiny (0325).
  - Did the end-turn preview ever differ from what happened? Yes. Turn 1 of the first fight read HP -7 and then 0 after a Nudge. Netrun 5 turn 1 showed -3 on the row but 0 on the card preview (0207-0209). In the Clinic Gate fight the preview flipped between -7 and -10 depending on the armed card (0112-0115). At turn 5 of the run-3 Clinic Gate fight, every row read lethal at 17 HP and I survived at 7 HP (0428). Elite turn 1 read "lethal" at 30 HP, yet turn 5 was accurate (0493).
  - Did Z / rewind and the SET dial feel safe to experiment with? Z undo worked on Pull (0014). UNDO and REWIND greyed out after some plays (0019, 0485), which made experiments feel less safe. Clicks on the SET and soak rows often did nothing, and Space ended the turn instead (0029, 0149).
  - Brace and soak, guns and REPAIR: the soak rows usually differed by about 1 HP, so I never learned what soaking bought (0025, 0066). Brace's target step was hard to reach from the list (0222).
  - The Adjuster flag on the map: it changed my routing, but often there was no non-ADJ choice (0323, 0396, 0481). The lash itself was hard to read.
  - Stars (challenges): they appeared on the victory screen, but I met none of them in any fight and they did not steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen. I took Strike, Brace and Pull most often.
  - Useless / never worth picking: Spin 2 gave no visible feedback when played (0017-0018). Otherwise I could not judge, because the previews never showed what a card did.
- **Synergies & archetypes:** No strategy came together. The deck felt like a random pile of 13-14 cards because I could not see what the tower did. I lost nearly every fight from turn 3 onward.
- **Card text & clarity:** No. The Spin 2 +2/-2 strip sits apart from the RAM hand and confused me. Terms such as Nudge, Twist and Shove were never explained on screen. I only saw the effects after the fact.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short in practice (~2-6 min each, ended by death); whole campaign not judged (~70 min played)
- **Netrun map & encounters:** The route map showed Clinic Gate (Router) repeated at L1, then often only Adjuster fights at L2. I saw an Event (Wellness Kiosk, Unlicensed Medbay), a Cache, a Shop (Mainframe, prices 50-100 Cycles against 15-25 Cycle payouts), a Rest and an Elite. Choice was frequently forced.
- **City Grid & HQ:** I used only the HQ map, T1 Site and CREW tab. Choices were not meaningful, because I only ever jacked in to the T1 Site.
- **Heat:** I could not manage it. Each flatline added about 11 (11 → 26 → 39 → 50 → 61 → 72 → 83 → 94 → 100). The HQ card warned of the jump, but the Lexicon did not explain the threshold bands.
- **Tide raids:** not encountered (STORY RAID chip seen from Heat 26, never resolved).
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered, apart from hiring the free rookie.
- **RNG & fairness (1–5):** 4 — the hit totals did not match the previews, so deaths felt arbitrary.
- **Permadeath & meta-progression:** Losing Breakers 1-13 did not feel earned, because I was acting on misleading information. Each death raised Heat, which made restarting look pointless.

## 4. UI, controls & audio

- **Information in combat:** RAM, HP and the preview rows were visible. I never found a clear deck, draw or discard pile view during a fight or on the loot screen (0254). The soak list was clipped (0216, 0248).
- **Information outside combat:** The loadout was one click from HQ (0005). The crew roster hides behind a small CREW tab (0049). I could not find what Heat thresholds do, or why Heat jumped by an unexplained amount (61 to 72). The map and overview disagreed (Clinic Gate listed twice, but the isometric view showed other nodes, 0055). The safe L3 fight shown in the overview was not selectable (0131-0138).
- **Controls:** Space and Enter were reliable. Clicks on the no-soak, SET and soak rows often did nothing. Esc with a card armed opened the pause menu instead of disarming (0156). END TURN needs a second press when the fight is lost. JACK IN sometimes needed two presses (0238, 0414).
- **Visual feedback:** The ON AIR banner and the intro cityscape were fine. Card plays gave little visible feedback.

## 5. Focus questions (Menus, navigation and information)

1. Which piece of information did you look for and fail to find? — A draw/discard/deck view in a fight, what the Heat thresholds do, and why soak rows differ so little. The Lexicon never explained why a flatline costs Heat.
2. Which screen took the most clicks to do something simple? — The route map at HP 9 (0129-0145). I tried Overview, Grid view, number keys and Save & quit just to reach a non-Elite room, and still ended up forced into the Elite. The soak/SET rows ran a close second.
3. Did hover and right-click inspect behave consistently? — Not tested enough to say. I noted that the roster strip has no tooltip (0236). Row clicks and the Esc behaviour were inconsistent.

## 6. Open feedback

- **Favourite moment or build:** The Unlicensed Medbay and Rest nodes, which finally healed me (0473-0480). The OVERVIEW also reads well.
- **Biggest frustration / moment you wanted to quit:** Netrun 3, where I was forced into the Elite at 9 HP after the plain fight vanished from the pressable list.
- **One thing to change or add right now:** Make the preview match the real outcome, and make the soak and SET rows respond to clicks.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Fight preview | 2.5m, 13.9m, 27.6m | Row and card preview agree | -4 vs -5, -7 vs -10, -3 vs 0 | wrong | 0110, 0113, 0208 |
| 2 | Soak / SET / no-soak rows | 3.5m, 20.6m, 61.8m | Click selects row | Clicks ignored, Space needed | wrong | 0029, 0149, 0490 |
| 3 | UNDO / REWIND | 2.8m, 61.4m | Available after a play | Greyed out | wrong | 0019, 0485 |
| 4 | Route map pressables | 17.1m-20.3m | Plain L3 Fight selectable | Only the Elite offered | blocker | 0131, 0145 |
| 5 | Event screen | 10.0m | Panel clears | Stayed up briefly | cosmetic | 0075 |
| 6 | Esc in fight | 21.1m | Disarms card | Opens pause menu | wrong | 0156 |
| 7 | Rest node | 60.8m | Matching label | "Heal 30%" label vs +6 HP text | cosmetic | 0479 |
| 8 | Title Continue | 64.8m | Shows current run | Showed "run 1 Heat 100" | wrong | 0517 |
| 9 | Overview vs map | 6.6m | Labels match | Mismatch | cosmetic | 0055 |
| 10 | Loot sheet | 8.7m, 35.8m | Cards stay visible after pick | Cards blank and CONTINUE greyed | cosmetic | 0071, 0285 |
| 11 | JACK IN at HQ | 29.8m, 50.7m | Starts at once | First press did nothing | wrong | 0238, 0414 |
| 12 | Route map (screen audit) | n/a | Clear selectable nodes | Greyed nodes unexplained, low contrast, small legend | cosmetic | 0477, 0481 |

**Confusion log:**
- 2.7m — Router fight — Spin 2 strip vs hand — never resolved
- 7.2m — Router fight — flat soak rows — never resolved
- 17.1m-20.3m — route map — missing non-Elite room — about 3 min, Save & quit did not help
- 28.6m-29.0m — Router fight — Brace armed and stuck — about 0.5 min, ended the turn
- 55.0m-64.9m (final minutes) — Title menu — about 6 min spent repeating the QUIT action

## 8. Summary

```
SUMMARY
handle: byte_rat
persona: PB-V2-004
focus: menus_navigation_information
build: 3517f50cb203c23d76a1d66d570a761c83a9bc36
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 13
raids_survived: 0
playtime_min: 70
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: too long
text_clear: no
op_picks: Strike, Brace, Pull
weak_picks: Spin 2
bugs: 12
top_frustration: End-turn previews and soak rows did not match results or respond to clicks, so fights were played blind.
top_change: Make previews accurate and make rows selectable, plus add a deck/discard view.
```