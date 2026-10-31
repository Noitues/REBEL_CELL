# Playtest feedback — gridlock · PB-V2-003 · build 3dc8fe70d2e92c70647381cccfd93b470fe8abe4 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** gridlock
- **Persona / focus / quirks:** Explorer / completionist, intermediate / Bug hunting and edge cases / always picks the leftmost option when two choices look equal
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 3dc8fe70d2e92c70647381cccfd93b470fe8abe4
- **Total playtime:** about 66 minutes (598 actions, 522 steps, 2 sessions: one Save & quit then Continue at ~34 min, one Quit to main menu at ~61 min)
- **Campaign setup:** corporation Solace Biosystems, ICE 0, home server Standard Home Server, starting roster 2 Breakers (the tutorial was not visible on the title screen), campaign code not shown on screen in my notes (the pause menu listed one, but I did not record it)
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: out of time at 66 min, INCOMPLETE; the title QUIT never closed the game)
  - Netruns: 4 started, 0 fully completed (the 4th was paused mid-run), 3 operative deaths (Router layer 1; Elite Adjuster layer 3 ×2, the second via Abandon Run)
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: not encountered (a STORY RAID was flagged after the netrun, never reached)
  - Final Heat: 39 · Home server integrity: not shown
- **Overall enjoyment (1–10):** 3 — The fights were readable at first, but the route-select bug and the dead inputs ate most of my session.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Partly. The preview rows with soak variants helped, but the totals swung a lot as I added cards.
  - Did the end-turn preview ever differ from what happened? Yes. Clinic Gate turn 2 (netrun 1) under-called the loss slightly. On Elite turn 2 at 13 HP, several previews read lethal (13 to -6/-7), but I was still at 13 HP at turn 3. A preview of "ends the fight" at turn 5 on the first Router did match the win.
  - Did Z / rewind and the SET dial feel safe to experiment with? Z undid a Pull. In the Elite fight, Shift+Z left REWIND greyed. SET NEXT clicks were unreliable late on (see section 7).
  - Brace and soak, guns and REPAIR: Brace on a slice cut the end-turn loss (-10 to -6 on one Elite turn). Guns and REPAIR were not encountered as separate things in my notes.
  - The Adjuster flag on the map: it made me avoid ADJ rooms at low HP, but the map made that hard (see section 7). The lash itself is not covered in my notes.
  - Stars (challenges) and the lineup strip: the result screen listed the challenges, but I never met any. They did not steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: Pull barely moved the preview on the first fight (Pull worsened it on Router turn 2 of netrun 2). Nothing else judged.
- **Synergies & archetypes:** No strategy came together. The deck stayed a loose pile (13 to 14 cards: Nudge, Spin, Strike, Shove, Pull, Scorch, Trigger, Brace) and my HP was always too low to build a plan.
- **Card text & clarity:** No. In the Elite fight the Trigger selection listed Scorch targets, and a later Elite turn had no Trigger in hand with no explanation. HP readouts disagreed (16 top vs 19 panel).

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too long when stuck, otherwise not judged (~5 to 10 min per fight, and I never finished a netrun). Whole campaign not judged.
- **Netrun map & encounters:** I saw Router fights, an Event (Wellness Kiosk), a Cache and the Elite Adjuster. Mainframe and Server Rack were not encountered. The Kiosk's options (heal +10 HP at +2 Heat, or -3 HP for +15 Cycles) were a good priced choice.
- **City Grid & HQ:** I opened MARKET (Recruit 15 Schematics; boosts Warm Cache 10, Overclocked Deck 15, Field Kit 20, tooltips readable), DEFENSE (Armory 0/6, empty) and CREW. After each wipe a free rookie was ready, which was a gentle recovery. Installing and stationing nodes were not encountered.
- **Heat:** Heat rose 0 → 11 → 13 → 26 → 39, mostly from flatlines (+11 and +13). I could predict it from the confirm dialog on Abandon Run. Raids were never reached.
- **Tide raids:** not encountered.
- **INFECTED, DOSE and Bug cards:** not encountered (DOSE only appeared as a challenge line).
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — Clinic Gate "T1" took 23 HP on my first run and was lost, and a plain Router later cost 28 HP.
- **Permadeath & meta-progression:** Losing an operative felt cheap, mostly because the map bug forced me into the Elite. Not judged beyond that.

## 4. UI, controls & audio

- **Information in combat:** RAM, run HP and the end-turn preview were visible. At the end of the session the preview list was clipped on the right. I did not track the deck, discard and draw piles.
- **Information outside combat:** The route panel says "click a numbered room or press its number", but no numbers were readable on the tiny nodes. The terms STORY RAID, R0 and the "D 0 / FRONT" readouts were unexplained.
- **Controls:** Not smooth. Mouse clicks on JACK IN, the Kiosk option, card rows, soak rows, SET NEXT and Brace were often ignored. Number keys, Enter and Space usually worked as a fallback. Esc opened the pause menu in a fight rather than just disarming.
- **Visual feedback:** Not judged beyond the preview. The map went near-black after a fight win for a while.

## 5. Focus questions (Bug hunting and edge cases)

1. **List every bug with its exact steps.** See section 7. The actions.log times are the ones from my journal; there is no separate actions.log line list.
2. **Did Quit then Continue ever restore a different state from the one you left?** Mostly no. Save & quit then Continue at ~34 min returned me to the city map with T1 Site selected and Breaker 2 ready. The netrun route restarted via JACK IN, and the room I had picked was not retained. The ~61 min Quit to main menu showed CONTINUE slot 1, Solace Biosystems run 1, Heat 39, so the save looked intact, but I did not Continue from it.
3. **Did any input get lost or applied twice?** Lost, many times (section 7). Applied late: SET NEXT jumped to +2 after several ignored +0 clicks, so I could not tell lost from delayed.

## 6. Open feedback

- **Favourite moment or build:** The Wellness Kiosk event, and the HQ market tooltips. They told me what everything did.
- **Biggest frustration / moment you wanted to quit:** The route map on netrun 2. It would not let me pick the plain Clinic Gate, and the CONFIRM label read "Elite fight" for about 30 minutes of clicks. It dropped me into the Elite at 19 HP.
- **One thing to change or add right now:** Make the route selection, the side panel and the CONFIRM label always agree, and make the numbered rooms readable.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Route map, netrun 2 layer 3 | Click Clinic Gate / other nodes, ~11 to 39 min | Selection sticks; CONFIRM matches the panel | Selection snapped back to Elite L3 (ADJ); the panel said Clinic Gate L1 but CONFIRM read "Elite fight". Pressing CONFIRM loaded the Elite at 19 HP | blocker | 0122, 0163, 0187 |
| 2 | Route map, layer 3 (later netrun) | 50 to 51 min | Plain Fight loads | Clicking the lower-left node entered the Elite Adjuster instead | wrong | 0297, 0298 |
| 3 | JACK IN button | 1.6 to 2.2, 5.5, 34.7 to 35.0, 43.2 min | The click starts the netrun | Several clicks gave no change; Enter worked once and the transition eventually started | wrong | 0042, 0173 |
| 4 | Wellness Kiosk | 10.8 min | Click on option 1 takes it | No change; key 1 worked | wrong | 0094 |
| 5 | Router fight card row | 7.5 to 7.7, 44.9 to 46.4 min | Clicks on cards and soak rows register | Mouse ignored repeat clicks at RAM 4/4 and soak rows were dead; keys worked, but key 1 then also failed 3 times on turn 5 | wrong | 0067, 0254, 0274 |
| 6 | Elite fight, Trigger selection | 40.1 to 40.8 min | The target list matches the selected card | Trigger selected but Scorch targets listed; it cleared after an Esc and pause loop (~10 min lost) | wrong | 0194, 0204 |
| 7 | Elite Adjuster fight turn 2 | 51.6 to 55.5 min | Trigger in hand; Nudge targeting works | Trigger was missing (5 key greyed "5 -"); clicks on the ADJ arc did nothing; REWIND greyed | wrong | 0304, 0348 |
| 8 | Elite turn 5 and Router turn 5 | 57.0 to 57.8, 59.9 to 60.1 min | SET NEXT and Brace apply when clicked | Clicks showed no change, then SET NEXT read +2 | wrong | 0389, 0418 |
| 9 | Preview accuracy | 54 to 56 min | The lethal preview matches the result | Showed 13 to -6/-7 lethal while HP stayed 13 into turn 3 | wrong | 0357, 0358 |
| 10 | Route map HUD | 11.0 min | One HP value | Top HP 16/30 vs panel 19/30 (later matched) | cosmetic | 0096 |
| 11 | Escalate hand-off | 41.6 to 42.6 min | A stronger-player hand-off appears | No visible hand-off; the fight ended in a loss | wrong | 0220, 0231 |
| 12 | Title screen QUIT | 61.2 to 65.6 min | Quit closes the game or shows a confirm | MORE menu QUIT, the confirm dialog (A key, Enter) and clicks gave no visible response over dozens of tries | blocker | 0480, 0491 |
| 13 | Pause menu | 60.9 min | A clear gap between Quit and Abandon Run | Abandon Run sits right next to Quit to main menu (near mis-click) | cosmetic | 0426 |
| 14 | Post-fight map | 46.6, 60.3 min | The map renders | Map near-black for a moment after a win | cosmetic | 0278, 0421 |

**Confusion log**
- 11.3 to 39.5 min — route map netrun 2 — which room was actually selected — ~28 min; resolved only by pressing CONFIRM, which loaded the Elite.
- 8.8 min — loot sheet — the banner said "x1 CARD TAKEN" before I had picked — not resolved.
- 40.1 min — Elite fight — Trigger showing Scorch targets — ~10 min; cleared by Esc and clicking the card.
- 51.7 min — Elite turn 2 — Trigger not in hand — never explained.
- 61.2 min — title — QUIT would not close the game — unresolved.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: gridlock
persona: explorer-completionist
focus: bug-hunting-edge-cases
build: 3dc8fe70d2e92c70647381cccfd93b470fe8abe4
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 3
raids_survived: 0
playtime_min: 66
enjoyment: 3
rng_fairness: 3
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: Breaker
weak_picks: Pull
bugs: 14
top_frustration: Route map would not select the plain room, CONFIRM said Elite fight and loaded the Elite at 19 HP
top_change: Make route selection, side panel and CONFIRM label agree, and make mouse input on cards, SET and soak rows reliable
```