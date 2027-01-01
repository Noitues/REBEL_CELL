# Playtest feedback — saltlamp · PB-V2-002 · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** saltlamp
- **Persona / focus / quirks:** Genre veteran (expert) / Pacing and session length / always picks the rightmost option when two choices look equal
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
- **Total playtime:** ~79 minutes (863 actions, 752 steps, 1 session)
- **Campaign setup:** corporation Solace, ICE 0, home server Standard, starting roster: Breaker (the only one unlocked), campaign code not shown
- **How far did you get?**
  - [x] Campaign **lost**: home server **BREACHED** after 9 netruns, in a raid triggered by Heat 77 (past the major-raid threshold of 75), which forecast CITY LOST
  - Netruns: 9 started, 0 completed, 9 operative deaths (Router layer 1 ×2, Server Rack/Adjuster room ×2, Router ×3 with the Adjuster running them, Elite Adjuster ×3 at the end of runs; exact layers not always logged)
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 0 survived (CELL HOLDS); every raid forecast 12/12 DAMAGED; the last was BREACHED, home 25→0. Nodes lost (DOWN / TAKEN): not encountered
  - Final Heat: 72 (after the last raid) · Home server integrity: 0/50
- **Overall enjoyment (1–10):** 3 — HP attrition with no heal and forced elites killed every run, and the raid loop gave no real decisions.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Not well recorded. The previews were usable, but they mostly showed HP loss on every option.
  - Did the end-turn preview ever differ from what happened? Not encountered.
  - Did Z / rewind and the SET dial feel safe to experiment with? Partly. I over-pressed z once and landed in a fresh fight (0045). At 2 HP rewind was greyed out (0207/0208). Key plays like "1+Enter" often did nothing visible, so I fell back to clicking cards.
  - Brace and soak, guns and REPAIR: I understood Brace as soak and took it often. REPAIR was in the shop ("mends the tower (2 HP)"). I did not see enough slice firing to judge it further.
  - The Adjuster flag on the map: it did change my route early, and I dodged ADJ rooms whenever there was a choice. Later the flag carried no information because everything was flagged, and a forced ADJ room at low HP killed me repeatedly.
  - Stars (challenges) and the lineup strip: I got 0–2 of 3 challenges per fight but never saw them steer my play. Lineup strip not encountered.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen. Brace was the default pick because the offers were weak.
  - Useless / never worth picking: the filler commons (Shove, Pull, Spin 2, Nudge). The rewards read as flavourless and nearly interchangeable.
- **Synergies & archetypes:** No. The deck was a pile of basic cards (Strike, Brace, Trigger, Twist, Scorch) with no archetype pull. Fights ran 5–6 turns and cost a lot of HP. At low HP most cards showed "Not playable now".
- **Card text & clarity:** No. The card art is placeholder-like, and the text is tiny and dim on teal. The star defense card appeared as raw "defense card honeypot_node". The shop info box reads like a debug string.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short (~5–8 min each, since runs died early); whole campaign just right to slightly short (~79 min), ended early by the death spiral.
- **Netrun map & encounters:** They repeated. Almost every node was a Router fight with the same feel. Few events (Wellness Kiosk, Recall Van), one REST, one Mainframe shop per couple of runs. Routes often had a single option, so the choice was fake. There were no heal nodes on the 4-room tower.
- **City Grid & HQ:** Site choices were not meaningful, since only T1 Solace Bio was offered. Recruiting was a free rookie Breaker every time, which makes operative death cost nothing. HQ spending was one legal option (PATCH HOME).
- **Heat:** I could read the meter, but each jack-in added +11 and the raid thresholds arrived on a schedule. At 75+ the Adjuster ran every Router. It felt like a ratchet toward a forced loss. The HUD Heat sometimes disagreed with the HQ figures (e.g. 33 vs 44, 50 vs 61), which was confusing.
- **Tide raids:** The Infected Tide raid forecast was 12/12 DAMAGED under HOLD, JAM and SHIFT every time. The plan said only the ghost (+5 Heat) changes it, so guards and shifts did nothing. This was a non-decision, and I never understood how the hand cards mattered. Raids started automatically after a wipe, and DECAY was a no-op every time. The final raid was CITY LOST ×4 on all routes. The playout needs a SKIP click.
- **INFECTED, DOSE and Bug cards:** I carried 1 DOSE into a run once but never saw what it did. INFECTED origin and Bug cards: not encountered.
- **HQ step after a raid:** The cost was clear, but only PATCH HOME was ever legal (repair, clean and install were greyed), so it was a fake choice. The DONE button ignored two mouse clicks once.
- **RNG & fairness (1–5):** 4 — the first fight cost 27 of 30 HP (0033), and forced Adjuster rooms at low HP killed me repeatedly.
- **Permadeath & meta-progression:** Losing operatives did not feel earned, because free rookies replace them. Nothing made me want to restart right away.

## 4. UI, controls & audio

- **Information in combat:** Previews were readable, but RAM often hit 0–1/4 with a depleted hand. I did not log notes on the piles or the lineup.
- **Information outside combat:** The route map is the weak spot. The nodes are tiny, only one shows a number, the ADJ tags are illegible, and the legend is tiny. The shop tooltip covers the clerk panel. The Heat tooltip is cramped. FRONT and the "D 0" badge are unexplained. "Clinic Gate" turned out to be a fight, not a heal, so the name misled me.
- **Controls:** Mixed. Enter on CONFIRM did nothing on the route window (0121, 0295). Number key + Enter often did nothing in fights (0317, 0453). z toggles the overview and rewinds, which is easy to hit by accident. The SAVED chip looks clickable but is not.
- **Visual feedback:** Not much recorded. The cityscape intro is skippable with Space. The raid playout needs SKIP.

## 5. Focus questions (Pacing and session length)

1. Which part of the loop felt too long? Too short? — The raid sequence (draw, plan, forecast, response, playout, HQ step) felt too long for what it offered, because the outcome was locked every time. Fights at 5–6 turns dragged, with few playable cards. The runs themselves were too short because they ended in death. Run times were about 5–8 min each.
2. Which animation or transition did you most want to skip? — The raid playout, which needs a SKIP click, plus the DECAY step that did nothing every raid. The cityscape intro was skippable, which was fine.
3. Would you start another netrun right now? Why or why not? — No. Heat ratchets up, HP never recovers, and the forced elites at low HP make every run feel already lost. Nothing I picked changed the outcome.

## 6. Open feedback

- **Favourite moment or build:** The Wellness Kiosk event, with its clear deltas next to each option, and the grid-style overview map as a planner.
- **Biggest frustration / moment you wanted to quit:** Entering a forced Elite Adjuster at 1/30 HP with no heal on the route (0582–0600), and again at 8 HP in netrun 8.
- **One thing to change or add right now:** Guarantee a heal or REST before each forced elite, and make raid responses change the forecast so the plan step is a real decision.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Route window | Enter on CONFIRM (13.3m, 29.4m) | Confirms the room | Nothing; the mouse was needed | wrong | 0121 / 0295 |
| 2 | Fights | Number key + Enter (31.4m, 44.4m) | Plays the card | No visible change | wrong | 0323 / 0453 |
| 3 | HQ raid step | Click DONE twice (22.7m) | Proceeds | Ignored; keyboard worked | wrong | 0223 |
| 4 | Loot | Star reward display (48.0m) | Card name | Raw id "defense card honeypot_node" | cosmetic | 0491 |
| 5 | Heat HUD | After HQ jack-in (34.4m, 48.0m, 73.7m) | Matches the HQ figure | Showed 33/50/66 vs 44/61/77 | wrong | 0350 / 0492 / 0709 |
| 6 | Map HUD | After the kiosk (13.7m) | HP 14 | Showed 4 on the first frame | cosmetic | 0124 |
| 7 | Loot payout | Payout panel (19.9m) | Heat 19 | Panel said 0 while the header said 19 | cosmetic | 0190 |
| 8 | Shop | Tooltip (0574/0678) | Readable clerk panel | Tooltip covers the clerk text | cosmetic | 0678 |
| 9 | Route map | Toasts (0117/0428/0447) | Legend visible | SAVED / Taken toast covers the button and legend | cosmetic | 0428 |
| 10 | Campaign end | Final screen (78.8m) | A visible continue button | No button, only "MORE BELOW" | wrong | 0752 |

**Confusion log**
- 5.9m — route overview — pressed z by accident and flipped the overview — ~1 min, resolved by trial.
- 6.8m — fight — z too many times, landed in a fresh fight — unclear whether rewind crosses fights.
- 8.4m — route — "Clinic Gate" was a fight, not a heal — resolved on arrival.
- 40.4m — SAVED chip — looked clickable, did nothing — resolved by giving up.
- 53.3m — route map — 3D view hid the reachable rooms, GRID VIEW was no clearer — unresolved.
- 77.8m — raid forecast — could not tell how hand cards connect to the plan — unresolved.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: saltlamp
persona: PB-V2-002
focus: pacing
build: b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
outcome: LOST
netruns_completed: 0
operative_deaths: 9
raids_survived: 0
playtime_min: 79
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: just right
text_clear: no
op_picks: Breaker
weak_picks: Shove, Pull, Spin 2, Nudge
bugs: 10
top_frustration: Forced Adjuster elites at very low HP with no heal on the route, plus raids whose forecast never changed
top_change: Guarantee a heal before forced elites and make raid responses actually change the forecast
```