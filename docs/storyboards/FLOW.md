# REBEL_CELL: how the whole game moves
Map: `flow_map.png` (same numbers). City screen: `city_brief.md`, `city_directions.jpg`.
**Times come from the code and its motion settings, not from a film**; my two test films never got their turn on the render queue. Looks are judged from existing captures.

**Ground.** The Godot game still runs the old campaign on the old city. The ruling of 2026-12-29 makes the browser build's city, classes, raid and campaign the real ones. So I map today's Godot screens and set targets for the browser's campaign. Where the two differ, the edge says so.

## 1. Modes
| Space | Modes | Made by |
|---|---|---|
| Title | Title (slots, codex, options), New campaign, Tutorial fight | `title_scene`, `hq_scene.show_start`, `combat_scene` |
| City | City view, Crew/level, Market/repair/recruit, Hub event, Raid at hand. Browser only: `/root` stickers, What changed | `hq_scene.show_hq`; browser `map`, `runner`, `hand`, `stick`, `stop` |
| Netrun | Street, Fight, Reward, Mainframe, Terminal, Rest/Workshop, Run end | `netrun_scene._show_current` |
| Raid | Posts, Plan, Walk, The site, Their report, Keep a play | `RaidBoardView` (labs only today); old: `hq_scene.show_raid_playout` |
| The end | Corp HQ run, Gate, Boss, Lost, Won, Case file | `netrun_scene._mount_hq_run`, `CentralServerGate`, `RansomLock`, `EndShot`, dossier |
| Any time | Pause, Desktop, Saved game | `pause_menu`, `RunManager.resume` |

## 2. Edges
State: **G** good, **W** weak, **X** hard cut or missing. Budget is for the new board.

| # | Edge | Function | Seen today | | Budget |
|---|---|---|---|---|---|
| A1 | Launch to title | main scene | Engine start, then the title is there | W | 4 s, first launch 9 |
| A2 | Title to new campaign | `new_in_slot` | LOADING dims about 1 s, cut to the picker page | X | 1.5 s |
| A3 | New campaign to first city | `new_campaign` > `show_hq` | Page slides 0.22 s. No story, no "why". Browser opens on "pick an upgrade" | X | 9 s |
| A4 | Continue to city | `load_slot` | LOADING, cut | X | 1.5 s |
| A5 | Continue into a run | `go_to_netrun` with no site | The old wireframe jack plus CONNECTING, then the dive | W | 1.5 s |
| A6 | Title to tutorial and back | `start_tutorial` | Cut both ways | X | 1.5 s |
| B1 | Pick a site (inside City view, not drawn) | `select` | 0.5 s camera ease, card swaps | W | 0.6 s |
| B2 | Site to who goes | browser `runner` | Godot: photo hand on the same page. Browser: a page of text | W | 0.6 s |
| B3 | Jack in to first room choice | `Fx.jack_in_link` | The locked dive: about 13 s, any press ends it | G | see 6 |
| B4 | Hub event and back | `open_due_venue_event` | It is simply the next page | X | 1.5 s |
| C1 | Room choice to fight, elite, rack | `enter_node` | Fight fades in 0.25 s. No way in. Elite looks like any other | W | 1.2 s |
| C2 | Fight start to first hand | `_deal_hand` | Cards dealt from the deck | G | keep |
| C3 | Room choice to Mainframe | `enter_node` | Page 0.22 s | W | 1 s |
| C4 | Room choice to Terminal event | `enter_node` | Paper drops 0.22 s: right medium | G | keep |
| C5 | Room choice to rest, workshop | `enter_node` | Page 0.22 s | W | 1 s |
| C6 | Any room back to street | `_show_map` | Map is there again, target moved on | X | 1 s |
| C7 | Street to grid view and back | `_zoom_out_to_grid` | One camera move, 1.1 s | G | keep |
| D1 | Fight won to reward | `_continue_pressed` | VICTORY, held 1.4 s, then LOOT | G | keep |
| D2 | Reward to next room choice | `_show_map` | Page gone, map back. No walk | X | 1.2 s |
| D3 | Fight lost to run end | `_show_end` | Defeat waits for a press, then a terminal | W | 4 s |
| D4 | Run won or given up to run end | `_show_end` | Terminal, photo, sticker slap. Same room for all three | W | 2.5 s |
| E1 | Run end to city | `Fx.jack_out_link` | Dive backwards, then CRT on. A black frame at the switch | W | 3 s |
| E2 | What changed: site taken, Heat, lock, level, new ground | `show_hq` | Rings on the small map and a line of text. Browser: a page of sentences | X | 4 s |
| F1 | City to raid at hand | `show_hq` with a raid due | Order paper among other papers. Old Solace raid replaces the page | X | 3 s |
| F2 | Raid at hand to posts | none; `RaidBoardView.open(arrive)` waits | The board's own 1.3 s way in exists, nobody calls it | X | 2.5 s |
| F3 | Posts, plan, walk, site | `RaidBoardView` | Panels swap, camera moves are fine | W | under 1 s |
| F4 | Site to their report | `RaidBoardView` | Camera at the site, paper beside it | G | keep |
| F5 | Report to keep a play or upgrade | browser `work`, `gain` | Another page | W | 1 s |
| F6 | Raid over to city: found, taken, all burned, HQ hit | `_leave_raid_report` | Report page, then city page. The city shows nothing | X | 4 s |
| F7 | What changed straight to raid at hand | browser `stop` | Text says RAID COMES NOW | X | 3 s |
| F8 | Raid in the middle of a run (old rules) | `_show_raid` | Page over the run | X | do not board |
| G1 | Crew, level, talent | crew hand, browser `level` | Page or panel; promotion has no moment | X | 2 s, once per level |
| G2 | `/root` stickers | browser `stick` | Not in Godot | X | 1.5 s |
| G3 | New tier or the corp HQ opens ("act change") | tier rule | A changed number | X | 6 s |
| G5 | Market, repair, recruit | `_build_hq_page` | Hand of cards swaps | W | 0.5 s |
| H1 | City to corp HQ, up to its gate | `_mount_hq_run`, `open_gate` | No dive; keycards slap in at the gate | W | 9 s |
| H2 | Gate to boss | `gate.breach_pressed` | Cards in, BREACH turns pink, fight | G | keep |
| H3 | Boss beaten to won | `_show_end_shot` | A photo of the city, nothing happens in it | X | 15 s |
| H4 | HQ falls to lost | `RansomLock` | Lock closes over the city | G | keep |
| H5 | Last runner lost, or campaign abandoned | `_show_end`, `confirm_abandon_campaign` | Run end or a cut, then the lock or the file | X | 6 s |
| H6 | Lost or won to case file | `show_dossier` | Paper opens 0.9 s. Good for lost, flat for won | W | 3 s |
| H7 | Case file to title or new campaign | `go_to_title` | Cut | X | 2 s |
| P1 | Pause, options, codex | `pause_menu` | Panel over a dimmed game | W | 0.3 s |
| P2 | Pause to title | `go_to_title` | Cut | X | 1.5 s |
| P3 | Resume into any mode | `RunManager.resume` | State exact, picture is just there | X | 1.5 s |
| P4 | Quit to desktop | `quit_game` | Dialog, window closes | W | 0.5 s |

Resume (P3) by mode: city, posts and plan come back by the A4 move. Street, rooms, reward and an open fight come back by A5, ending in that room. A raid walk must return to the same frame of the same turn; that needs a test, because the raid is not in the saved game yet.

Count of 46: 8 good, 17 weak, 21 cut or missing (H6 is good for lost, weak for won).

## 3. The spine
### Option 1, recommended: ONE CITY, DOWN IS IN
There is one city, and the game never leaves it. The camera's **height and tilt say which mode we are in**.

| Height | Tilt | Mode | Feeling |
|---|---|---|---|
| Far, in haze | low | Title, Won, Lost | the city as it stands |
| High | slant, 40 degrees | City view | we plan |
| High | straight down | Raid | they come, we watch from above |
| Street | eye level | Netrun, rooms, fights | one of us is in |

1. **Deeper is down, back is up.** Always. Sideways only for the next room.
2. **No cuts between modes.** A load hides in the dive's collapse, behind paper, or in haze.
3. **The raid is a tilt, not a dive.** From the slant the camera tips over the same streets until it looks straight down. Netrun goes in; raid looks on. That is how the hand tells them apart within half a second.
4. **One thing crosses every edge.** The *place* crosses for city edges: the same block, lit, on both sides. The *person* crosses for netrun edges: the photo in the city is the photo at the wheel. The *Heat line* never moves on screen while the city is seen.
5. **Things laid over the city are not places.** Crew, market, `/root`, codex and pause slide over it; the camera stays put.
6. **Media keep their jobs.** Paper arrives only from them. Pencil draws our plan (yellow) or their route (red). A sticker names what is now true. Bits mean something ends or loads.
7. **Signature move:** the jack-in dive that is already locked, and its reverse. Nothing else may use a full dive, so it stays special.

**The hundredth time.** Moves seen every turn or room stay under 1.5 s and start on the click. News on the city shows only what changed; no change, no pause. A press always ends it. A first sight (first raid, first new tier) may be long once per campaign.

### Option 2: THE TABLE
Everything lies on the Cell's table: the city is a screen in it, papers and photos lie around, the camera leans into the screen. It gives papers, photos and stickers a home, and the title a room. But the Cell's HQ room was dropped, it puts a frame round the city we want to show, and every edge needs an extra step out and in. It also makes the raid a thing on a screen, not in the street.

**Why option 1:** the raid board, the grid view and the dive already move this way. Mostly it joins what exists.

## 4. Gaps, worst first
| # | Gap | Why it hurts | What to do |
|---|---|---|---|
| 1 | **City view / netrun choice does not carry the decision** | Seen before every run. Site, person, Heat and raid are four separate readings; free sites look alike | `city_brief.md`, own agent, first |
| 2 | **The old city and campaign are still in Godot** | Every city edge would be built twice | Build city edges only on the browser city. Until it is joined: board, and try in a lab |
| 3 | **Raid is not joined at either end** (F1, F2, F6, F7) | The best-looking mode starts and ends nowhere; losses leave no mark | Group 2 |
| 4 | **Nothing happens in the city after a run** (E2, G1, G3) | The whole reward of a run is a line of text | Group 1 |
| 5 | **Rooms cut** (C1, C3, C5, C6, D2) | About seven times a run: the most seen edges | Group 3 |
| 6 | The start has no story (A3) | First minutes: no target, no reason, no "this is ours" | Group 5; words need the designer |
| 7 | Winning is a still photo (H3) | The one moment everything aims at | Group 6 |
| 8 | The jack-in is about 13 s against a 4 s rule | About 24 runs make 5 minutes a campaign | Question 1 |
| 9 | Losing a person is the same page as giving up (D3) | In the new rules they are gone for good | Group 4 |
| 10 | Old wireframe jack on Continue (A5) | The bible rejected it | Remove with group 5 |
| 11 | Title doors are cuts (A2, A4, A6, H7, P2) | Every session starts and ends on one | Group 5 |

## 5. Groups for boarding
Seen = rough times per campaign of about 24 runs. The browser campaign may be shorter; the order stands.

| Order | Group | Edges | Seen | Value | Risk |
|---|---|---|---|---|---|
| 0 | **City view itself** | B1, B2, G5 | 24+ | very high | high: a new screen on a city not yet joined |
| 1 | **The city answers** | E1, E2, G1, G3 | 24 | very high | middle: needs before and after states |
| 2 | **City and raid** | F1, F2, F6, F7 | 3 to 7 | very high | high: two cameras, two systems |
| 3 | **Room to room** | C1, C3, C5, C6, D2 | 150+ | high | low: one scene; must never slow play |
| 4 | **How a run ends** | D3, D4, H5 | 24 | high | low |
| 5a | **Doors: in** | A1, A2, A4, A5, P3 | each session | middle | low; loading times |
| 5b | **First night** | A3, A6, B4 | 1 | high | middle: story words |
| 5c | **Doors: out** | H7, P1, P2, P4 | each session | low | low |
| 6 | **The end** | H1, H3, H6 | 1 | high | middle |
| 7 | **Inside the raid** | F3, F5 | 3 to 7 | middle | low; give to the raid agents |
| 8 | **Stickers** | G2 | about 5 | middle | low; after the city view |

- **Leave alone:** B3, C2, C4, C7, D1, F4, H2, H4. F8 dies with the old raid.
- **Can start now:** 3 and 4 (netrun scene), 5a and 5c (title, run manager). They do not share scenes with the raid board.
- **Wait for group 0's camera pose:** 1, 2, 5b, 6.
- **Build first, once:** one camera path (pose to pose, any press ends it) and one "what crosses" layer. Groups 1, 2, 5 and 6 all use them.
- **Test page:** one shortcut per edge number, each with its from-state saved. For E2 and F6 one for each outcome.

## 6. Questions for the designer, with what we do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | The bible locks the jack-in with "no shortened setting"; the new length rule says every run under 4 s. Shorten after the first run of a campaign? | Keep the lock; a press ends it. Board a 4 s version beside it (terminal typed at once, reveal and mark together) |
| 2 | "No forecasts" against the browser map, which shows the Heat a run adds and the raid it draws. Allowed? | Yes: both are fixed facts, shown as a mark, never as advice |
| 3 | Our plan is orange pencil on the current HQ page, yellow in the raid | Yellow everywhere |
| 4 | Is the first story told, and in whose words? | One order paper and one sticker, no speech |
| 5 | Raids in the middle of a run: gone for good? | Yes, as in the browser build |
| 6 | The roadmap still lists a hideout hub, the bible dropped it | Dropped |
| 7 | "Act" exists nowhere in the rules | We use new tier and corp HQ open |
