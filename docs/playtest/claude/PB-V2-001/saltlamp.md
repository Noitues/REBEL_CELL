# Playtest feedback — saltlamp · PB-V2-001 · build 1a2de54f5cddc2c9719aa29f72125c7064633338 · date not recorded

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** saltlamp
- **Persona / focus / quirks:** Explorer / completionist / Story, writing and tone / right-click every new card or icon before using it
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 1a2de54f5cddc2c9719aa29f72125c7064633338
- **Total playtime:** 120 minutes (1534 actions, 1120 steps). The game was saved and quit once, at the time box.
- **Campaign setup:** corporation Solace Biosystems, ICE not shown, home server standard (home 50/50), starting roster Breaker (rookie Breakers were hired free repeatedly). The pause menu showed the campaign code field (RC1-solace-0-1-home_standard-breaker).
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: out of time, INCOMPLETE; many bugs slowed me down)
  - Netruns: roughly 12 started and none completed. Operative deaths: many. In the Waves/Router layout, repeated Clinic Gate Router losses wiped the roster several times. In the wheel-combat layout, Breaker 1 was bricked by a Collections Agent (about 85 min) and Breaker 2 by the Recall Unit in an Elite fight (about 100 min). No Server Rack reached.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: 0
  - Raids: 3 held/clean by the log (raid 3 HOLDS and raid 4 HOLDS, plus an early HOLDS); several others ended DAMAGED. Nodes lost: not encountered.
  - Final Heat: 21 · Home server integrity: 35/50 after the last raid, then patched (final value not recorded)
- **Overall enjoyment (1–10):** 4 — the writing is charming, but combat input and previews fought me constantly.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read which slices each wave would hit and when? Partly. The "lands T+1/T+2" markers helped, but the end-turn preview showed "HP -0" on turn 1 whatever I played and only became informative from turn 2. The Adjuster was tagged "out of range" with no reason given.
  - Did the end-turn preview ever differ from what happened? Yes. Brace never showed a soak in the preview after repeated staging (about 58 min). The raid forecast said "12 of 50 home" while the playout took 15 from HOME alone (about 29 min, 0290.png).
  - Did Z / rewind and the SET dial feel safe? No. Z was ignored in the fight, UNDO was often greyed out, and SET clicks showed no visible change.
  - Brace and soak, guns and REPAIR: Brace was understood from its text, but its effect was invisible in the preview. Guns and REPAIR: not encountered.
  - The Adjuster flag on the map: the route panel said "The Adjuster runs: L1N0…" with no explanation. It did not change my route.
  - Stars and lineup strip: the LOST panel listed challenges like "broken_slices -> defense_card" with no plain-words explanation. They did not steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen. Siphon (heal on Good) and Stim Patch (heal 12) were my picks when HP was low.
  - Useless / never worth picking: Mirror Flip, which is blocked by any enemy Resist. Trigger often showed "dealt 0".
- **Synergies & archetypes:** No strategy came together. The deck stayed a small pile (10 to 11 cards) and I could not play it cleanly because of input problems.
- **Card text & clarity:** Mixed. In the wheel combat, hover and right-click text was clear (Jolt, Overdrive, Fine Tune, Mirror Flip). In the Router fight, right-click and hover gave no tooltip, only a one-line subtitle. Confusing items: "drone ends here" vs "lands here", Spin vs wheel, and the loot tooltip saying "drag onto CARDS" when drag is unavailable.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** Router netruns were short, because I lost in about 4 to 6 turns. Wheel fights ran long (14 turns vs the Billing Daemon, 10 vs the Recall Unit). Whole campaign: too long for the grind, and not completed in 120 min.
- **Netrun map & encounters:** I saw Clinic Gate fights, an Event (Wellness Kiosk), an Elite and a Noodle shop node. Routers repeated heavily. I never reached a Mainframe or Server Rack.
- **City Grid & HQ:** The Market (Warm Cache 10, Overclocked Deck 15, Field Kit 20) was clear and its tooltips were useful. The free rookie hire was well signposted, though the CREW tab was hard to find and was clipped on screen.
- **Heat:** I could see it rise (11 per flatline, 74 near RAID AT 75), but it ran up to about 74 through repeated losses. I could not really manage it.
- **Tide raids:** The DECAY and DRAW panels were clear. PLAN often locked to "12 of 12 DAMAGED" with greyed controls, and it was not explained how to change that. A FORECAST/BACK cycle eventually unlocked it. HOLD, SHIFT and JAM: not encountered as choices.
- **INFECTED, DOSE and Bug cards:** not encountered beyond the DOSE and ghost counters, which I did not understand.
- **HQ step after a raid:** Prices and greyed-out reasons were clear (Patch Home +15 for 15, Cool 25).
- **RNG & fairness (1–5):** 4 — the Router losses felt driven by an unreadable preview and dead inputs rather than by luck.
- **Permadeath & meta-progression:** The "Tell the Cell it was worth the Cycles" line made losses feel acknowledged. Locked crew cards showed Held-credit costs but no readable descriptions, so I had no pull to restart.

## 4. UI, controls & audio

- **Information in combat:** RAM, HP and the preview list were visible. The tiny card text and wheel labels were low contrast, and the cards overlapped the DECK and DISCARD counters.
- **Information outside combat:** The CREW, MARKET and DEFENSE tab labels were cut off at the left edge, and the HUD top bar was clipped. The map legend was hidden by the "Taken:" toast. Meanings of FRONT, the "D 0" badge and "R0" were never explained.
- **Controls:** Unreliable. JACK IN, LOOT, CONTINUE, ROUTE VIEW, and card and target clicks often needed many tries, and Enter or Space sometimes worked instead. Number keys were often ignored. The Router wave header froze on "the Adjuster runs it" for several turns. At the end, the pause-menu QUIT TO DESKTOP did not take effect for about 8 minutes (watchdog notes).
- **Visual feedback:** The wheel previews were good and matched results in the tutorial. In Router fights, card plays gave almost no visible confirmation.

## 5. Focus questions (Story, writing and tone)

1. **Which piece of writing stuck with you?** The ticker line "The voice giving the orders in the district does not breathe between sentences. I have the tapes." Close behind: "Tell the Cell it was worth the Cycles", the Second-Hand Rumor terminal (a cousin who heard it from a night-shift tech), the Wellness Kiosk's "The fine print is longer than the kiosk", the "OURS NOW" graffiti and the "Stay unlicensed." ticker line.
2. **Was any text confusing, inconsistent or rules-speak where it should be fiction?** Yes. Router fight text was pure rules-speak with no fiction. The result panel was three rule lines. Terms are mixed: operative, rookie, Breaker and crew; "flatline" used both as a Heat stat and as a status; Collections Agent vs Drone; room, node and rack; OVERVIEW vs GRID VIEW. The toast reads "Taken: , added to your deck" with no card name. The jargon is unexplained: DOSE, ghost, FRONT, L1N0 and "sat DOWN".
3. **Did you understand who the Cell is fighting and why?** Only partly. The tutorial's Heat & Banking box and the Solace ticker lines (patient data sold, the cap raised) suggest a corporate-oppression, pirate-radio resistance. The Router fights never say who the Adjuster is, and the raid and infection side has no story explanation. I know the Cell steals Schematics from Solace, not the larger stakes.

## 6. Open feedback

- **Favourite moment or build:** The tutorial fight, where each mechanic got its own box and the preview matched the result, plus the ticker and terminal writing.
- **Biggest frustration / moment you wanted to quit:** The Router fights, where a Nudge card would not register after about twenty clicks and the preview showed HP -0 on turn 1. Losing an entire roster to a fight whose inputs were not working came second.
- **One thing to change or add right now:** Make card and target clicks and the confirm buttons reliable, and give Router cards real tooltips.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Campaign map JACK IN | 8.5–8.8m, 15.4m, 30.1–30.4m, 103.1m | Click starts the netrun | Many clicks ignored, then a "routi" terminal prompt appeared and the transition eventually loaded | wrong | 0096.png, 0097.png |
| 2 | Router fight cards | 10.0–11.6m, 19.0–21.2m | Right-click or hover shows a tooltip, and plays register | No tooltip, and Nudge was dropped from hand after about twenty clicks with RAM unchanged | blocker | 0206.png |
| 3 | Router end-turn preview | 11.1m, 28.2m, 58.0m | Preview matches the result and shows Brace soak | "HP -0" on turn 1, Brace never showed a soak | wrong | 0555.png |
| 4 | Loot toast | 23.6m, 37.0m, 59.9m | "Taken: Strike, added to your deck" | Empty card name, blank card faces | wrong | 0243.png |
| 5 | Loot and fight-won CONTINUE/LOOT | 36.4m, 84.0m, 107.0m | Click proceeds | Clicks ignored, Space or Enter sometimes worked | wrong | 0356.png |
| 6 | Router wave header | 67.2–69.7m | Wave resolves | Stuck on "the Adjuster runs it" for several turns | wrong | 0648.png |
| 7 | Raid PLAN lock | 45.2–47.4m, 62.8m | Plan editable | HOLD locked to 12/12 DAMAGED, with controls greyed and no explanation | wrong | 0599.png |
| 8 | Raid forecast vs playout | 29.3–29.6m | Home loses 12 or less | Home lost 15 from the beam alone | wrong | 0290.png |
| 9 | Router Adjuster | 31.1–32.3m | Reason shown for range | Tagged out of range, Strike would not take | wrong | 0308.png |
| 10 | Wheel combat targeting | 90.7–93.4m, 105.5–106.2m | Click a wheel to apply Fine Tune, Jolt or Mirror Flip | Mouse clicks did nothing | blocker | 0821.png |
| 11 | Pause menu Quit to Desktop | 112.2–120m | Quits to desktop | No exit for about 8 minutes (watchdog level 1) | blocker | 1115.png |
| 12 | Route and CONFIRM | 52.4–53.2m, 110.4–111.6m | ROUTE VIEW or CONFIRM works | Clicks ignored across many tries | blocker | 0970.png |
| 13 | Blank grid and map after fights | 23.1m, 51.5m, 59.5m | Map draws | Dark screen with only the HUD | wrong | 0238.png |
| 14 | HQ and map UI | various | Readable | Clipped tab labels, corrupted panels, and the toast over the legend | cosmetic | 0691.png |
| 15 | Netrun main menu | 77.4–78.0m | New campaign opens | Button ignored across 6 clicks | wrong | 0724.png |
| 16 | Locked crew cards | 7.9–8.0m | Description on right-click | Nothing readable | cosmetic | 0089.png |

**Confusion log:**
- 17.1m — Router fight — preview "HP -0" lines — about 1.5 min, resolved after queuing two Triggers.
- 21.2m — Router fight — whether the vanished Nudge was played — unresolved.
- 45.2m — Raid PLAN — how to unlock — about 2 min, resolved by a FORECAST/BACK cycle.
- 81.7m — Wheel fight vs Billing Daemon — what Resist 1 means and how to kill it — never resolved, so I sent the turn blind.
- 105.2m — Wheel fight — "drone ends here" vs "lands here" wording — never resolved.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: saltlamp
persona: explorer-completionist
focus: story-writing-tone
build: 1a2de54f5cddc2c9719aa29f72125c7064633338
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 10
raids_survived: 3
playtime_min: 120
enjoyment: 4
rng_fairness: 4
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: Siphon, Stim Patch
weak_picks: Mirror Flip, Trigger
bugs: 16
top_frustration: Card, target and confirm clicks were ignored in Router fights and on the map, and the previews were misleading
top_change: Make card, target and confirm input reliable, and give Router cards real tooltips and fiction
```