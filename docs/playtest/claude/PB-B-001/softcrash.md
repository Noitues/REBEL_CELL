# Playtest feedback — softcrash · PB-B-001 · build 085cfb10fa8e589d1082a17c188352676a747971 · date not recorded

> Written by a Claude playtester that played Campaign B only through the screen and the game's own list of moves
> (docs/process/05_CLAUDE_PLAYTESTER.md; no mouse, no keyboard). Every claim below comes from what was on screen or in the
> move list; screenshot paths and actions.log times back the specific ones. "Not encountered" means exactly that.

## 1. General & session info

- **Playtester handle:** softcrash
- **Persona / focus / quirks:** Min-maxer / Readability of what the screens show / opened the pause menu once (done at 5.4m); the "spend every Cycle at the first shop" quirk never applied, since no shop was seen
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, played through game moves. Audio off (the run is muted).
- **Build:** campaign-b @ 085cfb10fa8e589d1082a17c188352676a747971 (the brief names 65c48982; I report the session build)
- **Total playtime:** 10 minutes (61 actions, 54 steps, 1 session)
- **Campaign setup:** seed not clearly known (the pause menu showed "SEED 2" in the header and "3" in the field). Starting operatives: Sapper (Pyre), Gunner (Marksman Chip), Hacker (Trash Filter). Crew at the end: none (0/6).
- **How far did you get?**
  - [x] Campaign **lost**: the cell fell after 2 street runs, at Heat 26 (no raid happened)
  - Street runs: 2 started, 0 completed, 2 operatives lost (the first in the Sepsis Cluster fight in room 12 of site C1; the second in the Intake Daemon fight at site B1)
  - Highest site tier reached: T1 · Sites claimed at the end: 0 of 15 · Crew: 0 active + 0 bench
  - Raids: 0 survived, HQ integrity lost in total: 0 · Final Heat: 26 · HQ integrity: 20/20
- **Overall enjoyment (1–10):** 3 — the campaign ended in about 10 minutes before I could test any system beyond the first fights.

## 2. Core gameplay & deckbuilding

- **Four-wedge fights (wedges, cards, energy, SEND IT, forecast, undo):**
  - Could you read, from the board alone, what each enemy piece would do to which wedge? Not well. Stacked digits (e.g. 8/2/4/3 on the same wedge) were unreadable even zoomed (0013, 0016, 0050, 0051), and the legend for the 6/7 arrows and x1 mute icons was too small to map.
  - Did the forecast ever differ from what happened at SEND IT? I did not log a result-versus-forecast mismatch in numbers. Both fights were lost with the forecast sometimes in my favour (7 vs 5 on T5–T7, 10 vs 2 on T8), and I recorded no figure showing why those turns still ended with HP falling from 11 to 3. The screen never explained how the score is computed (0020).
  - Did undo feel safe to experiment with? Not tested explicitly. I did try Amp, Hot and Spike on wedges and watched the preview change.
  - Could you tell what each wedge and each card did, and when it fired? Only partly. The purple virus badge numbers had no legend (0016).
  - Operative integrity in a fight vs the HUD number: HP read clearly (11/15 → 8/15 → 3/15 in the Intake Daemon fight).
  - The benched operatives' ASSIST: not encountered.
  - The guided first fight: skipped via the SKIP move.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: not enough data. Two Range cards were stuck unplayable in hand at 0 energy on turn 4 (0020).
- **Synergies & archetypes:** no build came together in the time I had. I tried Overclock+Amp on wedge 0 and Hot, but nothing held up over a fight.
- **Card text & clarity:** No. The sticky-note implant text overlaps the implant names on the start pick (0003), and the wedge digit stacks are confusing.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a street run was too short (~2–4 min each, both ending in defeat); the whole campaign was too short (~10 min).
- **The street & its rooms:** I only saw three "fight" choices (11/12/13) with no difficulty or reward info, so the choice was blind. The street screen still showed the city map or big purple blocks with no room nodes (0007, 0026). MAINFRAME shops, TERMINAL events and the rack were not encountered.
- **City map & HQ:** tier-1 sites show no reward or modifier label, only T3 sites do, so the first picks were blind. Recruiting, stationing and the HQ WORKSHOP were not encountered. Crew started at 1/6 with 5 recruit slots.
- **Heat:** the bar was clear (13 after the first extraction, marks at 25 RAID/50/75/100 PURGE). It ended at 26 with no raid taking place.
- **Raids:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — I could not tell whether the losses came from RNG or from the unreadable forecast.
- **Losing an operative & meta-progression:** it did not feel earned, because the screen never said why the fights were lost (0022). The extraction slip showed Heat +13 and Safety Net used once. I could not say whether HP regenerates between runs, and I had no credits to act. The campaign-over screen offered no continue.

## 4. UI & audio

- **Information in a fight:** the forecast total is readable, but its breakdown is not. The defeat banner covers the wheel (0021, 0053).
- **Information outside a fight:** the Heat bar, the extraction slip and the end screen (crew 0/6, 0 of 15 held, Heat 26, HQ 20/20, hacks 0/5) are clear. C1 still looked unclaimed after the failed run (0023).
- **The move list:** nothing beyond the screen's contents was noted.
- **Visual feedback:** not judged in depth; the defeat banner was clear but hid the wheel.

## 5. Focus questions (Readability of what the screens show)

1. Which screen did you have to zoom on most to decide, and what was hard to read? — The fight wheel. The stacked forecast digits on each wedge (4/7/2/1, 8/2/4/3) stayed ambiguous even enlarged (0013, 0016, 0051), and the legend was tiny.
2. Did any result differ from what the screen previewed? — I logged no numeric mismatch. Forecasts like 7 vs 5 and 10 vs 2 still led to HP loss in the Intake Daemon fight, and the screen did not explain how the forecast turns into damage.
3. Which number or word did you need and not find on the screen? — A breakdown of how the forecast score is calculated, a legend for the purple virus badge numbers, the reason a fight was lost, whether HP regenerates between runs, and room rewards or difficulty on the street and tier-1 sites.

## 6. Open feedback

- **Favourite moment or build:** none; the pause menu was the cleanest screen.
- **Biggest frustration / moment you wanted to quit:** the unreadable wedge digits in the Intake Daemon fight at HP 3/15 (0051), where I could not plan around the forecast.
- **One thing to change or add right now:** a per-wedge forecast breakdown with a legend, shown without overlapping digits.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity (crash / blocker / wrong / cosmetic) | Shot |
|---|---|---|---|---|---|---|
| 1 | Start pick | 2.3m | Readable implant names | Sticky-note text overlaps the names | cosmetic | 0003 |
| 2 | Street | 3.1m, 5.7m | Room nodes and labels | Purple blocks or the city map, three bare "fight" options | wrong | 0007, 0026 |
| 3 | Fight wheel | 3.9m–9.4m | Readable forecast per wedge | Stacked overlapping digits | wrong | 0013, 0016, 0051 |
| 4 | Defeat banner | 4.9m, 9.6m | Wheel visible with the cause of defeat | Banner covers the wheel, no reason given | cosmetic | 0021, 0053 |
| 5 | Pause menu | 5.4m | One clear seed | Header "SEED 2" vs field "3" | cosmetic | 0024 |
| 6 | Map | 5.3m | C1 marked as failed | C1 still shown as unclaimed | cosmetic | 0023 |

**Confusion log:**
- 3.1m — street — three identical "fight" choices — I picked 12 blind.
- 5.6m — map — unclear whether HP regenerates between runs — I ran again at 11/15 and lost.
- 9.3m — fight — forecast 4 vs 8 with unreadable stacked digits — unresolved.

## 8. Summary

```
SUMMARY
handle: softcrash
persona: min-maxer
focus: readability
build: 085cfb10fa8e589d1082a17c188352676a747971
outcome: LOST
netruns_completed: 0
operative_deaths: 2
raids_survived: 0
playtime_min: 10
enjoyment: 3
rng_fairness: 3
netrun_length: too short
campaign_length: too short
text_clear: no
op_picks: Sapper, Gunner, Hacker
weak_picks: none
bugs: 6
top_frustration: Stacked, overlapping forecast digits on the wedges made fights unplannable and the cause of defeat was never explained
top_change: Add a per-wedge forecast breakdown with a legend and no overlapping digits
```