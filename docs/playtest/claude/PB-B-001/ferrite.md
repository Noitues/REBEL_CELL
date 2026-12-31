# Playtest feedback — ferrite · PB-B-001 · build 085cfb10fa8e589d1082a17c188352676a747971 · date not recorded

> Written by a Claude playtester that played Campaign B only through the screen and the game's own list of moves
> (docs/process/05_CLAUDE_PLAYTESTER.md; no mouse, no keyboard). Every claim below comes from what was on screen or in the
> move list; screenshot paths and actions.log times back the specific ones. "Not encountered" means exactly that.

## 1. General & session info

- **Playtester handle:** ferrite
- **Persona / focus / quirks:** Returning after a bad first try (novice) / Raids and the HQ defense / takes every card reward; spends every Cycle at the first shop seen (neither came up: no card reward and no shop were seen)
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, played through game moves. Audio off (the run is muted).
- **Build:** campaign-b @ 085cfb10fa8e589d1082a17c188352676a747971
- **Total playtime:** 7 minutes (40 actions, 1 session)
- **Campaign setup:** seed 2, starting operative Ozzy (Sapper); crew at the end: none (0/6 alive)
- **How far did you get?**
  - [ ] Stopped in the first fight / before the first street run finished (why)
  - [x] Campaign **lost**: the cell fell (every operative lost) after 2 street runs, not in a raid, at Heat 26
  - [ ] Campaign **won**
  - [ ] Campaign **abandoned**
  - Street runs: 2 started, 0 completed, 1 operative lost (Ozzy, Intake Daemon fight, second attempt). The first attempt ended in an extraction via Safety Net.
  - Highest site tier reached: T1 · Sites claimed at the end: 0 · Crew: 0 active + 0 bench
  - Raids: 0 survived, 0 HQ integrity lost in total · Final Heat: 26 · HQ integrity: 20/20
- **Overall enjoyment (1–10):** 3 — I lost twice to the same fight without ever understanding the forecast, and the campaign was over in 7 minutes.

## 2. Core gameplay & deckbuilding

- **Four-wedge fights (wedges, cards, energy, SEND IT, forecast, undo):**
  - Could you read, from the board alone, what each enemy piece would do to which wedge? No. The forecast arrows and the LOSE marks stayed unreadable to me for the whole session.
  - Did the forecast ever differ from what happened at SEND IT? Can't say, because I couldn't parse it well enough to compare.
  - Did undo feel safe to experiment with? Not encountered.
  - Could you tell what each wedge and each card did, and when it fired? Only partly. The wedge numbers, the speaker-x badges and "JAMMED" are never explained on screen.
  - Operative integrity in a fight vs the HUD number: no, it did not read clearly. Both Intake Daemon fights were reported as lost with hp_lost=0, while I still had 11/15 HP in the first and about 11/15 in the second. I lost without ever seeing my HP drop, and the loss felt unexplained.
  - The benched operatives' ASSIST: not encountered.
  - The guided first fight: it was readable enough, but SEND IT was refused as "no such move" on turns 2, 3 and 4 even though the button was on screen. The refusals were intermittent and I had to work around them. I finished the fight, won in 4 turns, and Ozzy was at 5/15 afterwards.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen
  - Useless / never worth picking: none seen. I only played AMP, Blast, Range and Spike on the attack wedge.
- **Synergies & archetypes:**
  - Ozzy (Sapper): no build came together. I saw no card rewards, so the deck never changed.
- **Card text & clarity:** easy to understand at a glance? No. Confusing items: forecast arrows and legend, wedge numbers, "JAMMED", the "corp gains" vs "you gain" lines, and the Operative / Crew / Roster terms.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a street run was too short to judge (about 1.5–2 min per fight); the whole campaign was too short (7 min) because I was wiped out.
- **The street & its rooms:** I saw one street with three rooms that looked identical, and I couldn't tell what any of them held before entering. I picked room 11 both times. No MAINFRAME, TERMINAL or rack was encountered.
- **City map & HQ:** the five tier-1 sites gave no information to choose between them, so I just picked B1. I opened the HQ workshop with 0 credits and couldn't buy anything: repair, build and city services all had prices I couldn't pay. The HQ screen has no clear primary action. After the first loss only one operative was left, and I saw no way to rebuild.
- **Heat:** I couldn't predict it. The first loss gave +13, and I ended at 26. The thresholds are labelled Cool, Noticed, Flagged and Hunted, but I never reached a raid.
- **Raids:** not encountered. The campaign ended before any raid, so I saw no BRIEF, PLAN, SEND IT playback or AFTERMATH.
- **HQ step after a raid:** not encountered. I only visited the HQ workshop once, after the first loss.
- **RNG & fairness (1–5):** 4 — the second Intake Daemon loss, with Ozzy alone and no credits, felt like a spiral I couldn't escape.
- **Losing an operative & meta-progression:** the loss did not feel earned, because I never understood why I lost with HP still left. I didn't want to restart right away, though the New Campaign button is offered. The end screen is headed "THREAT NEUTRALIZED" in green, which reads like a win.

## 4. UI & audio

- **Information in a fight:** the cards and energy were fine, but the forecast, the wedge numbers and the "LOSE" marks were not. The legend text is tiny and low contrast. In the guided fight, "your ATTACK wedge" was ambiguous because several wedges showed swords.
- **Information outside a fight:** the city map's dispatch panel only says "Hover a site." and the site codes (T1, B1 and so on) have no legend. The HUD terms "Operative 15/15" and "Crew 1/6" overlap, and "HQ 20/20" is not explained. The street screen showed no clear interactable.
- **The move list:** it left out SEND IT while the button was visibly on screen. It was refused as "no such move" repeatedly on turns 2–4 of the guided fight (0010, 0012–0014) and later offered again.
- **Visual feedback:** I couldn't judge impact well. The fights ended in defeat without my HP changing, so hits didn't feel connected to the result.

## 5. Focus questions (Raids and the HQ defense)

1. Did the outcome of the playback match what you expected after your plan? Not encountered. I never reached a raid, so I have no slots or weapons to report.
2. Did you understand why your HQ integrity changed, and what a raid reaching the HQ means? Not encountered. HQ stayed at 20/20 the whole run, and I only know it was labelled "HQ 20/20" without explanation.
3. Did a raid feel like a puzzle you could solve, or a tax? Not encountered. The loss came from the street fights, before any raid.

## 6. Open feedback

- **Favourite moment or build:** the guided Training Wheel fight, once the forecast arrows started to make sense after the first turn.
- **Biggest frustration / moment you wanted to quit:** losing the second Intake Daemon fight with Ozzy alone and 0 credits, then seeing the "THREAT NEUTRALIZED" screen.
- **One thing to change or add right now:** explain the forecast and the LOSE marks properly in the first real fight, and show why a fight was lost (what hit which wedge) on the defeat screen.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity (crash / blocker / wrong / cosmetic) | Shot |
|---|---|---|---|---|---|---|
| 1 | Guided fight, turns 2–4 | SEND IT at 2.1m–2.9m | SEND IT accepted when its button is on screen | Refused as "no such move" repeatedly, then offered again | wrong | 0010, 0012, 0013, 0014 |
| 2 | Intake Daemon fights | 4.5m, 6.5m | Loss tied to visible HP loss | Lost with hp_lost=0 while Ozzy still had HP | wrong | 0025, 0037 |
| 3 | Campaign-over screen | 6.6m | Loss framed as a loss | Green "THREAT NEUTRALIZED" headline, with "CAMPAIGN OVER" in the top bar | cosmetic | 0038 |
| 4 | HQ workshop | 4.7m | Clear currency and readable prices | Credits 0 in the top bar vs "20 Credits" in the Workshop; prices overlap slot icons | cosmetic | 0028 |
| 5 | Start of session | 1.3m | A visible prompt or UI | A blurred screen with no text or buttons | cosmetic | 0002 |

**Confusion log:**
- 2.1m — guided fight turn 2 — SEND IT refused as "no such move" while visible — about 0.8 min, resolved by retrying until it was offered again.
- 3.4m–6.3m — both Intake Daemon fights — forecast arrows and LOSE marks unreadable — never resolved.
- 4.7m — HQ workshop — no clear next step and no credits — not resolved, I went back to the map.
- 6.6m — campaign-over screen — a win-style headline on a loss — resolved by reading the cause line ("every operative of the cell is gone").

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: ferrite
persona: PB-B-001
focus: raids-hq-defense
build: 085cfb10fa8e589d1082a17c188352676a747971
outcome: LOST
netruns_completed: 0
operative_deaths: 1
raids_survived: 0
playtime_min: 7
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: too short
text_clear: no
op_picks: Ozzy
weak_picks: none
bugs: 5
top_frustration: Lost the Intake Daemon fight twice without being able to read the forecast or see why HP-wise I lost
top_change: Teach the forecast and LOSE marks properly and show why a fight was lost on the defeat screen
```