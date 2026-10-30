# Playtest feedback — deadreckon · PB-V2-001 · build 1a2de54f5cddc2c9719aa29f72125c7064633338 · date not shown

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** deadreckon
- **Persona / focus / quirks:** Roguelite newcomer (novice) / Waves fights and the tower / never uses undo or rewind; always picks the leftmost option when two look equal
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ 1a2de54f5cddc2c9719aa29f72125c7064633338
- **Total playtime:** 8 minutes (122 actions, 1 session)
- **Campaign setup:** corporation Solace, ICE 0, home server Standard, starting roster Breaker, campaign code not shown
- **How far did you get?**
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**
  - [ ] Campaign **won**
  - [x] Campaign **abandoned** / could not continue (why: bug / soft-lock. In the first Router fight, no card would play and Esc did nothing, so I was stuck on turn 1.)
  - Netruns: 1 started, 0 completed, 0 operative deaths
  - Highest Site tier reached: T1 · Exploits held: not encountered · Sites claimed at the end: 0
  - Raids: not encountered
  - Final Heat: 0 · Home server integrity: not shown
- **Overall enjoyment (1–10):** 3 — the tutorial was clear and I liked it, but the first real fight would not let me play a single card.

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? No. The wedge labels are cut off (REPA, BURS, SHIE, TURR), the wave strip uses PAY/PAC, and the dots and dashes on the ring have no legend.
  - Did the end-turn preview ever differ from what happened? Not encountered. I never ended a turn in the Router fight. The preview read "no soak, HP -0, dealt 3" the whole time.
  - Did Z / rewind and the SET dial feel safe? Not tested. I never used undo (my quirk). I left SET at the default +1 because I didn't understand it.
  - Brace and soak, guns and REPAIR: not understood. I only saw the abbreviated labels.
  - The Adjuster flag on the map: the route panel said "The Adjuster runs: L1N1, L1N2" with no explanation, so it did not change my route.
  - Stars and the lineup strip: the challenge list shows raw ids like "broken_slices -> defense_card", which did not steer me.
- **Card balance & utility:** none seen. Nudge, Pull, Scorch, Shove and Spin never played. In the tutorial, Jolt and Fine Tune worked.
- **Synergies & archetypes:** not encountered.
- **Card text & clarity:** No. Card descriptions are clipped at the bottom ("Two ±1 nudges on one ring"), and cards overlap. Tag words (PERFECT, WEAK), "power" and "tag" took a moment to connect.

## 3. Roguelite loop & campaign progression

- **Pacing & length:** not encountered (the netrun never got past turn 1).
- **Netrun map & encounters:** I saw only the tower route with rooms 1-3. I picked Clinic Gate (room 1, a fight) because it was leftmost. Nothing else was seen.
- **City Grid & HQ:** not encountered.
- **Heat:** the map said T1 Site HEAT +11 and the route panel said "Heat 5.0 FRONT". I never understood "FRONT".
- **Tide raids:** not encountered.
- **INFECTED, DOSE and Bug cards:** not encountered.
- **HQ step after a raid:** not encountered.
- **RNG & fairness (1–5):** 3 — I can't judge fairness. The tutorial's fixed outcomes gave me nothing to compare against.
- **Permadeath & meta-progression:** not encountered.

## 4. UI, controls & audio

- **Information in combat:** RAM, run HP and turn are readable top-left. The wave strip, step strip ("THIS END +1", "THEN +1") and preview lines are jargon-heavy. The dimmed UNDO and REWIND are barely legible.
- **Information outside combat:** the route panel's "FINAL RACK" and "L1N1" codes are unexplained. The map nodes have no type labels. The JACK IN button turned into ON AIR after several presses with no clear launch, and a terminal prompt ("> rout") appeared before the tower route.
- **Controls:** in the Router fight, key 1, key 3, Enter and card clicks all failed, with RAM stuck at 4/4. Esc and the top-right gear did nothing, so I had no way out. In the tutorial, the Skip tutorial button sits right next to Next, which felt risky.
- **Visual feedback:** the tutorial's card plays and results were clear. In the Router fight nothing responded.

## 5. Focus questions (Waves fights and the tower)

1. Did what happened at the end of a turn ever differ from the preview? — Not encountered in the Router fight. In the tutorial, the previews (Breaker 60→52 on turn 1, 34/60 vs 10/40 on turn 4) matched the result I saw, though I can't verify exact numbers beyond that.
2. How often were you choosing between real alternatives? — In the tutorial the plays were guided, so almost never. In the Router fight I could not play anything, so I could not judge it.
3. Could you read where every unit would land, and what the Adjuster would do? — No. The ring dots and dashes have no legend, and the Adjuster was only a name in the route panel.

## 6. Open feedback

- **Favourite moment or build:** the tutorial's wheel and tag explanation. Each step was clear, and I won the sim without undo.
- **Biggest frustration:** the first real fight, where Nudge, Pull, Scorch and Shove would not play (about 50 attempts) and Esc did nothing. I felt I was doing something wrong.
- **One thing to change or add right now:** make cards playable in the first Router fight and make Esc/gear open a pause menu there. Also explain the Router fight's jargon (step strip, soak, slices, Adjuster).

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity | Shot |
|---|---|---|---|---|---|---|
| 1 | Router fight, turn 1 | Key 1 + Enter and card clicks on Nudge, then Pull, Scorch and Shove (4.9m–7.7m) | Card plays and RAM drops | Nothing plays, RAM stays 4/4 | blocker | 0049.png |
| 2 | Router fight | Esc and gear icon (7.2m–7.7m) | Pause menu opens | No response, no way out | blocker | 0067.png |
| 3 | Campaign map | JACK IN pressed several times (3.6m–3.9m) | Clear launch | Button changed to ON AIR with no visible launch, then a terminal prompt appeared | wrong | 0038.png |
| 4 | Router fight UI | Challenge list, preview rows | Readable goals | Raw ids like "broken_slices -> defense_card" and "clean -> other" | cosmetic | 0042.png |
| 5 | Tutorial and fights | Enemy naming | One name | Collections Agent vs Collections Drone | cosmetic | 0021.png |
| 6 | Tutorial turn 1 | Preview box | Consistent numbers | "YOU 68→55" while HP reads 60/60 | wrong | 0021.png |

**Confusion log:**
- 3.6m — campaign map — JACK IN gave no clear response — about 0.4m, resolved when a terminal prompt appeared.
- 4.4m — tower route — "Heat 5.0 FRONT" and "FINAL RACK" — never resolved.
- 4.9m — Router fight — what SET +1 means — never resolved.
- 5.1m–7.7m — Router fight — why no card plays — never resolved.

## 8. Summary

```
SUMMARY
handle: deadreckon
persona: PB-V2-001
focus: waves-fights-and-tower
build: 1a2de54f5cddc2c9719aa29f72125c7064633338
outcome: INCOMPLETE
netruns_completed: 0
operative_deaths: 0
raids_survived: 0
playtime_min: 8
enjoyment: 3
rng_fairness: 3
netrun_length: just right
campaign_length: just right
text_clear: no
op_picks: Breaker
weak_picks: none
bugs: 6
top_frustration: No card would play in the first Router fight and Esc did nothing, so I was stuck on turn 1.
top_change: Fix card play and the pause menu in the Router fight, and explain the fight jargon.
```