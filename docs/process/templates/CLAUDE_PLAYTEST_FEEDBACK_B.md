# Playtest feedback — <handle> · <batch> · build <sha> · <date>

> Written by a Claude playtester that played Campaign B only through the screen and the game's own list of moves
> (docs/process/05_CLAUDE_PLAYTESTER.md; no mouse, no keyboard). Every claim below comes from what was on screen or in the
> move list; screenshot paths and actions.log times back the specific ones. "Not encountered" means exactly that.

## 1. General & session info

- **Playtester handle:** <handle>
- **Persona / focus / quirks:** <persona label> / <focus label> / <quirks>
- **Platform & hardware:** PC, Windows 10 (the studio PC), 1280×720 window, played through game moves. Audio off (the run is muted).
- **Build:** campaign-b @ <sha>
- **Total playtime:** <wall-clock minutes from first start to the end screen> (<n> actions,
  <n> sessions if the game was quit and continued)
- **Campaign setup:** seed <n>, starting operatives <names>, crew at the end <names, active and bench>
- **How far did you get?** (tick one, fill the numbers)
  - [ ] Stopped in the first fight / before the first street run finished (why)
  - [ ] Campaign **lost**: HQ integrity reached 0, or the cell fell, after <n> street runs, in a raid at Heat <n>
  - [ ] Campaign **won**: the corporation's HQ fight won after <n> street runs
  - [ ] Campaign **abandoned** / could not continue (why: bug, soft-lock, out of time)
  - Street runs: <n> started, <n> completed, <n> operatives lost (where: which room, which fight)
  - Highest site tier reached: T<n> · Sites claimed at the end: <n> · Crew: <n> active + <n> bench
  - Raids: <n> survived, <n> HQ integrity lost in total · Final Heat: <n> · HQ integrity: <n>/<max>
- **Overall enjoyment (1–10):** <n> — <one sentence why>

## 2. Core gameplay & deckbuilding

- **Four-wedge fights (wedges, cards, energy, SEND IT, forecast, undo):**
  - Could you read, from the board alone, what each enemy piece would do to which wedge? <answer>
  - Did the forecast ever differ from what happened at SEND IT? <no / yes: turn, numbers, screenshot>
  - Did undo feel safe to experiment with? <answer>
  - Could you tell what each wedge and each card did, and when it fired? <answer>
  - Operative integrity in a fight vs the HUD number: did one health number read clearly across the fight and the street? <answer>
  - The benched operatives' ASSIST: did you understand and use it? <answer>
  - The guided first fight: clear, too slow, or skipped (why)? <answer>
- **Card balance & utility:**
  - Overpowered / automatic picks (payloads, implants, weapons) and why: <list or "none seen">
  - Useless / never worth picking, and why: <list or "none seen">
- **Synergies & archetypes:**
  - Per operative you ran: did a build come together, or was the deck a random pile? <answer>
- **Card text & clarity:** easy to understand at a glance? <Yes / No> — confusing cards,
  keywords, wedge icons, statuses or numbers: <list>

## 3. Roguelite loop & campaign progression

- **Pacing & length:** a street run <too short / just right / too long> (~<n> min each);
  whole campaign <too short / just right / too long> (~<n> min)
- **The street & its rooms:** did fights, MAINFRAME shops, TERMINAL events, the rack and rewards stay engaging or repeat?
  Could you tell what a room held before entering it? <answer>
- **City map & HQ:** were site choices meaningful? Stationing, recruiting, the crew of six (four active, two bench),
  the HQ WORKSHOP (weapons, talents, dossier, defense): <answer>
- **Heat:** could you predict and manage it? Did the thresholds and their raids feel fair? <answer>
- **Raids:** the BRIEF (defense slots, credits to bring), the PLAN (docking a weapon on a slot), SEND IT, the playback and
  the AFTERMATH: understandable and fair? Did you understand why your HQ integrity changed? <answer>
- **HQ step after a raid:** repair, talents, relics, lie low: clear what each costs and buys? <answer>
- **RNG & fairness (1–5, 1 = always fair, 5 = felt cheated):** <n> — <the moment that set the score>
- **Losing an operative & meta-progression:** did losing an operative feel earned? Did you want to start another campaign
  right away? <answer>

## 4. UI & audio

- **Information in a fight:** easy to see your cards, energy, wedges, the enemy's pieces, the forecast, operative integrity? <answer>
- **Information outside a fight:** city map, street, HQ, raid brief and plan — anything you looked for and could not find? <answer>
- **The move list:** did it ever offer something the screen did not explain, or leave out something the screen showed?
  Did any move change nothing? <answer>
- **Visual feedback:** did card plays, hits and wedge damage feel impactful on screen? (Audio not judged: the run is muted.) <answer>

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
