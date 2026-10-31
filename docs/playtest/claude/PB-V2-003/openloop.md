# Playtest feedback — openloop · PB-V2-003 · build 3dc8fe70d2e92c70647381cccfd93b470fe8abe4 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** openloop
- **Persona / focus / quirks:** Casual evening player (intermediate) / Waves fights and the tower / never uses undo or rewind, commits to each play
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 3dc8fe70
- **Total playtime:** about 70 minutes (958 actions, 726 steps; the game was closed and restarted by itself near the end)
- **Campaign setup:** corporation Solace Biosystems, ICE not shown, home server variant not shown, starting roster Breaker operatives (rookies hired free after each death), campaign code: the quit dialog called the save "BREACH", run 1. No other code shown.
- **How far did you get?**
  - [x] Campaign **abandoned** / could not continue (why: out of time, INCOMPLETE). The home server was not breached. Ended on the title screen after an automatic restart, with the save at Heat 100 and Breaker 11 ready.
  - Netruns: 10 started, 0 completed, 10 operative deaths (all in Router or Adjuster-run Router fights, layers 1–3). Breaker 11 was hired but never jacked in.
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: not encountered (a story raid was queued several times, and one was skipped past at about 54.8m, but I never saw an outcome). Nodes lost: not encountered.
  - Final Heat: 100 (PURGE band) · Home server integrity: not shown (HQ home was 50/50 early on)
- **Overall enjoyment (1–10):** 3 — I mostly felt I was guessing and losing, and the preview never explained why.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? Not really. The rings felt scarier than the numbers, and I never learned which slice was the dangerous one. The printed line ("lands in 2 turns: s4 Turret, s5 Shield") helped a little. The ADJ slice sat out of range on the outer ring and stayed a black box.
  - Did the end-turn preview ever differ from what happened? Yes, in feel.
    - Turn 5 of the second Router fight (about 15.0m): both soak rows said "ends the fight" (-7 and -6 at 15 HP). I ended on 10 HP and won.
    - Later Router fights said every row ended the fight (about 38.7m, 56.2m, 61.3m) and I survived each at 7–13 HP.
    - At 40.8m I ended turn 4 at 2 HP to test it, and it was right. At 49.8m and 59.1m it was also right.
    - So the lethal warning was sometimes right and sometimes not. I can't tell whether that is a bug or a pessimistic forecast.
    - Early on, turn 1 at 30 HP said -7 "whatever I do", while the next Router fight said -3 and another said 0. That swing is hard to trust.
  - Did Z / rewind and the SET dial feel safe to experiment with? Not tested, since I never undo. SET was awkward. Mouse clicks on SET +0/+2 often did nothing (about 3.7m, 49.1m), and the Q key moved only the highlight. I couldn't see what SET changed in the preview.
  - Brace and soak, guns and REPAIR: did you understand what each slice did and when it fired? No. I never understood soak and said so over and over. Brace didn't seem to stop a hit (about 3.1m). The soak rows often read the same, and the Burst, Shield, Turret and Repair soak rows never explained themselves.
  - The Adjuster flag on the map: did it change your route, and did the lash read clearly? It did change my route after the first time, because I avoided the ADJ rooms. The first Elite Adjuster room looked like a plain fight to me, so I felt tricked, and I died there at 14 HP. The lash itself didn't read clearly.
  - Stars (challenges) and the lineup strip: did they steer how you played? No. I saw "Challenges all unchecked" and "two met, two missed" but never played toward them.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen. Brace and Pull were my usual loot picks.
  - Useless / never worth picking: Nudge never showed what it changed. It was a turn-the-tower card that wouldn't take a tower click for me at 44–46m. Spin and Twist didn't show clear value either.
- **Synergies & archetypes:** no. Decks were rookie piles with one or two loot cards, and runs were too short to build anything.
- **Card text & clarity:** No. Confusing items: "Nudge +1/-1" targeting, "nothing lands in 2 turns", SET NEXT [Q W E], soak row names, and the preview rows cut off at the right edge (about 6.1m).

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too short in practice (about 5–10 min each, ended by death). Whole campaign: not judged, since I didn't finish.
- **Netrun map & encounters:** I mostly saw Router fights and a few Adjuster fights. I chose a Wellness Kiosk event once (+10 HP, +2 Heat, and the click only worked with the 1 key) and a Cache once. REST was usually far away and behind ADJ fights, so I arrived at low HP with no way to heal. "Clinic Gate" doesn't heal, which is misleading.
- **City Grid & HQ:** I only ever picked the T1 Site and hired the free rookie. I never used the other HQ options.
- **Heat:** every death raised it (11, 26, 39, 50, 61, 72, 83, 94, 100). I couldn't manage it, and it felt like a punishment spiral.
- **Tide raids:** not encountered (a story raid was queued but I never saw its plan or result).
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered, apart from recruiting the free rookie.
- **RNG & fairness (1–5):** 4 — starting HP and preview numbers swung a lot between identical-looking Router fights (-7 against 0 on turn 1).
- **Permadeath & meta-progression:** losing operatives felt unearned, because I never understood what to do differently. Another campaign doesn't appeal unless soak is explained.

## 4. UI, controls & audio

- **Information in combat:** RAM, HP and the preview rows were visible. The rows were cut off at the right edge, the soak meaning was unclear, and I couldn't tell which slice hits.
- **Information outside combat:** the map overview helped find REST, but the Elite flag was not plain enough for me. After fights the loot sheet and the map sometimes rendered near-black or blank, and CONTINUE was greyed for a moment.
- **Controls:** unreliable in places. Several clicks did nothing: SET buttons, END TURN, the Kiosk row, and Nudge/Spin tower targeting. Keys such as Q, 1 and Space worked when clicks didn't. Quitting at the end looped (see section 7).
- **Visual feedback:** the banners for won and lost fights were clear. Card plays didn't make landings feel clearly connected to the rings.

## 5. Focus questions (Waves fights and the tower)

1. Did what happened at the end of a turn ever differ from the preview? — Yes, in the lethal warnings. Turn 5 of the second Router fight (about 15.0m) said both soak rows ended the fight at 15 HP, and I finished at 10 HP and won. I saw the same pattern at 38.7m, 56.2m and 61.3m. At 40.8m, 49.8m and 59.1m the "ends the fight" warning was right. I never worked out why the early -7 turn-1 preview was so different from other fights.
2. How often were you choosing between real alternatives, and how often was there one obvious play? — Rarely a real choice. Most turns felt like one default play (Nudge or Brace, then end turn), or like a decided loss once the preview said every row ends the fight. The soak rows often looked flat, so alternatives didn't read as alternatives. I made a real choice only in a few early turns, such as picking the cheaper soak row.
3. Could you read where every unit would land, and what the Adjuster would do? — No. I could read a few "lands in 2 turns" lines, but not where each unit lands. The Adjuster stayed a black box: an out-of-range ADJ slice with no explanation, and I only saw it kill me.

## 6. Open feedback

- **Favourite moment or build:** the first Router win, where I scraped through at 4 HP and felt tense. I never got to a build I liked.
- **Biggest frustration / moment you wanted to quit:** soak never being explained, combined with starting every new run at low HP and with the Adjuster rooms. The endless quit-dialog loop at the end was also tiresome.
- **One thing to change or add right now:** explain soak and SET in the fight itself (one line each), and flag Elite or Adjuster rooms plainly on the map.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Fight, SET panel | Click SET +0/+2 (3.5–3.9m, 49.1m) | Selection changes | Clicks ignored; only Q moved the highlight | wrong | 0025.png |
| 2 | Fight, Nudge/Spin targeting | Click the tower (44–46m) | Card resolves | Clicks on the tower did nothing | wrong | 0437.png |
| 3 | Kiosk event | Click "Take the scan" (7.9m) | Row takes effect | Ignored twice; key 1 worked | wrong | 0057.png |
| 4 | Fight, END TURN | Several clicks (49.1m) | Turn ends | Clicks ignored | wrong | 0476.png |
| 5 | Pause/Quit | QUIT TO DESKTOP, then SAVE & QUIT (64.7–70.1m) | Game closes | Confirm dialog reappeared dozens of times; the game then closed and restarted by itself, and the loop repeated | blocker | 0659.png |
| 6 | Post-fight map and loot | After wins (15.4m, 24.7m, 47.4m) | Map and loot appear | Screen near-black or cards blank for a moment, CONTINUE greyed | cosmetic | 0360.png |
| 7 | Map | Run HP shown as 30 where 50 was expected (2.5m) | Not clear | HP 30/30 from the start | cosmetic | 0012.png |

**Confusion log:**
- 3.1m — Router fight — Brace didn't stop the hit — never resolved
- 13.6m–14.4m — Router fight turn 3 — soak rows looked flat — never resolved
- 9.2m — Map — the Elite room read as plain — resolved after the loss
- 44m–46m — Nudge targeting — about 2 minutes lost, gave up
- 58.3m — Adjuster fight — what the ADJ slice does — never resolved

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: openloop
persona: PB-V2-003
focus: waves-tower
build: 3dc8fe70d2e92c70647381cccfd93b470fe8abe4
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 10
raids_survived: 0
playtime_min: 70
enjoyment: 3
rng_fairness: 4
netrun_length: too short
campaign_length: just right
text_clear: no
op_picks: Breaker
weak_picks: Nudge, Spin, Twist
bugs: 7
top_frustration: Soak and the Adjuster were never explained, and the end-turn preview often said every row loses.
top_change: Explain soak and SET in the fight itself and label Elite/Adjuster rooms plainly on the map.
```