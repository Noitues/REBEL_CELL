# Bringing the browser build, the art and Godot together: gaps and roadmap

2026-12-29. Judged against: browser build **J2.12** (artifact "Rebel Cell: joined campaign"), the art mailbox up to
**A-165** (`art-pass` fc074489), and Godot **main 885975b** (2026-10-26).

## In short

- **The browser build is the gameplay to port.** Its raid is a different game from both raids on main: a column walks
  real streets, you slow it with roadblocks and hand-sprung traps, and you burn evidence before it arrives.
- **The art has a ruled direction but no marks for this raid.** A-164 (B2) says: top-down over the real city, dimmed,
  with a blueprint of the raid's streets. Its marks were drawn for the earlier raid (stops, weapons, slots).
- **The new look is started.** A raid board in Godot draws three recorded raids of the browser build in the B2 look.
  See "What is built".
- **Blocker: the newest Godot work is not on GitHub.** The mailbox names Campaign B, the vertical slice, the
  `BRaidView` raid, city C3 and the four-wedge fight port. All seven commits I looked up are missing there. Phase 2
  onward should start from that tree, not from main.

## 1. The browser build

| Part | State | What Godot main has |
| --- | --- | --- |
| Raid (Slow Burn 13) | Settled in structure: posts, plan, run in 3 groups, stay behind, lasting works. 5 traps, 5 unit kinds, 6 site kinds, 12 named combos, about 15 upgrades. | Two other raids: the auto-battle (`raid_resolver.gd`, GDD 7) and Solace's Infected Tide (`solace_tide_*`) |
| Campaign | Free map in 3 tiers, Heat lines at 25 / 50 / 75 / 100, site lock and PULL OUT, levels, /root stickers, corp HQ, 5 bosses | An older campaign loop, Heat bands and Exploits |
| Netrun | Street graph with four-wedge fights | Street view exists; 6-slice, 30-tick wheels |
| Save | Seed + moves | State snapshot |

What the browser does well and the port must keep: the same seed and moves always give the same game; every refused
move gives a reason; streets are the real course, not a board.

What must **not** come over as it is:

- **The side panel.** It is a wall of text; the art rules call that a hard fail (B-081).
- **Forecasts.** "In 10 steps at most" and "+2 upgrades" conflict with A-164, which bans outcome text in player view.
- **Its colours.** Mint for your ground and red for several meanings; the bible has lime for ours, red for threat.

No recorded play exists: the saved-games table holds two empty J1.0 games. My judgement is from the rules, the
screens and scripted raids, not from people playing.

## 2. Gap list

P1 = blocks the new raid, P2 = needed for one cohesive game, P3 = after that. Size: S under a day of agent work,
M a few sessions, L a milestone.

### Raid look
| # | Gap | P | Size | State |
| --- | --- | --- | --- | --- |
| L1 | A board that shows the real streets full screen | P1 | M | **Built** |
| L2 | Marks for units, traps, roadblocks, sites, street features | P1 | M | **First version built**, vector; art to judge |
| L3 | Evidence as a burning bar with the health marks | P1 | S | **Built** |
| L4 | Your ground, DMZ and corp ground on the city | P1 | S | **Built** |
| L5 | Trap effects that change the city (lights out, fire light, foam) | P1 | S | **Built**, with hit moments (2026-12-29); no sound, by ruling. Units, props and effects rebuilt after the designer's target pictures; art to judge |
| L6 | Placing roadblocks, springing traps and features by hand, undo, moving a roadblock | P1 | M | **Built**: every move through one signal |
| L7 | Crew posts before the raid; "who stays behind" | P1 | M | **Built**: posts, STAY BEHIND at the site |
| L8 | Why a move is refused, without words (A-129 badges) | P1 | S | **Built**: nine small signs |
| L9 | Lasting works: steel gate, rubble, gridlock, one-way | P2 | S | **Built**: in the city and flat |
| L10 | After the raid: verdict, keep a play, pick an upgrade | P2 | M | **Built** (report, keep a play, pick an upgrade) |
| L11 | How the 12 combos are taught and announced | P2 | M | **Built**: a page of stickers that starts blank and fills as combos land |
| L12 | Zoom and pan; the last raid is dense | P2 | S | **Built**: three steps, pull, stays over the raid |
| L13 | Beacons for GUNNER, SAPPER, HACKER, FIXER | P2 | S | **Built**, redrawn with solid signs that move; approved 2026-12-29 |
| L14 | Pieces besides traps (DOUBLE UP, TRIPWIRES, container, REROUTE, setting a trap again), burning a netrun card, words for what is pointed at | P2 | S | **Built**; burning takes two presses, approved |

### Cohesion
| # | Gap | P | Size |
| --- | --- | --- | --- |
| C1 | **Two cities.** The browser's streets are real courses (1,744 corners, 22,497 buildings); main has planner city A2 on a 121 m lot grid. The raid's rules need the first. | P1 | L |
| C2 | The cut from the map's iso camera to the raid's top-down one (raid half **built**; the map half waits for C1) | P1 | S |
| C3 | The city's cel buildings, ink and light on the raid's city (**built** on the board) | P2 | M |
| C4 | One set of marks for map, raid and netrun: site icons, crew, ownership | P2 | M |
| C5 | Transitions: map to raid (half built, see C2), raid to report (**built**) | P2 | M |
| C6 | HQ hub "The Den" (A-165), elite reward "Holo Fan" | P3 | M |

### Rules and integration
| # | Gap | P | Size |
| --- | --- | --- | --- |
| R1 | Raid rules as a pure GDScript core with the browser as the judge | P1 | L |
| R2 | City, districts and streets of a raid (`ground.js`) | P1 | M |
| R3 | Levers and texts as content `.tres` | P1 | M |
| R4 | Campaign: tiers, Heat lines, site lock, levels, stickers, bosses | P1 | L |
| R5 | Four-wedge fights on the street (a port exists off GitHub) | P1 | L |
| R6 | Save: old saves will not load; needs a version step | P2 | S |
| R7 | GDD 5 to 8 describe other rules; no milestone covers this | P1 | S |
| R8 | Retire the tide raid (ruled) and the auto-battle | P2 | S |

## 3. Roadmap

**Phase 0. One tree (now).** Push the missing Godot branches. Freeze J2.12: store its rule files in the repo as the
reference. Rewrite the GDD's raid and campaign chapters from it.
*Done when:* a fresh clone has every branch the mailbox names, and the GDD matches J2.12.

**Phase 1. The raid look (started).** L6 to L8 next, then L9 to L13, with an art review after each group.
*Done when:* all phases of the three recorded raids play on the board, a new player can say what is happening without
the text panel, and the art judge gives 8.5.

**Phase 2. Cohesion.** Settle C1 first, since everything else sits on it. Then C2 to C5 in one pass.
*Done when:* map, raid and netrun screens side by side read as one game in one city.

**Phase 3. Rules core.** R2, R1, R3, in that order. Can run beside phases 1 and 2.
*Done when:* 200 seeded raids give the same result, step by step, in JavaScript and GDScript.

**Phase 4. Join.** The core fills the board's frames instead of the recordings; then R4, R5 and R6.
*Done when:* a campaign plays from the first netrun to the corp HQ in Godot, and replays from its seed and moves.

**Phase 5. Retire and tune.** R8, balance, performance, full suite, human playtest.

The seam that lets phases 1 and 3 run at once is `RaidBoardModel`: the recordings and the future core fill the same
fields, and the look knows no rules.

## 4. What is built

`scripts/ui/raid_board/`, `shaders/raid_board/`, `content/config/raid_board_look.tres`, `tools/raid_board_lab/`. Nothing
in the game opens it yet, and it shares almost no files with other work, so it can merge onto either tree.

- **Real raids.** `export_fixtures.js` plays the browser's own rules and records each step.
- **The real city.** Every street and building at its true place, dimmed; the raid's streets as a cyan blueprint; lime
  and amber borders for your ground and the DMZ.
- **Effects in the city.** A BLACKOUT puts the windows out. A CAR FIRE lights the walls.
- **Few words.** Unit kind is a shape, held units carry one bead per step left, the column is a list of marks on an
  intercepted order. No forecasts.

Run: `godot --path . res://tools/raid_board_lab/raid_board_lab.tscn` (1 to 6 raid, arrows step, Space plays, C camera).

| | |
| --- | --- |
| ![Browser raid](stills/browser_raid_J2_12.jpg) The browser raid | ![Board, top-down](stills/board_middle_topdown.jpg) The board, top-down (B2) |
| ![Board, iso](stills/board_middle_iso.jpg) The same moment, iso | ![Last raid](stills/board_last_topdown.jpg) The last raid |

My own faults with it so far: units crowd at busy corners; the
last raid is dense until you zoom; roadblocks and traps on short streets overlap. Speed on a real graphics card is not measured.

## 5. Designer rulings (2026-12-29)

1. **Raid camera: top-down.** The iso view stays a lab switch only.
2. **City: the browser's.** It replaces planner city A2; C1 is now a port, dressed with the current city's art.
3. **Raid UI: not yet.** Do not polish panels, bar or hand now. The health marks stay as built until the UI pass.
4. **Classes: GUNNER, SAPPER, HACKER and FIXER replace the current classes.** They need their own beacons (L13).
5. **The tide raid retires** for the browser's raid. Remove it when the new raid is joined (Phase 5), not before.

So the order inside Phase 1 is: the board in the world first (L6, L9, L12, L13, C3), panels and wording last (L7, L8, L10, L11).
