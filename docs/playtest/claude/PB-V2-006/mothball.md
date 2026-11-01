# Playtest feedback — mothball · PB-V2-006 · build a4bcf981b1e8100188293328ecc41bd520eedeac · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** mothball
- **Persona / focus / quirks:** Genre veteran / Menus, navigation and information / prefers the keyboard shortcut whenever one is shown on screen
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ a4bcf981
- **Total playtime:** 28 minutes (269 actions, 1 session)
- **Campaign setup:** corporation Solace, ICE not shown, home server Standard, starting roster 2 Breakers at 30 HP, campaign code not shown
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: out of time; quit via pause menu in netrun 4, fight 2, turn 4. INCOMPLETE)
  - Netruns: 4 started, 0 completed, 3 operative deaths (all in Adjuster fights: netrun 1 L3 Router/Adjuster fight, netrun 2 L4 Server Rack Adjuster, netrun 3 L2 Adjuster fight)
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 0 survived, 0 nodes lost (the queued STORY RAID never played before HQ)
  - Final Heat: 35 · Home server integrity: not shown
- **Overall enjoyment (1–10):** 3 — Three forced Adjuster fights at low HP, with no route agency, killed three operatives and made it feel unwinnable.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Mostly. The lineup strip and rings were readable, but there was no legend for PAY/PAC.
  - Did the end-turn preview ever differ from what happened? Not noticed.
  - Did Z / rewind and the SET dial feel safe to experiment with? Not encountered.
  - Brace and soak, guns and REPAIR: the red warning "every soak and SET loses" was clear. I did not get a feel for what each slice did beyond that.
  - The Adjuster flag on the map: it did change my route planning, but the funnel still put me into the Adjuster three netruns in a row. The overview highlighted a different node than the one I walked (0201.png), so the plan misled me.
  - Stars and the lineup strip: a STAR defense card (Tar Pit) and a STAR MEND +2 HP auto-loot appeared with no explanation. They did not steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless: Nudge/Shove/Spin hands with no damage in netrun 2 fight 1 felt dead. I skipped the Twist/Brace/Pull pick as filler.
- **Synergies & archetypes:** Not enough time. I took Scorch, Strike (twice), Shove and Twist for front-loaded damage. The deck was a pile of 14-15 cards and no strategy came together.
- **Card text & clarity:** No — PAY/PAC, "defense card" and the star rewards are unexplained.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short in practice (~3-5 min each, ended by a wipe); whole campaign not completed (~28 min played).
- **Netrun map & encounters:** Routers repeated, and the Adjuster was forced. After the first fight the map often offered exactly one room, with no heal option. The Event/Wellness Kiosk (5 to 15 HP) was the only heal.
- **City Grid & HQ:** Site choices were minimal: only Solace, Standard home and Breaker were unlocked. The hire flow was inconsistent: after the first wipe Breaker 2 was auto-filled, after the second a manual free-rookie hire was needed.
- **Heat:** Predictable. The site card shows where a flatline sends it (24 to 35, 35 to 46), and the failed screen breaks down the Heat gain. The queued STORY RAID never actually played.
- **Tide raids:** Not encountered.
- **INFECTED, DOSE and Bug cards:** Not encountered.
- **HQ step after a raid:** Only hiring was seen. It was clear.
- **RNG & fairness (1–5):** 4 — Arriving at an Adjuster fight at 8-10 HP three times, after plain fights that cost 17-23 HP.
- **Permadeath & meta-progression:** Losses felt like route design, not skill. The Netrun failed screen was clear. Unlocks are all priced and locked, so there was no pull to restart.

## 4. UI, controls & audio

- **Information in combat:** Dense. The lineup, rings and end-turn loss preview were readable. Deck/discard/draw pile access was not something I logged.
- **Information outside combat:** The route overview was useful, but room links are not shown on the map itself. Node icons are tiny and hard to tell apart (0202.png). The "STORY RAID after this netrun" chip is cramped and unclear.
- **Controls:** Number keys 2 and 4 gave no visible change until I used the control press first, which was bad for a keyboard player. Result and defeat screens listed no continue control (Enter or Space worked). Loot hid a second card pick, and I nearly left it via PROCEED.
- **Visual feedback:** The loot screen rendered fully black once (0064.png). Screenshots lagged on the previous frame several times.

## 5. Focus questions (Menus, navigation and information)

1. Which piece of information did you look for and fail to find? — Room links on the route map itself, a legend for PAY/PAC, and what a defense card or star does. I also could not tell whether MEND +2 HP was applied, since HP still read 25/30 on the loot screen.
2. Which screen took the most clicks to do something simple? — Loot. Several card picks sat behind separate screens, a second pick stayed open after I took one, and PROCEED nearly dropped it. Result and defeat screens also had no visible continue button.
3. Did hover and right-click inspect behave consistently? — Not tested. Keys behaved inconsistently, though: number keys did nothing until the control was pressed first.

## 6. Open feedback

- **Favourite moment or build:** Netrun 4 fight 1 (25/30 HP left, two or three card picks) and a plain fight with a clean win.
- **Biggest frustration / moment you wanted to quit:** The third forced Adjuster fight at 10 HP, with every row at -10 and no line.
- **One thing to change or add right now:** Give route choice at each level and a guaranteed heal before the Adjuster, and show the room links on the map.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Loot screen after fight 2 | 7.1m | Visible loot | Fully black frame, controls still pressable | wrong | 0064.png |
| 2 | Result/defeat screens | 4.6m, 6.9m, 22.6m | A continue control | None listed; Enter/Space needed | wrong | 0221.png |
| 3 | Route overview vs. walked node | 20.9m | Plan matches the node I walked | Highlight differed; Cache link was from another node | wrong | 0201.png |
| 4 | Screenshots after loot | 12.6m, 14.5m, 20.8m | Current frame | Lagged on the previous frame | cosmetic | 0114.png |
| 5 | Number keys in fight | 2.7m, 3.1m, 15.3m | Key plays card | No visible change until the control press | wrong | 0014.png |
| 6 | HQ after wipe | 17.1m | Consistent hire | Auto-fill once, manual once | cosmetic | 0166.png |
| 7 | HQ after netrun 3 | 22.9m | STORY RAID plays | Chip unchanged, no raid | wrong | 0224.png |

**Confusion log:**
- 2.7m — fight turn 1 — PAY/PAC and key presses unclear — resolved by trial.
- 4.9m — loot — what a defense card is — never resolved.
- 26.2m — loot — a second pick was still open — resolved by the leave warning.
- 25.8m — loot — MEND +2 not reflected in HP — unresolved.

## 8. Summary

```
SUMMARY
handle: mothball
persona: PB-V2-006
focus: menus-navigation-information
build: a4bcf981b1e8100188293328ecc41bd520eedeac
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 3
raids_survived: 0
playtime_min: 28
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: just right
text_clear: no
op_picks: Breaker
weak_picks: Nudge, Shove, Spin
bugs: 7
top_frustration: Route funnels into a forced Adjuster fight at low HP with no heal or choice, three netruns running
top_change: Offer real route choice and a heal before the Adjuster, and show room links on the map
```