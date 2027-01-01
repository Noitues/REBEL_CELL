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
- **What somebody has done is in CREW too** (ruling: the numbers of a run have no page of their own any more): under the photo runs, fights and elites. CREW has a second leaf, LOST: the photo, the same numbers, where it happened. Cycles and Heat of the last run stand there as well, for one line. LOST is there once somebody is lost, never in a raid.
- **The raid kit is in HQ**, because places and people make it. The combo page is HQ's second sheet; the raid board's small sheet stays and opens the same one.
- What comes first, per mode:

| Mode | HQ opens on | CREW opens on |
|---|---|---|
| City | what we hold | everybody, then whoever is picked |
| Street, rooms, fight | the same | the runner's own page |
| Raid | what we carry into this raid: traps left, and from whom or where | who is posted where, and what each can still do |

## 3. One place, one key
**Place:** three small stickers side by side, hanging from the top edge at **x 926 to 1078, y 0 to 52** (1280x720): PAUSE, HQ, CREW, from the left. In every mode a line runs along the top (the turn, the evidence, the Heat): they hang at its right end.
**Keys:** **Esc** pause, **H** HQ, **C** crew. The letter is on the sticker.

| Mode | Is the place free? How it was checked |
|---|---|
| Fight | Free: start, boss phases 2 and 3, worst clutter, won, lost. The turn plate ends at 815 to 823, "?" begins at 1137. Only the SAVED stamp passes there (1016 to 1128): it moves down to y 56 |
| Raid | Free in 118 frames of all 16 recorded raids, with order, evidence, cards and crew standing, planning to report. The evidence bar ends at 920, the hand begins at 1081 |
| Street, rooms, reward, run end | Taken by the top bar. MENU, VIEW LOADOUT and D go, because these three replace them (278 px); the bar's other parts close up and leave the gap |
| City | The old bar goes with the new city view. **"city": keep x 926 to 1078, y 0 to 52 free**, e.g. end the Heat line at 915 |

Checked with `tools/panels_lab/modes_probe.tscn` and `raid_ground.tscn` (they list what stands there).
- **Keys free:** a fight uses 1-9 Q W E R T X Z D F L Tab Space Shift; the city WASD M; the street Z and 1-9; the raid board none. C is used on the title only. H opens the Heat terminal on the old HQ page: its content moves into HQ, the key stays.
- A panel goes over into another by its key or sticker, without closing. The same key, Esc, or a press outside closes.
- The gear in a fight goes (the stills still show it); "?" [L] stays: it explains the signs of a fight, nobody's state.
- **Our three keys and stickers are not "a press"** in the sense of `MotionSkip`: they hold what is playing, they never skip it. "doors" has to know this.

## 4. Rules
- **Nothing is changed in a fight, on a run or in a raid.** One sign says so: the pencilled eye, "only looking", beside the tabs. There are no buttons, so none is grey. Only a trap that is used up is pale, with its 0. PAUSE has no eye: its words do something.
- In the city the same pages come without the eye, and there "city" may let the player post people or spend: that is their board, on our page.
- No forecast, no advice: no "next card", no "best place", no "raid in 2 runs". Heat shows where it is and where the lines are.
- Cards to come are sorted by name under "to come, shuffled": the order gives nothing away.
- Combos nobody has landed are blank slots with a count. **Their names must not stand elsewhere on the page either:** a reader found four of them in the upgrades' words.

## 5. The game stands still
On the press the picture is kept as a photo and the scene stops; on closing it goes on from that frame.

| Opened while | What stands | On closing |
|---|---|---|
| a wheel spins | the wheel at its tick, the numbers in the air | it spins on, no restart, same result |
| the enemy's turn | the blow in its middle | the blow lands |
| a raid walk | walkers, traps, camera, the pencil line; a held piece stays held | the walk goes on in the same step |
| a transition with a cover (haze, paper, collapse) | nothing: the press is remembered | the panel opens on the new scene's first full frame |
| a transition without a cover, a camera move | the camera, where it is | the move goes on; it is **not** skipped |
| a dialog or a choice | the dialog, unanswered, its choice still marked | it asks on. Esc belongs to the dialog first; H and C open |
| an order paper on the screen | the paper, where it lies or slides | it slides on. Its countdown, if any, stood too |

What will not stand by itself today: seven places with `create_timer`, ten scripts with `Time.get_ticks`, 42 shaders with `TIME`. The photo hides the shaders; the timers and ticks have to be mended one by one in stage 2.

## 6. Look
- No window and no box: the stopped picture is dark, our things lie on it. Photos are people, green discs places, stickers traps and upgrades, pencil the headings. White liner only under the combos, as on the raid board. Nothing of theirs is in it.
- Stills, on real screens: `panels_pause_*`, `panels_hq_*`, `panels_crew_*.jpg` for `fight`, `street`, `raid`. Made with `tools/panels_lab/panels_mock.tscn`.
- **Stand-ins in them:** the four portraits (no art for the new classes yet), names of talents and implants, levels, records, the HQ's hearts, the deck, and PAUSE, which is today's menu.
- **Fresh readers** saw only the pictures, in two rounds. Right in both: the HQ's health, what is held, who stands where, how far the next raid line is, who is free, which place is raided, that nothing can be changed, how to get back and out. Mended after the first: an order of cards to come that was not meant, counts too small to read, combos named in other words, an invisible Heat bar. PAUSE was read once and not changed.
- **Still weak:** the rules on the cards are too small at this size (stage 2: the card under the pointer comes up large, as in a fight); the row "from" has signs without names; the second sign on some combo stickers is not known to a newcomer.

## 7. Shared, order, conflicts
**Shared:** one layer above every scene, one page of facts per panel, one stand-still. No copy per scene.
**Order:** 1 the stand-still with its tests, 2 the layer with tabs and PAUSE, 3 CREW (the fight lacks it most), 4 HQ, 5 take down the old buttons.
**Conflicts**
- "doors": owns the pause page (its top row is cut off a little in my stills). Panel keys are not a press for `MotionSkip`.
- "rooms": the top bar loses three buttons and leaves the gap.
- "city": keeps the place free and uses the same pages.
- Raid board: its small combo sheet opens HQ's second leaf.

**Settled 2026-12-30:** place, keys, Esc in a fight as today, SAVED moves down, the top bar on the street is ours in stage 2. A posted person is locked "until the next raid is over".

## 8. Open questions, each with my default
1. Upgrades name combos not yet landed. **Default:** the page says "combos with a container", and the names come once landed.
2. May a fight show the cards still to come? **Default:** yes, sorted, as today outside a fight.
3. HQ opens on what matters now, or where I left it? **Default:** on what matters now, every time.
4. Does the record count from the first day, or from this version on? **Default:** from the first run the save knows; no invented zeros.

**Left out:** a panel for the city map, a log of the fight, enemies' files (theirs, on paper), search, sorting, any number that has to be worked out.
