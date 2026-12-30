# Group "panels": always within reach
Everywhere but on the title. Boards: `PA_open.md`, `PB_switch.md`, `PC_close.md`. P1's own page belongs to "doors".

## 1. What exists
| Mode | Can be opened today | Missing | Shown twice |
|---|---|---|---|
| City (old HQ page) | MENU [Esc], Heat gauge [H], VIEW LOADOUT, D (daemons), hands CREW / MARKET / DEFENSE, map key [Tab], small map [M] | what each place gives, in one look | crew: hand, top bar, loadout. Heat: gauge, terminal, tag, toast |
| Street and rooms | MENU [Esc], VIEW LOADOUT, D, their file on us (paper), GRID VIEW | the others of the crew; what is ours | the runner: file, top bar, loadout |
| Fight | gear [Esc], ? [L], Heat chip | **deck, implants and talents cannot be opened at all**: two piles with a number; HQ; the others | nothing |
| Raid board (labs) | combo page (a small sheet, no key), words on pointing | pause, HQ, a person's page; which place gives which trap | crew: list and beacons |
| Run end, case file, order paper | MENU on some | the rest | |

Opening the menu in a fight today drops the card in hand, and Esc first takes back the last play. No scene stops: the game runs on under the menu.
What the browser rules add: GUNNER, SAPPER, HACKER, FIXER and what each brings; levels, talents, `/root` stickers; places and their powers; four upgrades of three ranks; traps; twelve combos; a crew that is locked at a place.

## 2. Three panels, no more
| Panel | Answers, in this order |
|---|---|
| **PAUSE** | how do I stop, change a setting, look something up, leave? (today's menu; the codex stays in it) |
| **HQ** "what is ours" | how is the HQ? what do we hold and what does each place give? what do we carry (upgrades)? where is Heat, where is the next raid line? which traps does that make, which combos have we landed? |
| **CREW** "who we are" | who is this and what can they do? level, talents, deck, implants. where does everybody stand, who is locked, who is free? |

- **The deck in play is the fighter's page in CREW**, not a fourth panel: the same cards, sorted into to come, in hand, played.
- **The raid kit is in HQ**, because places and people make it. The combo page is HQ's second sheet; the raid board's small sheet stays and opens the same one.
- What comes first, per mode:

| Mode | HQ opens on | CREW opens on |
|---|---|---|
| City | what we hold | everybody, then whoever is picked |
| Street, rooms, fight | the same; Heat with what this run adds so far | the runner's own page |
| Raid | what we carry into this raid: traps left, and from whom or where | who is posted where, and what each can still do |

## 3. One place, one key
**Place:** three small stickers side by side, hanging from the top edge at **x 926 to 1078, y 0 to 52** (1280x720): PAUSE, HQ, CREW, from the left. In every mode a line runs along the top (the turn, the evidence, the Heat): they hang at its right end.
**Keys:** **Esc** pause, **H** HQ, **C** crew. The letter is on the sticker.

| Mode | Is the place free? How it was checked |
|---|---|
| Fight | Free: start, boss phases 2 and 3, worst clutter, won, lost. The turn plate ends at 815 to 823, "?" begins at 1137. Only the SAVED stamp passes there (1016 to 1128): it moves down to y 56 |
| Raid | Free in 86 frames of the 8 recorded raids. The evidence bar ends at 920, the hand begins at 1081 |
| Street, rooms, reward, run end | Taken by the top bar. MENU, VIEW LOADOUT and D go, because these three replace them (278 px); the bar's other parts close up and leave the gap |
| City | The old bar goes with the new city view. **"city": keep x 926 to 1078, y 0 to 52 free**, e.g. end the Heat line at 915 |

Checked with `tools/panels_lab/modes_probe.tscn` and `raid_ground.tscn` (they list what stands there).
- **Keys free:** a fight uses 1-9 Q W E R T X Z D F L Tab Space Shift; the city WASD M; the street Z and 1-9; the raid board none. C is used on the title only. H opens the Heat terminal on the old HQ page: its content moves into HQ, the key stays.
- A panel goes over into another by its key or sticker, without closing. The same key, Esc, or a press outside closes.
- The gear in a fight goes; "?" [L] stays: it explains the signs of a fight, nobody's state.
- **Our three keys and stickers are not "a press"** in the sense of `MotionSkip`: they hold what is playing, they never skip it. "doors" has to know this.
