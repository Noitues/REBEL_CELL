# Playtest feedback — deadreckon · PB-V2-004 · build 3517f50cb203c23d76a1d66d570a761c83a9bc36 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** deadreckon
- **Persona / focus / quirks:** Returning after a bad first try (novice) / City Grid, HQ and Heat / spends every Cycle at the first shop seen; prefers the on-screen keyboard shortcut.
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 3517f50cb203c23d76a1d66d570a761c83a9bc36
- **Total playtime:** 45 minutes (421 actions, 1 session; ended with Save & quit)
- **Campaign setup:** corporation Solace (Solace Biosystems), ICE 0, home server Standard, starting roster Breaker, campaign code not shown in my notes (the pause menu showed one, but I did not record it).
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (out of time; INCOMPLETE, saved at Heat 100 PURGE with Breaker 12 ready)
  - Netruns: 12 started, 0 completed, 11 operative deaths (Router and Elite/Adjuster fights, roughly layers 1-2; Breaker 12 was jacked in at the end).
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: 0
  - Raids: 0 survived, 0 nodes lost (a story raid was queued from about Heat 26 but I never saw one resolve)
  - Final Heat: 100 (PURGE) · Home server integrity: not shown
- **Overall enjoyment (1–10):** 3 — I lost eleven operatives in a row, mostly to attrition that I could not read in advance.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Not reliably. The preview kept showing losses, and the tower preview felt opaque to me.
  - Did the end-turn preview ever differ from what happened? Yes, in my view. On the Clinic Gate fight at 14.4–14.7m, the preview said "HP 0 after End Turn" for turns while my real HP fell 29, 21, 12 (0107–0109). Early on, soak previews promised less drain than I took (0035).
  - Did Z / rewind and the SET dial feel safe to experiment with? Not really. SET NEXT clicks showed no visible change for a while (0145–0147) and only lit yellow later (0149). I never used Z.
  - Brace and soak, guns and REPAIR: I partly understood them. Several soak clicks (Shield, Repair, Burst) gave no visible reaction (0126, 0253, 0356). I guessed at Brace vs Repair (0276).
  - The Adjuster flag on the map: it showed as a red ADJ flag, and those fights killed me most often (0187, 0256, 0290, 0325, 0358). I took it mostly because nothing else was pressable.
  - Stars and the lineup strip: I saw the step strip ("a Repair lands in 2 turns") but not much else. Not enough to say.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen. Strike, Brace and Spin 3 were my picks for readable effects.
  - Useless / never worth picking: none confirmed. Nudge spam did not save me.
- **Synergies & archetypes:** No strategy came together. The deck was a pile of Strike, Brace, Spin and Pull (14 cards), and I never felt a plan form.
- **Card text & clarity:** No. The red "every soak and SET loses" warnings were clear, but the Heat arrow notation and the preview numbers were not. I also had no on-screen explanation of the tower.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a netrun ran about 3–8 min (I died in rooms 1–2 each time). The whole campaign length cannot be judged: just right / too short / too long are all unproven.
- **Netrun map & encounters:** Mostly Clinic Gate Router fights, then an Adjuster fight, repeating. I saw a Wellness Kiosk event (+10 HP for +2 Heat) and a Cache (card pick), but few real choices. At low HP the pressable list often had only an Elite room, so the route felt decided for me. I never reached a Rest or Rack.
- **City Grid & HQ:** Site choice was effectively one option, T1 Solace Bio. I spent my Schematics on a Breaker at the first shop (15), and after that I held 5 and could never afford anything. Defense showed Armory 0/6, so there was nothing to install. COOL, CLEAN, repair and station: not encountered. There were no surplus Schematics.
- **Heat:** It rose after every flatline: 0, 11, 26, 39, 50, 61, 72, 83, 94, 100. Flatline was about +11, with +2 per Elite and +6 once the cap was near. The Site card's "IF FLATLINED" line is readable, but I never saw what Heat did to fights. Thresholds (NOTICED, FLAGGED, HUNTED, PURGE) were visible, but no raid ever resolved for me, so I cannot say if they are fair.
- **Tide raids:** not encountered (a story raid was queued but never played).
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered. I only saw the free rookie hire after the whole crew was flatlined.
- **RNG & fairness (1–5):** 4 — I entered fights at 3–6 HP because HP does not recover between rooms, and the only route was often an Elite.
- **Permadeath & meta-progression:** The first loss felt earned, since I had ignored defence. Later ones felt like a spiral: HP carries over, there is no reachable Rest, and each death added Heat. I did not reach any unlocks.

## 4. UI, controls & audio

- **Information in combat:** Run HP, RAM and the red loss warnings were easy to see. The preview and tower outcome were hard to trust.
- **Information outside combat:** The map-key legend is hidden behind a small button, and the Heat arrow notation is cryptic. I could not find how Heat changes costs, or how to cool it.
- **Controls:** Space to skip and end turn, and Enter to confirm, worked. END TURN needs a second press when the turn loses, and the first press looks like nothing happened. The route CONFIRM stayed greyed with a room picked (0243–0246). Soak and SET buttons often showed no reaction (0065, 0126, 0253, 0323). The [Q W E] header hint did nothing when I tried W (0147).
- **Visual feedback:** The victory and defeat banners were clear. Card plays gave little feedback I noticed. A black transition screen appeared after wins (0237, 0277, 0343).

## 5. Focus questions (City Grid, HQ and Heat)

1. Could you predict how much Heat an action would add or remove before doing it? Partly. The Site card showed "IF FLATLINED +11", and that matched flatlines. The Elite entry (+2), the Kiosk (+2) and the route add-ons (+4, +13) were a surprise. I never found anything that removes Heat.
2. Did you ever feel stuck with no good Site to take? Yes. Only T1 Solace Bio was ever reachable, and from Heat 94 every outcome was bad.
3. What did you spend Schematics on, and did it feel worth it? One Breaker (15) at the first shop. That operative died in the first fight. After that I had 5 and could not afford a recruit or a boost.

## 6. Open feedback

- **Favourite moment or build:** The Breaker 8 run on the T1 Site (0276): Brace vs Repair kept me at HP 30 for several turns.
- **Biggest frustration / moment you wanted to quit:** The Router fight at 6/30 HP with the "HP 0 after End Turn" preview and dead-looking Shield soak buttons (0125–0130).
- **One thing to change or add right now:** Make the end-turn preview match what actually happens, give visible feedback on soak and SET clicks, and let HP recover (or guarantee a Rest) between rooms.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Fight preview | Clinic Gate turns 2–5 (14.4–14.7m) | Preview matches real HP | Preview said HP 0 while real HP dropped 29→21→12 | wrong | 0107–0109 |
| 2 | Soak/SET buttons | 9.0m, 16.8m, 32.2m, 44.2m | Visible selection | No visible reaction on clicks | wrong | 0065, 0126, 0253, 0356 |
| 3 | Route CONFIRM | 30.0–31.4m | Room 4 confirms | CONFIRM stayed locked until I picked another room | wrong | 0243–0246 |
| 4 | END TURN | 7.5m, 36.2m | End turn on first press | Needed a second press, first did nothing visible | cosmetic | 0053, 0289 |
| 5 | Fight log | 21.5m | Consistent result | Journal said lost at HP 5, screen said WON at HP 7 | cosmetic | 0175, 0176 |
| 6 | HQ crew | 32.8m | Rookie hire control in the list | None in the press list; a Breaker was still ready | cosmetic | 0262 |

**Confusion log:**
- 9.0m — Clinic Gate fight — no-soak line never registered — about 3 min, unresolved.
- 19.0m — SET NEXT — clicks and W key showed no change — about 3 min, resolved when it lit yellow.
- 30.0m — route map — CONFIRM locked on room 4 — about 1.5 min, resolved by picking another room.
- 36.6m — HQ at Heat 100 — what Heat does to costs — unresolved.

## 8. Summary

```
SUMMARY
handle: deadreckon
persona: PB-V2-004
focus: City Grid, HQ and Heat
build: 3517f50cb203c23d76a1d66d570a761c83a9bc36
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 11
raids_survived: 0
playtime_min: 45
enjoyment: 3
rng_fairness: 4
netrun_length: just right
campaign_length: just right
text_clear: no
op_picks: Strike, Brace, Spin 3
weak_picks: none
bugs: 6
top_frustration: HP never recovers between rooms and the previews misled me, so every operative died and Heat climbed to 100
top_change: Make the end-turn preview accurate, show soak/SET clicks, and add reachable healing and a way to lower Heat
```