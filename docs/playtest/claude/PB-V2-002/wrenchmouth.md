# Playtest feedback — wrenchmouth · PB-V2-002 · build b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** wrenchmouth
- **Persona / focus / quirks:** Impatient skimmer / Menus, navigation and information / always picks the rightmost option when two choices look equal
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
- **Total playtime:** 60 wall-clock minutes (561 actions, 1 session, ended by time box)
- **Campaign setup:** corporation Solace Biosystems, ICE not shown, home server variant not shown, starting roster not shown (Breaker operatives seen), campaign code not shown
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: out of time, stuck at the end on a netrun route screen where CONFIRM stayed greyed on Clinic Gate L1 for about 13 minutes; escalated, then Quit via MENU)
  - Netruns: roughly 7 started, completed count not tracked, 4 operative deaths (all in Router fights, including the Adjuster fights at Clinic Gate; no Elite Router or Server Rack deaths seen)
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: not encountered
  - Raids: 3 Tide raids played; 1 survived as HOLDS (raid 3), 2 ended DAMAGED (HOME 50 to 35). Nodes lost: not encountered
  - Final Heat: 47 (NOTICED) · Home server integrity: 50/50
- **Overall enjoyment (1–10):** 3 — I spent a quarter of my lunch break fighting a greyed-out CONFIRM button and the fights were unreadable walls of numbers.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? No. Tower and rings were "a wall of numbers" and I never understood what the rings do.
  - Did the end-turn preview ever differ from what happened? Unclear. On turn 1 and 2 of one fight the preview said HP 0 while I sat at 6 HP; I ignored it and lost (0239). One early fight said LOST and then a later line said WON with 3 HP left (0021 vs 0032), which confused me.
  - Did Z / rewind and the SET dial feel safe to experiment with? Not tried. I never worked out what SET does; the strip (THIS END / NEXT +0 +1 +2) was noise.
  - Brace and soak, guns and REPAIR: Brace opened a slice-pick popup (0228); beyond that I didn't understand what slices did or when they fired.
  - The Adjuster flag on the map: it read as a warning, but I picked Clinic Gate at 2 HP anyway and died (0113). The lash never read clearly to me.
  - Stars (challenges): the Challenges box was a wall I skipped. After one win I learned it listed objectives (break at most 2 slices, take at most 1 pip). They didn't steer my play.
- **Card balance & utility:**
  - Overpowered / automatic picks: none seen.
  - Useless / never worth picking: couldn't judge. Reward cards often rendered as blank placeholders, so I picked the rightmost (Scorch, Trigger, Twist, Strike).
- **Synergies & archetypes:** No strategy came together. I mashed the rightmost card and ended the turn.
- **Card text & clarity:** No. SET chips, slice icons and the rings were not understandable. "Pick a target" wording on Trigger was fine.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun too long, about 5 to 10 min each; whole campaign not finished, not judgeable. Too many screens between a fight and the next map (loot, card pick, confirm, route).
- **Netrun map & encounters:** Only Router fights and Clinic Gate showed up in my run. They repeated and I never got past Clinic Gate L1.
- **City Grid & HQ:** Hiring was confusing. JACK IN did nothing with no living crew, and the only feedback was a T1 card ("hire a rookie first") sitting under the map. I clicked JACK IN five times before reading it (0125–0135). I never found a hire button; a Breaker simply appeared as READY.
- **Heat:** Not predictable for me. Heat jumped 25 to 36 after a loss with no explanation, and the raid tooltip was tiny.
- **Tide raids:** Five panels of text (DECAY, DRAW, PLAN, FORECAST, RESPONSE) before an outcome. FORECAST said every outcome damages HOME and "LOCKED", yet I couldn't see what to change. Raid 3 held. I understood the outcome tiers roughly, but not why a hit landed.
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** Patch Home +15 for 15 Schematics was clear. Repair and clean were greyed with red reasons I didn't read.
- **RNG & fairness (1–5):** 3 — the losses felt like my own fault, but damage from the forecast was locked at 12 either way.
- **Permadeath & meta-progression:** Losing operatives didn't feel earned because I never understood the fights. The roster showing "0 living" next to a READY Breaker was contradictory.

## 4. UI, controls & audio

- **Information in combat:** RAM and run HP were visible. Rings and lineup were unreadable. I never found the deck, draw and discard piles. Trigger vanished from my hand with no explanation (0207).
- **Information outside combat:** I never found a clear way to see why JACK IN failed or how to hire. Route-map rules and Heat were explained only in tiny text. The loot sheet's cards were blank and the card-pick arrow wasn't clearly a button.
- **Controls:** End Turn click sometimes did nothing and Space worked instead (0234–0235). Enter did not play Trigger (0206). Route CONFIRM often stayed greyed after clicking a node.
- **Visual feedback:** Fights felt flat; I couldn't tell what my plays did.

## 5. Focus questions (Menus, navigation and information)

1. Which piece of information did you look for and fail to find? — How to hire a rookie, what Heat does, and where my draw and discard piles are. The T1 card's rookie rule was hidden under the map.
2. Which screen took the most clicks to do something simple? — The netrun route map. CONFIRM stayed greyed on Clinic Gate for about 13 minutes at the end and roughly 10 minutes mid-run. Room 1 or a numbered room often worked when Clinic Gate didn't.
3. Did hover and right-click inspect behave consistently? — Not tested; I never used right-click. The big hover panel covered the reward card preview (0095).

## 6. Open feedback

- **Favourite moment or build:** Not encountered. The closest was winning a Router fight at 2 HP.
- **Biggest frustration / moment you wanted to quit:** About 49 min in: Clinic Gate L1 with CONFIRM greyed, still stuck at the time box.
- **One thing to change or add right now:** Make the route CONFIRM light up on the first node click, and say plainly why a node can't be confirmed.

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Netrun route map | Click Clinic Gate, 7.0m, 31m, 45–60m | CONFIRM enables | Stayed greyed; "pick a node first"; blocked the run at the end | blocker | 0306.png |
| 2 | Campaign map | JACK IN x5, 19.7–21.5m | Jack in, or visible reason | Nothing happened, no feedback | wrong | 0135.png |
| 3 | Fight | End Turn click, 38.8m | Turn ends | No change; Space worked | wrong | 0234.png |
| 4 | Fight | Trigger click and Enter, 34–35m | Card plays | Nothing; card vanished from hand | wrong | 0207.png |
| 5 | Route map toast | After a card pick | Legend readable | Toast covers the legend | cosmetic | 0097.png |
| 6 | Confirm dialog | 29.7m | Singular wording | "reward(s)" placeholder; PROCEED ambiguous | cosmetic | 0185.png |
| 7 | Loot sheet | 6.0m, 23.2m | Cards visible | Blank card placeholders | wrong | 0147.png |
| 8 | Fight result | 3.7m vs 5.5m | Consistent result | LOST then WON in the same fight | wrong | 0032.png |

**Confusion log:**
- 2.7m — route map — CONFIRM greyed until a node is clicked — resolved after reading, but recurred many times.
- 3.9m — flatlined menu — Heat 11 unexplained — never resolved.
- 10.7m — campaign map — JACK IN with no crew — resolved only by finding the Breaker in the CREW tab.
- 17.0m — route view — CONFIRM greyed — about 2 min, abandoned for a different room.
- 20.2m — T1 card — rookie rule — 5 clicks, resolved by reading.
- 26.9m — menu — Heat jumped 25 to 36 — unresolved.
- 49–60m — route map — Clinic Gate CONFIRM greyed — about 13 min, unresolved; escalated.

## 8. Summary

```
SUMMARY
handle: wrenchmouth
persona: PB-V2-002
focus: menus-navigation-information
build: b09f9b9d54c0732ae2e6c2a92ae3198bbad6e768
outcome: INCOMPLETE
netruns_completed: 4
operative_deaths: 4
raids_survived: 1
playtime_min: 60
enjoyment: 3
rng_fairness: 3
netrun_length: too long
campaign_length: too long
text_clear: no
op_picks: none
weak_picks: none
bugs: 8
top_frustration: Route CONFIRM stays greyed after picking Clinic Gate, blocking progress for about 13 minutes.
top_change: Make the route CONFIRM enable on first node click and say why a node is unavailable.
```