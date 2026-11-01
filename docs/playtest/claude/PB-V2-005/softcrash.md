# Playtest feedback — softcrash · PB-V2-005 · build 50288b46de20fd589b71020e581bcc2efdafb91a · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** softcrash
- **Persona / focus / quirks:** Keyboard-first player / Menus, navigation and information / Hoards Cycles and Schematics; visits Terminals (events)
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 50288b46de20fd589b71020e581bcc2efdafb91a
- **Total playtime:** 60 minutes (604 actions, 1 session; time box reached)
- **Campaign setup:** corporation Solace, ICE 0, Standard Home Server, starting roster Breaker (later rookies Breaker 2 to 12), campaign code: not shown (a "Campaign code" line appeared in the pause menu, but I never read its value)
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (out of time). The run is INCOMPLETE: I stopped at BREACH status with Heat 100, Breaker 12 at 30/30 on the route map.
  - Netruns: about 12 started, 0 completed, 11 operative deaths (Breakers 1 to 11). Deaths happened in Routers (Clinic Gate and Adjuster fights) and in Elite fights at L3.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: not encountered (a STORY RAID was queued from about Heat 39 onward but never played out). Nodes lost: not encountered
  - Final Heat: 100 (PURGE) · Home server integrity: 50/50 seen at HQ early on, final value not seen
- **Overall enjoyment (1–10):** 3 — I died over and over, and in fights the keyboard path to soaking and SET was unreliable.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read which slices each wave would hit and when? Partly. The end-turn preview gave totals. Often it showed only one row, and sometimes it contradicted itself (at 3 HP: "run HP 0 now, 3 next turn", 0301–0308). I treated it as a guide, not a promise.
  - Did the end-turn preview ever differ from what happened? Yes. At 11 HP in the Adjuster fight (0352–0360) I read the preview as lethal on every line, then it showed only -1 HP. In the same fight the preview went from -1 to lethal later (0362–0363). The turn counter also read TURN 4 while my log said turn 3 (0320).
  - Did Z / rewind and the SET dial feel safe to experiment with? Rewind was greyed after no card play (0110). Shift+Z did nothing there. I did not get to use SET much. SET chips showed Q/W/E hints (0130, 0446), but I mostly changed them by mouse.
  - Brace and soak, guns and REPAIR: Brace was playable by key 1 and was the one reliable card. Soak rows were the weak point (see section 4). A text like "nothing lands in 2 turns" under SET +2 was undecodable to me (0056).
  - The Adjuster flag on the map: it changed my route. At low HP I was forced into ADJ fights or Elites several times (0143, 0347, 0392). The lash itself read poorly in the fights I lost.
  - Stars (challenges) and the lineup strip: challenges were nearly always unmet and did not steer my play. MEND was earned once (0247).
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: Nudge, because its preview often broke SHIELD and BURST for a small gain (0019).
  - Taken in loot: Pull, Strike, Shove, Scorch, Twist, Brace.
- **Synergies & archetypes:** No strategy came together. I played every Breaker as a random pile, with Brace and Strike. The decks stayed around 13–14 cards.
- **Card text & clarity:** No. Confusing: the SET "lands in N turns" lines, the lethal red warnings that then turned out wrong, and unlabelled target numbers.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short in effect (~3–6 min each because of deaths). The whole campaign is not judgeable, since I never finished.
- **Netrun map & encounters:** L1 was always a pick of identical Clinic Gate fights. At L2/L3 I was often forced into one Adjuster fight or an Elite. I saw one Event (Wellness Kiosk, 0091) and two Caches (0138, 0471). Mainframes and Server Racks: not encountered. REST was always shown as L5, far away.
- **City Grid & HQ:** Site choice was always T1 Site, so I saw no real choice. Rookie hiring was free and quick. Home server integrity: 50/50 seen early. Installing nodes and stationing: not encountered.
- **Heat:** I could see it but could not manage it. Each flatline added +11 to +15, and Heat went from 11 to 100 in about 11 deaths. The site card warned about the jump on a flatline, which I liked.
- **Tide raids:** not encountered (only a STORY RAID chip).
- **INFECTED, DOSE and Bug cards:** not encountered beyond a DOSE challenge line that went unmet.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 4. At 7 HP (0144) and 16 HP (0475) the route offered only an Elite or Adjuster fight. That left no safe branch after a Cache or Event.
- **Permadeath & meta-progression:** the permadeath screen was clear about the cost (0061). It felt earned at first, then cheap, because the free rookie restarts at 30 HP into the same fights at higher Heat.

## 4. UI, controls & audio

- **Information in combat:** RAM, run HP and the end-turn preview were visible. Deck, draw and discard piles: not mentioned in my notes, and I did not find them. Target numbers for Strike/Trigger were never printed on the field (0448–0458). I had to read them off the side list.
- **Information outside combat:** the route overview (key Z, with CLOSE [Z]) was useful. It shows no HP or arrival info (0347). The map is very dark and the numbered nodes are tiny (screen audit, 0499).
- **Controls:**
  - Worked well: number keys 1-5 for cards (with some dead slots), Space to end turn, Enter to confirm a route room, Space to skip the intro, Z for the overview, Esc/RESUME in the pause menu, and [A] on SAVE & QUIT.
  - No key, or not shown or not working: JACK IN, hire rookie, picking a runner, loot card picks, CONTINUE/PROCEED on loot (often missing from the pressable list), BACK TO HQ, soak rows and SET chips (I first thought they had no keys, then found 1-6 sometimes responded), the Spin direction rows, the pause menu's Quit and Abandon Run, and Trigger target picking at first.
  - Esc in an armed-target state opened the pause menu instead of disarming (0215, 0453).
  - Space needed two presses to confirm a losing end turn, with the second press not clearly shown (0432).
  - No-soak rows often ignored the first press.
  - At the end, SAVE & QUIT [A] was shown but the list reported it covered, and the printed A key did not take it.
- **Visual feedback:** not judged in detail. The end-turn preview worked as feedback but was unreliable. The screen audit also flagged low-contrast text, such as the 'Space: SKIP' hint.

## 5. Focus questions (Menus, navigation and information)

1. Which piece of information did you look for and fail to find? — A soak row's key, and which unit each target number hits (never printed on the field). Also deck, discard and draw piles, which I never found. And any hint that the one-room route at L3 was coming, so I could have planned HP for it.
2. Which screen took the most clicks to do something simple? — The fight end-of-turn step (soak and SET rows): many repeated presses with no visible reaction (0218–0225 took about 8 steps). Second were the loot screens, where the card pick and then CONTINUE needed a mouse id or a fallback Enter. Third was the final quit confirm, where I pressed the printed A key about 30 times with no result.
3. Did hover and right-click inspect behave consistently? — Not encountered. I never tested hover or right-click inspect. Esc was inconsistent (disarm vs pause). The Pressable lists disagreed with what was on screen (CONTINUE missing, SAVE & QUIT "covered").

## 6. Open feedback

- **Favourite moment or build:** the Wellness Kiosk event showing its keys 1-3 on the rows (0091). It is the clearest screen in the game for a keyboard player.
- **Biggest frustration / moment you wanted to quit:** the Router fight at 3 HP (0298–0320). The preview contradicted itself, soak did not respond to keys, and I lost the Breaker with no clear reason.
- **One thing to change or add right now:** print a key on every soak row, SET chip, loot pick, CONTINUE and JACK IN, and make Esc disarm a card before it opens the pause menu.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Quit confirm | 58.5–60.1m, pressed A repeatedly | SAVE & QUIT [A] saves and quits | No effect; list reported it covered | blocker | 0543.png |
| 2 | Fight, armed card | 24.7m, 51.6m, Esc | Esc disarms the card | Opened the pause menu | wrong | 0215.png |
| 3 | Fight, end-turn preview | 34.0–34.5m, 3 HP | Consistent numbers | "HP 0 now, 3 later" contradiction | wrong | 0302.png |
| 4 | Adjuster fight preview | 39.8–40.3m | Stable lethal/non-lethal read | Flipped between lethal and -1 | wrong | 0360.png |
| 5 | Fight, card keys | 39.7–40.1m, 42.7m, keys 4 and 5 | Cards respond to number keys | Dead keys for several turns | wrong | 0357.png |
| 6 | Fight, no-soak/soak rows | 44.6m, 52.0m, 55.4m | Press selects the row | No visible reaction on first press | wrong | 0397.png |
| 7 | Loot / defeat screens | 15.8m, 17.7m, 47.4m | CONTINUE in the pressable list | Missing from the list | wrong | 0153.png |
| 8 | End-turn loss confirm | 49.3–49.5m | Clear second confirm | Space needed two presses, not shown on the key | cosmetic | 0432.png |
| 9 | Route map | 57.1m | Confirm names the selected room | Button names a room when none is selected (screen audit) | cosmetic | 0499.png |
| 10 | Rewind | 11.9m | Shift+Z rewinds | Greyed after no card play; Shift+Z did nothing | wrong | 0110.png |

**Confusion log:**
- 3.1m — Router fight turn 3 — Nudge preview and Trigger list ate keys, Esc silent — about 25 steps, resolved by a mouse press on the Spin direction row.
- 5.6m — Router fight turn 2 — SET +2 "nothing lands in 2 turns" — never decoded.
- 25.0–25.4m — Router fight turn 3 — armed Pull would not clear — about 8 steps, cleared only after pressing a soak row.
- 51.3–51.8m — Router fight turn 2 — Strike target numbers unlabelled — about 8 steps, resolved by reading the side list.
- 58.5–60.1m — Quit confirm — about 30 steps, never resolved.

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: softcrash
persona: PB-V2-005
focus: menus-navigation-information
build: 50288b46de20fd589b71020e581bcc2efdafb91a
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 11
raids_survived: 0
playtime_min: 60
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: just right
text_clear: no
op_picks: Breaker
weak_picks: Nudge
bugs: 10
top_frustration: Soak rows, SET chips, loot picks and CONTINUE had no working key, and the end-turn preview contradicted itself.
top_change: Print and honour a key on every control, and make Esc disarm a card before it opens the pause menu.
```