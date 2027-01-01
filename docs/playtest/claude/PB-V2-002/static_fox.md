# Playtest feedback — static_fox · PB-V2-002 · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** static_fox
- **Persona / focus / quirks:** Explorer / completionist, intermediate / Readability and accessibility / right-click new cards first; avoid Elite Routers (I failed at this twice by accident, see section 7)
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
- **Total playtime:** 120 minutes (1109 actions, 956 steps; the game was quit and resumed once, via CONTINUE at about 104 min)
- **Campaign setup:** corporation Solace Biosystems, ICE 0, home server home_standard, starting roster Breaker (later hires Breaker 2, 4, 5, 6, 7), campaign code RC1-solace-0-1-home_standard-breaker
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (out of time). INCOMPLETE, saved at Clinic Gate.
  - I never found the TUTORIAL button (not in the main list or the MORE menu), so I skipped it.
  - Netruns: about 6 started, 2 fully completed in the sense that the room was cleared and left; 5 Router/Elite fights lost. Operative deaths: several Breakers flatlined (Router at Clinic Gate, Elite Adjuster, T1 Router, Final Rack Router, Final Rack Router at 2 HP, Elite Adjuster). Exact per-netrun count is not clearly recorded.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 5 Infected Tide raids resolved. Raids 2 and 3 HOLDS (the latter with Ghost on HOME, +5 Heat); raids 1, 4 and 5 DAMAGED (HOME 50→35, 50→30, 30→10 before patching). No nodes lost to DOWN/TAKEN were reported.
  - Final Heat: 59 · Home server integrity: 48/50 after the last patch (HOME was 10 after raid 5, then Patch Home +38)
- **Overall enjoyment (1–10):** 4 — the fights are interesting, but I spent most of the session fighting the map picker, options hunts and the quit flow instead of playing.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Only partly. At large text the preview list ran off the right edge ("slice 2 SHIELD, sli...") and the step strip, challenge text and card popups overlapped. The soak rows were readable as text.
  - Did the end-turn preview ever differ from what happened? Several times it was hard to trust. Examples: T1 Site Router at 30 HP, where the "-8" preview was accurate and I ended on 2 HP. In the Final Rack Router at 1 HP the preview read HP 0, then -14 next turn with no visible reason. In an Adjuster fight the soak rows read -16 while the end-turn text read -13. The fight banner and the HUD also disagreed on run HP several times (12 vs 10, 4 vs 2).
  - Did Z / rewind and the SET dial feel safe to experiment with? Not really. SET +0/+1/+2 often showed identical numbers in the preview, so I could not tell what it changed. UNDO and REWIND were often greyed with no reason shown. Shift+Z sometimes did nothing.
  - Brace and soak, guns and REPAIR: I understood Brace as blocking a slice's landing. Soak rows (Shield, Burst, Turret) were legible as text. When many rows were identical (turn 4 of an Adjuster fight) the soak choice felt meaningless.
  - The Adjuster flag on the map: it was a small red "ADJ" flag, and I used it to avoid rooms, but I could not always read it. The lash itself was not clearly readable to me.
  - Stars (challenges) and the lineup strip: challenges (break at most 2 slices, trigger 4 or more units, take at most 1 pip) read fine as text but did not steer my play much. I was surviving.
- **Card balance & utility:**
  - Overpowered / automatic picks: none clearly seen. I took Trigger several times because it was offered often.
  - Useless / never worth picking: none confirmed. Trigger cards sometimes appeared greyed with no stated reason (unaffordable or unplayable?).
- **Synergies & archetypes:** No strategy came together. The deck felt like a pile of Nudge, Spin, Strike, Brace, Trigger, and I was usually too low on HP to plan.
- **Card text & clarity:** No, mostly. Card tooltips read fine at large text, but they covered neighbouring cards and the payout text. The loot tooltip said to drag onto the CARDS tag, which I cannot do. The deck is called CARDS, DECK and STICKERS in different places. Right-click often gave no tooltip in fights.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too long in wall-clock terms because of picker problems (~15–20 min each); whole campaign not completable in 120 min.
- **Netrun map & encounters:** I saw Routers, an Elite Adjuster, a Terminal event, a Mainframe shop (nothing affordable at 40 cycles), a Cache, and a Rest on the overview map that I never reached. Router fights at Clinic Gate repeated a lot.
- **City Grid & HQ:** the Site choice was always T1 Solace Bio, so it was not meaningful. Recruiting was confusing: a free HIRE Breaker card in CREW was the fix for a silent JACK IN with a flatlined crew, and nothing told me so. The CREW button ignored clicks at one point. MARKET Breaker costs 15 Schematics.
- **Heat:** I could see the thresholds (major raid at 25, "next threshold at 60", Elite Frequency +25%) in tooltips, but the numbers are tiny. Heat rose from 11 to 64 over the session.
- **Tide raids:** PLAN, FORECAST, RESPONSE and aftermath were clear and honest: forecasts of "12 of 12 DAMAGED under HOLD" matched the outcome. Guard placement gave no visible effect when the plan was locked. Only the Ghost on HOME (+5 Heat) changed the outcome to HOLDS. That is understandable but feels like a forced choice.
- **INFECTED, DOSE and Bug cards:** INFECTED appeared only as greyed HQ options ("no INFECTED card"). DOSE was shown as "1 held, carry" with no explanation. Bug cards: not encountered.
- **HQ step after a raid:** clear. Patch Home costs Schematics, and greyed options give red reasons in text. DONE ignored mouse clicks once and Enter worked.
- **RNG & fairness (1–5):** 3 — the Router fights at low HP felt unwinnable, but that was mostly my own HP bleed.
- **Permadeath & meta-progression:** losing operatives felt cheap because a free Breaker is offered right away. I was not driven to restart. Unlocks (Meridian 120, Halcyon 140, Orbital Commons 160) are gated behind held resources.

## 4. UI, controls & audio

- **Information in combat:** Run HP, RAM and the preview are present. The preview text is small, light grey on dark, and clips at the right edge. The SAVED banner covers the top-right of the HUD.
- **Information outside combat:** I never found the TUTORIAL button. Text Scale sits at the very bottom of the Accessibility tab with no index. The Rest node was only visible on the Overview map.
- **Controls:** Mouse clicks on map room markers were unreliable at 2.0x. Number keys plus Enter worked, but the CONFIRM label only updated sometimes. ROUTE VIEW often ignored clicks. Ring clicks for Trigger targeting did not register, but keys worked. Esc on the title opens a QUIT confirm. In a fight the Trigger key once opened the pause menu. The quit dialog ignored the mouse for a long time. The text scale slider would not take mouse clicks at the 2.0x end (keyboard arrows worked), and the scroll wheel nudged it down to 1.9x.
- **Visual feedback:** Card plays were hard to judge because the preview often did not update visibly. The Trigger target arrow was a clear yellow cue.

## 5. Focus questions (Readability and accessibility)

1. **Which screens clipped or overlapped at the large text scale?**
   - Run/netrun map: the left panel's first line ("Pick a room…") is clipped at the top and the panel covers roughly a third of the map.
   - Map legend: hidden behind the "Taken" toast.
   - Codex: MORE BELOW covers the last line of each entry, and the tab row clips (CLASSES cut off, "+12 >" crowds it).
   - Options: HIGH CONTRAST and Subtitles rows clipped behind MORE BELOW; the Heat Glitch caption reads "LIMITED // slo".
   - New Campaign target list: the bottom row (Orbital Commons, Classified) is cut off.
   - Fights: the preview list clips at the right edge, and the step strip, challenge text and card popups overlap.
   - Terminal event text is clipped at the top.
   - Campaign site panel: "No operative is alive. Open the..." is clipped.
   - Quit confirm: the KEEP GOING sticker overlaps its [B] hint.
   - The ROUTE VIEW button overlaps the 3D city view.
2. **Was anything hard to read against its background?** Yes. Fight preview lines and challenge lines are small grey on dark. The ADJ out-of-range label is low-contrast purple. The red reason text on greyed HQ options is faint. The Heat tooltip and the "(11) /100" text are tiny. The thin outline QUIT button against the bright KEEP GOING sticker reads as secondary. High Contrast helped panel sharpness noticeably, but did not fix the small text.
3. **Did any information rely on colour alone?** Several things leaned on it, though many had backups.
   - Map legend: walked (yellow) vs next (orange) rings differ only by hue.
   - Title: the faction selection outline is yellow only.
   - FLAGGED heat badge: orange.
   - The selected SET step: marked by a small yellow box.
   - Lane colours in fights.
   - Raid legend icons: small and coloured, though labelled.
   - Selection state on the loot cards: green corner brackets.
   - Backed by text/shape: soak rows (text), DAMAGED (icon + word), HQ greyed options (red reason text), colour-blind modes (word tags), the '>' marker on preview rows, and the event outcome chips (arrows).

## 6. Open feedback

- **Favourite moment or build:** The raid FORECAST was honest and readable: it said 12 of 12 DAMAGED and that is what happened. The colour-blind options with word tags are also a thoughtful touch.
- **Biggest frustration / moment you wanted to quit:** The map picker at large text, where I lost minutes looping on L3 and ended up in an Elite I was avoiding. A close second was the quit confirm that ignored the mouse for about 8 minutes.
- **One thing to change or add right now:** Make the netrun map room picker work at large text: a pickable room list with numbers, no clipped header, and a ROUTE VIEW button that responds.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Title | 5.2–6.0m | A TUTORIAL entry | None in main list or MORE; I skipped the tutorial | wrong | 0033.png |
| 2 | Run map, large text | 17.4–29.4m | Click or key selects a room, CONFIRM enables | Picker looped for ~10 min, defaulting to an Elite I avoided | blocker | 0161.png |
| 3 | City/run map | 71.0–72.9m, 79.7–80.9m | ROUTE VIEW responds | Button ignored clicks many times | wrong | 0516.png |
| 4 | Room picker, Final Rack | 94.7–96.6m | Room 2 key moves selection | Selection stayed on Elite; Enter started the Elite fight | wrong | 0706.png |
| 5 | Fight preview | 14.0–15.0m, 32.5–33.4m | Preview reacts to Brace/Pull/SET | Next-turn numbers appeared unchanged | wrong | 0209.png |
| 6 | Fight soak list | 62.5–66.4m | Rows usable | All rows -16 vs end-turn text -13; frozen for several minutes | blocker | 0452.png |
| 7 | Fight banner vs HUD | 89.6m, 92.1m | Same HP | Banner and HUD disagreed (12 vs 10, 4 vs 2) | cosmetic | 0679.png |
| 8 | Final Rack, 1 HP | 74.5–74.7m | Consistent preview | HP 0 on turn 1, -14 on turn 2 with same SET | wrong | 0540.png |
| 9 | Campaign map | 37.3–39.8m | CREW opens; jack-in message | CREW ignored click and Enter; jack-in worked after an Options detour | wrong | 0239.png |
| 10 | HQ jack-in | 101.5–104.4m | Message about crew | JACK IN silent with a flatlined crew; a free HIRE card was the fix | wrong | 0743.png |
| 11 | HQ step | 100.8–101.3m | DONE responds to mouse | Only Enter worked | wrong | 0740.png |
| 12 | Options text scale | 49.0–49.6m | Slider reaches 2.0x by mouse | Track clicks at the max end did nothing; wheel drifted it to 1.9x | wrong | 0332.png |
| 13 | Fight (T1, Final Rack) | 51.4–52.5m | Ring click targets Trigger | Ring clicks never registered; keys worked | wrong | 0353.png |
| 14 | Fights | 67.1–68.5m | Trigger key plays the card | Opened the pause menu instead | wrong | 0480.png |
| 15 | Quit confirm | 106.8–110.9m | QUIT [A] quits | Mouse and A/Enter ignored for ~8 min; title QUIT also failed to exit | blocker | 0859.png |
| 16 | Loot sheet | 42.2–42.5m | Pick Brace | Trigger was taken (popup covered the slots) | wrong | 0277.png |
| 17 | Card tooltips | 46.7m, 58.0m | Right-click gives tooltip | Often nothing | wrong | 0310.png |
| 18 | Hire flow | 76.1–76.4m | Click hires Breaker 5 | No response; roster read "0 living" while Breaker 5 showed READY | wrong | 0552.png |

**Confusion log**
- 5.2–6.0m — title — where is TUTORIAL — never found, skipped.
- 17.4–29.4m — run map — how to pick a room at large text — ~10 min; solved by number key + Enter, but it still landed on an Elite.
- 38.1–39.8m — campaign map — why jack-in is blocked — ~2 min; it cleared after an Options detour.
- 39.0–39.4m — options — where is Text Scale — ~7 steps of scrolling to the bottom of Accessibility.
- 62.5–66.4m — fight — frozen soak list — ~4 min, cleared by itself.
- 101.5–104.4m — HQ — silent JACK IN — ~3 min; solved by hiring the free Breaker.
- 106.8–116.0m — quit — nothing registered — ~9 min; Save & quit on the map worked.

## 8. Summary

```
SUMMARY
handle: static_fox
persona: PB-V2-002
focus: readability_accessibility
build: b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
outcome: INCOMPLETE
netruns_completed: 2
operative_deaths: 6
raids_survived: 2
playtime_min: 120
enjoyment: 4
rng_fairness: 3
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: Breaker
weak_picks: none
bugs: 18
top_frustration: Map room picker and ROUTE VIEW fought me at large text, and the quit dialog ignored input for about 8 minutes
top_change: Make the netrun room picker usable at large text scale, and fix the preview, clipping and quit-confirm issues
```