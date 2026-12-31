# Playtest feedback — cinder_ivy · PB-V2-006 · build a4bcf981b1e8100188293328ecc41bd520eedeac · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** cinder_ivy
- **Persona / focus / quirks:** Keyboard-first player / Bug hunting and edge cases / opens the pause menu at least once per netrun
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ a4bcf981b1e8100188293328ecc41bd520eedeac
- **Total playtime:** 57 minutes (471 steps, 486 actions, 1 session; I also did Quit to Main Menu and Continue several times)
- **Campaign setup:** corporation Solace Biosystems, ICE not shown, home server not shown, starting roster Breaker 1 (more Breakers hired later), campaign code: a field with a copy button was seen in the pause menu, but its value was not recorded
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**: home server **BREACHED** after <n> netruns, in a raid triggered by <cause>
  - [ ] Campaign **won**: final server breached after <n> netruns
  - [x] Campaign **abandoned** / could not continue (why: out of time, INCOMPLETE; the time box ran out at run 10, Heat 100 PURGE, with Breaker 10 at 13/30 HP)
  - Netruns: 10 started, 0 completed, 9 operative deaths (all in Router or Adjuster/Elite fights, layers 1-3, mostly on layer 2 or 3). The 10th Breaker was alive at the end.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: not encountered (a story raid was queued from about Heat 26 but never resolved); 0 nodes lost
  - Final Heat: 100 (PURGE) · Home server integrity: 50/50 at last sight (HQ, run 2)
- **Overall enjoyment (1–10):** 3 — the fights were punishing, and the keyboard input kept failing.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Partly. The no-soak and soak previews gave HP numbers, but the wording was hard to parse at a glance. I mostly used the preview numbers rather than the board.
  - Did the end-turn preview ever differ from what happened? Possibly once. On the Breaker 5 fight (31.6m) the header showed HP 2 on turn 5 after I logged 12 on turn 4, with no hit in the log. That could be my own reading, and I could not confirm it.
  - Did Z / rewind and the SET dial feel safe to experiment with? No. Z said "no card played this turn" after I armed Twist through the list (30.9m, 31.0m), so I could not undo a targeted play by key.
  - Brace and soak, guns and REPAIR: I understood Brace and soak roughly. Soak rows often saved only 1 HP while breaking slices. Late in a fight every row projected a loss.
  - The Adjuster flag on the map: it made me avoid those rooms when I could. Several times it was the only room offered (L3 at 19 HP and 7 HP, L2 at 11-13 HP). The lash was never clear to me.
  - Stars (challenges) and the lineup strip: the challenges were almost always unmet, and I never played to them.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen. Brace and Strike were my usual loot picks.
  - Useless / never worth picking: Pull showed no preview change on turn 1, and Nudge and Spin 2 barely moved the end-turn loss. I did not test them thoroughly.
- **Synergies & archetypes:** No strategy came together. The deck stayed a loose pile of Pull, Scorch, Brace, Nudge, Strike and Trigger. Most fights I ended on the no-soak row and bled HP.
- **Card text & clarity:** No. The soak and SET rows and the "no-soak printed" wording were confusing. I could not tell when a card had been armed or played.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short in practice (about 5-7 minutes each, ended by a flatline). Whole campaign: not finished, so I cannot judge. 57 minutes covered 10 runs.
- **Netrun map & encounters:** The map often offered no safe choice. After a fight at low HP I got only plain fights or Adjuster/Elite rooms, with Rest far away (L4-L5). It felt like a forced loss spiral.
- **City Grid & HQ:** I only ever saw one T1 site, so Site choices were not meaningful. Hiring the free rookie Breaker worked, and Quit then Continue restored HQ correctly. Stationing, installing nodes and spending Schematics: not encountered.
- **Heat:** Predictable but harsh. Each flatline added about 11-15 Heat, and one added only +6 (49.6m). Heat went 11, 26, 39, 50, 61, 72, 83, 94, 100. At 100 PURGE a flatline cost no further Heat.
- **Tide raids:** not encountered. A STORY RAID chip stayed queued the whole time.
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 4 — forced Adjuster rooms at 7-13 HP with no heal path felt rigged against me.
- **Permadeath & meta-progression:** The deaths came from forced bad rooms rather than clear mistakes of mine. I was not tempted to restart. Profile unlocks: not encountered.

## 4. UI, controls & audio

- **Information in combat:** HP, RAM and the previews were visible. The turn counter on result screens often disagreed with my log (banner said TURN 5 where I counted 6). Deck and discard piles: not noted.
- **Information outside combat:** The route overview (Z) showed where Rest was, which helped. The Controls tab in Options lists every binding. Its hint row still says A / B / Y, which is controller wording.
- **Controls:** Mixed, and a big problem for a keyboard-first player.
  - What worked: J to jack in, 1-3 and Enter on the route map, Space to skip cutscenes and end the turn, M for Quit to Main Menu, Esc for the quit confirm.
  - What failed: number keys for cards were silent on most turns. Key 4 (Trigger) sometimes only changed the screen. Soak and no-soak rows ignored keys and needed several presses, and there was no key for the row. END TURN with a lost-fight warning needed a second press, with two different prompts. Esc during an armed card or target select opened the pause menu instead of disarming it.
  - No key or no key shown: the title OVERTHROW button, START on setup (Space worked, undocumented), soak rows, the campaign-code copy button, and CONTINUE on loot and some victory screens.
- **Visual feedback:** Weak. I could rarely tell whether a card had been played, since RAM changed with no visible effect. Loot card faces rendered as blank grey panels after a pick. The Wellness Kiosk stayed on screen after the choice.

## 5. Focus questions (Bug hunting and edge cases)

1. **List every bug with its exact steps.** See section 7. The times are journal times, since I have no actions.log lines.
2. **Did Quit then Continue ever restore a different state from the one you left?** No. At 6.6m the HQ state (Heat 11, Schematics 20, Breaker 2 ready, Breaker 1 flatlined) came back identical. At 53m the title showed CONTINUE slot 1, run 10, Heat 100, and the save held.
3. **Did any input get lost or applied twice?** Lost: yes, constantly. Number keys 1-5 for cards, the no-soak row, END TURN and loot Continue all dropped presses. Applied twice: not confirmed. At 50.1m I pressed J and then the JACK IN button, and only one jack-in started. At the end, the quit presses after the time box were ignored by the harness. The title QUIT via the MORE menu was refused repeatedly, and Esc then opened the quit confirm.

## 6. Open feedback

- **Favourite moment or build:** Winning the first Clinic Gate fight at 1 HP by soaking Turret on turn 5. It was tense.
- **Biggest frustration / moment you wanted to quit:** The Elite fights at 7-19 HP, where the keys dropped presses and the no-soak row needed three presses.
- **One thing to change or add right now:** Make card keys and the soak, no-soak and SET rows reliably keyboard-driven. Show a visible armed or played state, and make Esc disarm a card before it opens the pause menu.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Fights, card keys | 3.0m onward; worst at 23.0m, 42.2m, 51.0m | Number keys play cards | Keys often silent; the mouse list worked | wrong | 0169, 0323, 0395 |
| 2 | Fights, soak and no-soak rows | 3.1m, 12.1m, 20.3m, 25.4m | Row press selects it | No visible change after several presses; keys 1-5 had no effect | wrong | 0014, 0084, 0143, 0187 |
| 3 | Fight, Esc | 28.6m, 33.7m | Esc disarms the armed card | Opened the pause menu | wrong | 0217, 0261 |
| 4 | Fight, Z undo | 30.7m-31.0m | Undo the armed Twist | "No card played this turn" | wrong | 0233 |
| 5 | Lost-fight confirm | 5.9m, 36.5m | One prompt | END TURN needed two presses; two different prompts | wrong | 0040 |
| 6 | Wellness Kiosk | 10.8m | Event closes after the choice | Screen stayed up; closed with Space | wrong | 0075 |
| 7 | Loot sheet | 4.6m, 16.1m, 17.3m, 39.1m | Cards visible, CONTINUE usable after the pick | CONTINUE greyed after the pick; cards rendered blank | wrong | 0126, 0304 |
| 8 | Result screens | 15.7m, 34.6m | Turn number matches the log | Banner turn number differed from my count | cosmetic | 0117, 0271 |
| 9 | Netrun failed | 49.6m | Heat +11 to +15 | Heat +6 shown | wrong | 0385 |
| 10 | Title QUIT | 53.3m-54.6m | QUIT works | Refused repeatedly; Esc opened the confirm | wrong | 0439 |
| 11 | Quit confirm | 54.6m | Distinct keys for cancel and quit | Both buttons show [A] | cosmetic | 0439 |
| 12 | Options hint row | 6.5m | Keyboard wording | Reads A / B / Y (controller) | cosmetic | 0045 |
| 13 | Route map | 5.2m, 11.3m, 19.1m, 43.8m, 48.3m | A safe room offered at low HP | Only fights or Adjuster rooms offered | wrong | 0033, 0336 |

**Confusion log:**
- 1.7m — setup screen — no START key hint shown; Space worked after Enter failed — about 15 seconds.
- 3.0m — first fight — soak rows ignored keys — never resolved; I used the mouse list.
- 25.5m — fight — Esc opened the pause menu instead of cancelling — resolved by Resume.
- 38.6m — victory versus defeat entries disagreed in my notes — trusted the defeat screen.
- 49.6m — Heat +6 on the failed screen versus the usual +11 or more — not resolved.

## 8. Summary

```
SUMMARY
handle: cinder_ivy
persona: PB-V2-006
focus: bug_hunting_edge_cases
build: a4bcf981b1e8100188293328ecc41bd520eedeac
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 9
raids_survived: 0
playtime_min: 57
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: just right
text_clear: no
op_picks: Breaker
weak_picks: Pull, Nudge, Spin 2
bugs: 13
top_frustration: Card number keys and soak rows ignored keyboard input, and forced Adjuster rooms at low HP ended runs.
top_change: Make card keys and soak/SET rows reliably keyboard-driven, show armed state, and make Esc disarm before opening the pause menu.
```