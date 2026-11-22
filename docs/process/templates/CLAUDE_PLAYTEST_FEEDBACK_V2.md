# Playtest feedback — <handle> · <batch> · build <sha> · <date>

> **Historical template (G5c, 2026-11-21):** its checklist asks about the retired v2 game (Waves fights, Tide raids). A new
> template for Campaign B (Takeover fights, streets, grid raids) is needed before the next batch.

> Written by a Claude playtester that played the game only through the screen, the mouse and
> the keyboard (docs/process/05_CLAUDE_PLAYTESTER.md). Every claim below comes from what was on
> screen; screenshot paths and actions.log times back the specific ones. "Not encountered"
> means exactly that.

## 1. General & session info

- **Playtester handle:** <handle>
- **Persona / focus / quirks:** <persona label> / <focus label> / <quirks>
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, mouse + keyboard.
  Audio off (the run is muted), drag-and-drop not available (cards played by click → target).
- **Build:** game v2 @ <sha>
- **Total playtime:** <wall-clock minutes from first start to the end screen> (<n> actions,
  <n> sessions if the game was quit and continued)
- **Campaign setup:** corporation <name>, ICE <n>, home server <variant>, starting roster
  <operatives>, campaign code <code if the game shows one, else "not shown">
- **How far did you get?** (tick one, fill the numbers)
  - [ ] Stopped in the tutorial / before the first netrun (why)
  - [ ] Campaign **lost**: home server **BREACHED** after <n> netruns, in a raid triggered by <cause>
  - [ ] Campaign **won**: final server breached after <n> netruns
  - [ ] Campaign **abandoned** / could not continue (why: bug, soft-lock, out of time)
  - Netruns: <n> started, <n> completed, <n> operative deaths (where: Router / Elite Router /
    Server Rack, layer <n>)
  - Highest Site tier reached: T<n> · Exploits held: <n> · Sites claimed at the end: <n>
  - Raids: <n> survived (CELL HOLDS), <n> nodes lost (DOWN / TAKEN)
  - Final Heat: <n> (band) · Home server integrity: <n>/<max>
- **Overall enjoyment (1–10):** <n> — <one sentence why>

## 2. Core gameplay & deckbuilding

- **Waves fights (tower, rings, Trigger, SET, Adjuster):**
  - Could you read, from the board alone, which slices each wave would hit and when? <answer>
  - Did the end-turn preview (what lands, what a Trigger kills) ever differ from what happened?
    <no / yes: turn, numbers, screenshot>
  - Did Z / rewind and the SET dial (next turn's step) feel safe to experiment with? <answer>
  - Brace and soak, guns and REPAIR: did you understand what each slice did and when it fired? <answer>
  - The Adjuster flag on the map: did it change your route, and did the lash read clearly? <answer>
  - Stars (challenges) and the lineup strip: did they steer how you played? <answer>
- **Card balance & utility:**
  - Overpowered / automatic picks (cards, Firmware, Daemons) and why: <list or "none seen">
  - Useless / never worth picking, and why: <list or "none seen">
- **Synergies & archetypes:**
  - Per operative you ran: did a strategy come together (e.g. Trigger kills, a guns line,
    soaking with the tower, a SET plan), or was the deck a random pile? <answer>
- **Card text & clarity:** easy to understand at a glance? <Yes / No> — confusing cards,
  keywords, slice icons, statuses or numbers: <list>

## 3. Roguelite loop & campaign progression

- **Pacing & length:** netrun <too short / just right / too long> (~<n> min each);
  whole campaign <too short / just right / too long> (~<n> min)
- **Netrun map & encounters:** did Routers, Elite Routers, Terminals (events), Mainframes
  (shops) and Server Racks stay engaging or repeat? <answer>
- **City Grid & HQ:** were Site choices meaningful? Recruiting, stationing, installing
  nodes, spending Schematics: <answer>
- **Heat:** could you predict and manage it? Did thresholds and their raids feel fair? <answer>
- **Tide raids:** the PLAN (lines, sentries, hand), the RESPONSE (HOLD / SHIFT / JAM), the
  resolve and the outcome tier (HOLDS / SITES LOST / DAMAGED / BREACHED): understandable and
  fair? Did you understand why a Site went DOWN or TAKEN? <answer>
- **INFECTED, DOSE and Bug cards:** did you understand where an INFECTED card came from, what
  a DOSE does, and what a Bug card cost you in the next netrun? <answer>
- **HQ step after a raid:** repair, CLEAN, COOL, recruit, install, station: clear what each costs
  and buys? <answer>
- **RNG & fairness (1–5, 1 = always fair, 5 = felt cheated):** <n> — <the moment that set the score>
- **Permadeath & meta-progression:** did losing an operative feel earned? Did profile
  unlocks / ICE make you want to start another campaign right away? <answer>

## 4. UI, controls & audio

- **Information in combat:** easy to see deck / discard / draw piles, RAM, run HP, slice HP,
  the three rings, the printed steps, the lineup (what comes next)? <answer>
- **Information outside combat:** map, City Grid, HQ, raid setup — anything you looked for
  and could not find? <answer>
- **Controls:** mouse and keyboard smooth and responsive? In a fight: number keys pick a card,
  Tab cycles targets, Enter plays, Space ends the turn, Z undoes, Shift+Z / Backspace rewinds,
  Esc disarms. Which actions (SET, soak, dialogs, raid placement) had no key? <answer>
- **Visual feedback:** did card plays, landings, kills and slice damage feel impactful on screen?
  (Audio not judged: the run is muted.) <answer>

## 5. Focus questions (<focus label>)

1. <question> — <answer>
2. <question> — <answer>
3. <question> — <answer>

## 6. Open feedback

- **Favourite moment or build:** <answer>
- **Biggest frustration / moment you wanted to quit:** <answer>
- **One thing to change or add right now:** <answer>

## 7. Bugs and confusion log

| # | Where | Steps (actions.log time) | Expected | Saw | Severity (crash / blocker / wrong / cosmetic) | Shot |
|---|---|---|---|---|---|---|

**Confusion log** (moments you did not know what to do): `<time> — <screen> — <what> — <how long, what resolved it>`

## 8. Summary (machine-read by tools/playtest/aggregate.py — keep the keys, one line each)

```
SUMMARY
handle: <handle>
persona: <persona id>
focus: <focus id>
build: <sha>
outcome: WON | LOST | ABANDONED | INCOMPLETE
netruns_completed: <n>
operative_deaths: <n>
raids_survived: <n>
playtime_min: <n>
enjoyment: <1-10>
rng_fairness: <1-5>
netrun_length: too short | just right | too long
campaign_length: too short | just right | too long
text_clear: yes | no
op_picks: <comma-separated names or none>
weak_picks: <comma-separated names or none>
bugs: <n>
top_frustration: <one line>
top_change: <one line>
```
