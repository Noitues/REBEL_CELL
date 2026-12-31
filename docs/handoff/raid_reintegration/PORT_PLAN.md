# Porting the raid's rules (ROADMAP R1 to R3): the plan

Reference: `tools/proto_web/joined2/raid_rules.js` (J2.12) with `growth.js`, never edited. In words: `docs/design/raid_breach/RAID_RULES.md`; where they differ, the code counts. The ground (R2) is group runend's and is done: `scripts/core/raid_b/`, prefix `RaidB`. Everything below is added beside it under the same prefix. Campaign rules (from `newCampaign` on, about a sixth of the file) are R4 and not in this plan.

**Done when** 200 seeded raids are the same in both languages after every move, and the board plays a live raid from the core in the lab.

## 1. The judge (written, works)

`tools/raid_b/raid_record.js` plays raids with the browser's rules and writes one file a raid: what the raid begins with, every move, and after each move the fields that changed, **when each unit gets there** if nothing more is done, and a few questions with their answers ("may a JAM go here, and why not").

- Raids come from whole campaigns (netruns counted as won) and from single raids with dealt upgrades and talents. The browser's plain and careful bots play, and a third player that makes any move there is, by dice.
- It plays every raid a second time from the written moves and stops if that gives another raid.
- Tried on 127 raids, 9,401 moves, 4 minutes: every upgrade, signature, major, site, card and move is met, and 29 of the 30 combos. Only DEEP MUD is missing; it gets a raid made for it.
- Left out of the comparison: words and caches. RUN's stops are added with slice 9, reports with slice 10.
- `tools/raid_b/compare_raid.gd` (slice 1) plays the same moves in Godot and names the raid, the move and the first field that differs. A small set is committed in `tests/fixtures/raid_b/`; the 200 (about 50 MB) are made when wanted.

## 2. State (`scripts/state/`)

| Class | Holds |
| --- | --- |
| `RaidBState` | one raid now: the fields of the browser's `s`, typed, under readable names. `copy()` for looking ahead |
| `RaidBUnit`, `RaidBTrap`, `RaidBTrail` | a unit; a trap that lies ready; the corners a unit came by (a linked list, never changed, so copies share it) |
| `RaidBZone` | what lasts a while on some corners: dark, fire, foam, jam, revolving door, sticky, fuse |
| `RaidBPlay` | what one act did, for the report and the lasting works |

As in the browser, lists are **replaced, never changed in place**; that makes `copy()` cheap, and looking ahead is most of the work. The state has no reference to the browser's names except in one place, `RaidBTold` in `tests/helpers/raid_b_told.gd`, which writes it in the judge's form.

## 3. Rules (`scripts/core/raid_b/`)

| Class | From the browser |
| --- | --- |
| `RaidBOrder` | what a raid is given: kind, seed, hard, crew, upgrades, talents, held ground, `RaidBStreets`, works, locks |
| `RaidBMap` | `readMap`, `build`: the raid's own small map, corners numbered from 0 (runend asked: this is mine) |
| `RaidBColumn` | `packs`, `drawColumn`: who comes, what the crew brings |
| `RaidBField`, `RaidBPlanner` | `fieldOf`, `planner`, `route`: the quickest way |
| `RaidBWalk` | `advance`, one step in the exact order of RAID_RULES 3.5 |
| `RaidBAhead` | `calm`, `arrivals`, `eta`, `outlook`, `prospect`, `settle` |
| `RaidBCrew` | posts, `outfit`, `supply`, places of the last raid, STAY BEHIND |
| `RaidBPlacing` | roadblocks, traps, gates, moves, undo, and why not |
| `RaidBCast`, `RaidBSpring` | whom a piece would catch; what it does |
| `RaidBCombos` | the table and `happened`, `wider`, `slam`, `boxIn` |
| `RaidBTalents` | where raid lines work, the shapes they give to traps |
| `RaidBFate` | evidence, bands, what it costs |
| `RaidBWatch`, `RaidBReport` | RUN's stops; the lines |
| `RaidB` | the one door for everybody outside |

**The interface.** `RaidB.open(order, ground, data) -> RaidB`. Every move is a method and returns `""` or the reason why not: `guard, post, block, trap, undo, twin, wire, gate, aim, start, step, fire, card, drive, rearm, rewire, retool, stay`. Questions change nothing: `route, reach, caught, why, ahead, fate, stops`. `step` returns typed events.

**Numbers and words.** `content/config/raid_b.tres` (levers), one `.tres` a unit, trap, class, site, upgrade, talent and combo, texts in the same files in plain English. They are written once by a script from the browser's tables, and a test holds them against the reference.

**Dice.** A raid is chance only when it is made, always from its own seed, and the browser derives about ten small streams from that seed. In the game the seed comes from an `RngService` stream. The generator is the one `port-campaign-b` calls `ProtoRng`: `RaidBDice` is the same algorithm and the same seeding, so `RaidBDice` should become a thin cover over `ProtoRng`, or the join finds two.

**Room for J2.13.** A piece in hand already knows whose it is and where it may go; a bought piece is one more such origin. Nothing of it is built.

## 4. Order of the slices

The judge can hold back what is not ported yet (`--slice n`: upgrades, talents and moves up to there), so each slice is compared over full raids, not in parts.

1. Data, map, column, the walk with no pieces, rounds, evidence, the end; `compare_raid.gd`
2. Looking ahead (`ahead` in every file from here on)
3. Roadblocks, trucks, moving them, the ways and "why not"
4. The five traps, scout, commander, bridges, containers, cards
5. Combos
6. Classes, posts, sites, STAY BEHIND
7. Upgrades
8. Talents
9. Lasting works, the last raid, RUN's stops
10. Reports; then the board plays a live raid (`RaidBoardModel` filled by the core, in the lab)

After slice 9: 200 raids. After each slice: its raids green, a small set committed, a report.

## 5. What is risky

- **Speed.** Every move looks ahead, and RUN's stops look ahead a lot. **A worker does it, the picture never waits:** `RaidB` is asked on the main thread for moves only; `ahead`, `reach` and the stops are worked out on a copy in a `WorkerThreadPool` task, and the board shows the last answer until the new one is there. The copy gets a `RaidBMap` of its own, for the map remembers ways it was asked for, and two threads must not write to it. Built with slice 9. After slice 1 a look ahead takes 1.4 ms on average and 9 at most, with nothing in the streets. Finding a raid's streets (`RaidBSearch`, 0.1 s, once 7.5 s) goes to the worker as well.
- **Order.** Hidden in the browser: `Array.sort` keeps the order of equals (here every sort gets a last key), object keys that look like numbers come sorted, others in the order they were added; `Set` and `Map` keep insertion. Where the result depends on it, the order is kept in an array and the line says so.
- **Traps of JavaScript.** Missing fields (`undefined`) decide things: `u.to`, `t.from`, `d.u`. Each gets a named "none" value. `Math.round` rounds halves up. Nearly all state is whole numbers: the judge stops at any other.
- **Hidden sharing.** Units are changed in place while lists are not; `copy()` must part exactly what the browser's does. The judge finds this only through `ahead`, so slice 2 comes early.
- **Words.** Refusals and reports are part of the rules here: about a third of the text of the file. Reasons are compared, reports last.
- **The old rules stay.** The tide raid and the auto-battle are not touched until the join.

## 6. Settled (orchestrator, 2026-12-31)

1. `ProtoRng` and `ProtoNum` came unchanged from `port-campaign-b`; `RaidBDice` lies over them.
2. runend goes on with `aim`, `orders` and `ahead` of the campaign, only what a raid needs to begin and end. The round of the campaign is the port's.
3. One fixed city for every campaign, the drawn one (seed 1).

4. **The raid gives no levels** (rule of the joined game, `BLevels`): a level comes only from a won netrun. The raid reads each operative's `lv` and wheel. Writing its result back leaves `lv`, `xp` and `offers` in `BCampaignState` as they were.

## 7. Done

- Slice 1, and slice 2 with it (looking ahead is in every compared state): 129 raids, 2,560 moves, 0 differ. Raids of whole campaigns with lasting works, four last raids among them.
- Slice 3: 129 raids, 11,041 moves, 0 differ, refusals and their words and moves taken back included. A look ahead takes 1.8 ms on average, 17 at most.
- Slices 4 to 7 at once: the browser always fires traps and combos together, so they cannot be judged apart. 444 raids, 38,727 moves, 0 differ: 36 without upgrades, 129 of the usual ones (campaigns and last raids among them), 270 more seeds, 9 aimed. All 30 combos, all upgrades, sites and cards came up. Not seen, so not compared: `guard`, and the bots' `spring` and `settle`; the bots play with slice 10. HIJACK, WRONG WAY and DEEP MUD never do by dice alone: `raid_record.js --aimed` looks for them and lays RUBBLE or a ONE WAY beside their way. A look ahead takes 3.4 ms on average, 23 at most.
- Slice 8, talents: `RaidBTalents` says where whose talents work, `RaidBShapes` which shape they give a trap; what each does stands where it changes something. `aim` and `retool` are in. 290 raids, 27,037 moves, 0 differ. To be sure the judge would notice, each of the 28 talents and the 6 kinds of small ones was switched off in the port, and each time a raid differed. Dice alone hardly ever brought ten of them to bear, so `raid_record.js --skilled` lays their traps where they work. The browser's `works` notes (which talent just did something) are words for the board and come with slice 10.
- Slice 9, what RUN stops for, and looking ahead beside the picture: `RaidBHalt` and `RaidBWatch` find the stops, `RaidB.stops`, `stops_at_start` and `stops_before_run` are the doors. `RaidB.beside()` is a copy for another thread, `outlook` works everything out on it, `RaidBAside` asks a worker and drops what has grown old, `RaidB.take` brings it back. Lasting works in the streets and the last raid were in slice 1; which works may be built belongs to the campaign. 278 raids, 25,731 moves, 0 differ, with nothing held back: 139 of them whole campaigns played by the browser's own bots, `guard`, `spring` and `settle` included. A stop at a place that fell (FELL) comes up only where nobody was posted, which no raid showed; its words are compared with slice 10. Finding the stops takes 36 ms on average, several hundred now and then (5 s once, with three comparisons running), hence the worker.
- Slice 10, words: every report, near miss, combo and long round reads as in the browser, and the notes on which talent worked. Left out until somebody uses them: partners, silenced, tally, placesOf, and the words for a trap under the pointer.
- Slice 11, the board's picture: `raid_record.js --board` runs the functions of `tools/raid_board_lab/export_fixtures.js` after every move, the judge compares ground and frames value by value. Slow in the browser (minutes per campaign raid), so only a dozen or so raids at a time. Left for the campaign: how a raid's ending changes it (`hq`, `places`, `people`, `lost_upgrade`), the frames `keep` and `gain`, the combos known so far, and the sentence "More on their ground".
- A live raid on the board: `RaidLive` and the lab `tools/raid_b/raid_live_lab.tscn`. A plain player (`tests/helpers/raid_live_player.gd`) plays one to its end in the tests.
