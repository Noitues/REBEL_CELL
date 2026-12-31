# Playtest feedback — quietcarrier · PTB1-SMOKE2 · build 65c489823f4c2c32ef46077873b52a536d924a4f · date not recorded

> Written by a Claude playtester that played Campaign B only through the screen and the game's own list of moves
> (docs/process/05_CLAUDE_PLAYTESTER.md; no mouse, no keyboard). Every claim below comes from what was on screen or in the
> move list; screenshot paths and actions.log times back the specific ones. "Not encountered" means exactly that.

## 1. General & session info

- **Playtester handle:** quietcarrier
- **Persona / focus / quirks:** Impatient skimmer / Pacing and session length / always picks the leftmost option; visits Terminals (no Terminal was reached in this session)
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, played through game moves. Audio off (the run is muted).
- **Build:** campaign-b @ 65c489823f4c2c32ef46077873b52a536d924a4f
- **Total playtime:** 10 minutes (68 actions, 51 steps, 1 session). That covers two campaigns that both ended in a wipe. The session's end outcome is the second wipe.
- **Campaign setup:** seed 3 for the second campaign. The first campaign started with Sapper (Ozzy) and the second with Fixer (Lux, implant Thorn Coat). Crew at the end: none. Lux was the last operative and was lost.
- **How far did you get?**
  - [ ] Stopped in the first fight / before the first street run finished (why)
  - [x] Campaign **lost**: the cell fell. Campaign 2 ended after 2 street runs, both lost to Firebreak, at Heat 26. Campaign 1 was also wiped, after Sepsis Cluster and Intake Daemon.
  - [ ] Campaign **won**
  - [ ] Campaign **abandoned**
  - Street runs: 2 started in campaign 2 (the first reached Firebreak and was lost). Operatives lost: all of them, 1 of 1 in each campaign after the Safety Net was spent. Rooms: Firebreak (twice) in campaign 2; Sepsis Cluster and Intake Daemon in campaign 1.
  - Highest site tier reached: T1 (a guess; I never read the tiers) · Sites claimed at the end: 0 of 15 · Crew: 0 active + 0 bench
  - Raids: 0 survived (none encountered), HQ integrity lost: not encountered · Final Heat: 26 · HQ integrity: 20/20 shown on the map, never touched
- **Overall enjoyment (1–10):** 3 — I lost four fights in ten minutes without understanding why, and that's on me for not reading, but the game did nothing to stop me.

## 2. Core gameplay & deckbuilding

- **Four-wedge fights (wedges, cards, energy, SEND IT, forecast, undo):**
  - Could you read, from the board alone, what each enemy piece would do to which wedge? No. The wheel was a jumble and I never worked out the forecast.
  - Did the forecast ever differ from what happened at SEND IT? Not known. I never read it.
  - Did undo feel safe to experiment with? Not encountered.
  - Could you tell what each wedge and each card did, and when it fired? Not really. Small dim cost numbers, and many wedges labelled JAMMED with no explanation (0006.png).
  - Operative integrity in a fight vs the HUD number: the Firebreak defeat banner showed while the operative was still at 10 HP, so I didn't understand why the fight ended (0041.png). The HUD also said TURN 4 while the wheel said 2.
  - The benched operatives' ASSIST: not encountered.
  - The guided first fight: I skipped it in campaign 1. In campaign 2 I followed it. The prompt "Play AMP on your ATTACK wedge" doesn't highlight which wedge (0006.png). I won it in 3 turns.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: can't judge. I spammed Range, Amp and Overclock on the leftmost attack wedge.
- **Synergies & archetypes:**
  - No build came together. I never made deck choices.
- **Card text & clarity:** No. Tiny text, unexplained terms (JAMMED, free losses, signature virus), and the forecast legend uses identical swatches for "you gain" and "helps".

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a street run was about 1.5–2 min each when I lost fast; I never completed a run. Whole campaign: about 5 min each, which is too short only because I kept dying.
- **The street & its rooms:** I could not tell what a room held before entering. Rooms 11/12/13 had no explanation. No MAINFRAME, TERMINAL or rack encountered.
- **City map & HQ:** site choices felt meaningless to me. The map labels (E3.T3 and the like) are unreadable on the busy city, and the dispatch panel only says "Hover a site." The HQ WORKSHOP was not encountered.
- **Heat:** I couldn't predict it. It jumped from 0 to 13 after each lost fight with no explanation (0017.png, 0042.png), and reached 26 at closure.
- **Raids:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 2 — the losses felt like my own doing, not luck.
- **Losing an operative & meta-progression:** It felt earned, because I never read anything. The Safety Net saved the first loss, then the cell was gone. The end screen says "THREAT NEUTRALIZED / CASE CLOSED" for a loss, which is confusing. I did want to restart right away.

## 4. UI & audio

- **Information in a fight:** poor. Dim forecast legend text, cluttered wedges, and the defeat banner covers the wheel (0024.png).
- **Information outside a fight:** the map is hard to parse. The tiny "Hover a site." hint is the only guidance. "Operative", "Crew", "Roster" and "5 SLOTS" overlap in meaning. The street screens show no avatar and no prompt (0008.png, 0035.png).
- **The move list:** not judged in detail.
- **Visual feedback:** the victory and defeat banners were slow and the Continue boxes were annoying. Impact otherwise unremarkable.

## 5. Focus questions (Pacing and session length)

1. Which part of the loop felt too long? Too short? — The fights felt long because each turn needs several actions. The campaign was too short for me, since the cell was wiped in about 5 minutes.
2. Which animation or transition did you most want to skip? — The victory and defeat banners over the wheel, then the Continue box, and the wall-of-text extraction summary.
3. Would you start another street run right now? Why or why not? — Not really. I can't tell what I'm doing wrong and the game doesn't push me to find out. I stopped when the lunch break ran out.

## 6. Open feedback

- **Favourite moment or build:** winning the Training Wheel tutorial in 3 turns with no damage in campaign 2.
- **Biggest frustration / moment you wanted to quit:** the Firebreak defeat banner appearing while my operative was still at 10 HP (0041.png), then the Heat jump of +13 with no reason given.
- **One thing to change or add right now:** make the forecast readable at a glance, and say in plain words why a fight was lost and why Heat went up.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Firebreak fight | 8.1m | Defeat only when the operative hits 0 | DEFEAT banner with the operative at 10 HP | wrong (or unexplained) | 0041.png |
| 2 | Firebreak fight HUD | 9.4m | Turn counter matches the wheel | HUD says TURN 4, wheel says 2 | cosmetic | 0049.png |
| 3 | Campaign-over screen | 5.1m | Loss wording | "THREAT NEUTRALIZED / CASE CLOSED" on a loss | cosmetic | 0025.png |
| 4 | Operative select | 1.3m | Readable implant names | Sticky note covers the implant name | cosmetic | 0003.png |
| 5 | Screen after the first start | early | A menu or prompt | Blurred map with no UI at all | wrong | 0002.png |
| 6 | Map and street | 2.0m onward | Visible objective or prompt | No avatar, prompt or marked sites | wrong | 0035.png |

**Confusion log:**
- 2.0m — street — what rooms 11/12/13 are — never resolved.
- 3.6m — Operative Extracted — why Heat jumped by 13 — never resolved.
- 8.1m — Firebreak defeat — why the fight ended at 10 HP — never resolved.
- 3.1m onward — fights — what the forecast means — never resolved, because I never read it.

## 8. Summary

```
SUMMARY
handle: quietcarrier
persona: impatient-skimmer
focus: pacing-session-length
build: 65c489823f4c2c32ef46077873b52a536d924a4f
outcome: LOST
netruns_completed: 0
operative_deaths: 2
raids_survived: 0
playtime_min: 10
enjoyment: 3
rng_fairness: 2
netrun_length: just right
campaign_length: too short
text_clear: no
op_picks: Ozzy, Lux
weak_picks: none
bugs: 6
top_frustration: Losing fights and gaining Heat with no readable reason; the forecast is illegible at a glance.
top_change: Make the forecast and the loss/Heat reasons plain and readable.
```