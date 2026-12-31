# Storyboard programme (designer 2026-12-30)
**Which version of anything counts: `docs/CURRENT.md`. Read it first; change it in the same commit as the work.**

Every sequence of the raid and every transition between game modes is storyboarded, reviewed, built and shown to the designer as a film (designer 2026-12-30: a video of each is enough; a browser build with shortcuts is paused, its brief is kept).
The orchestrator reviews and approves; nothing is built from an unapproved board.

## Stages of a sequence
`listed` > `boarded` > `approved` > `built` > `joined` (merged, tests pass) > `compared` (blind critics, old against new) > `done`

## Order of work
1. Flow map of all modes and transitions, with gaps. Raid boards in four groups.
2. Review: the orchestrator, then the cohesion lead over ALL boards together (one language, one rhythm over a whole campaign).
3. Detailed boards of every transition. City view and netrun choice first: that screen's own design is the largest known gap.
4. Shared pieces first (cue player, camera keys, transition stage, marks), then sequences in groups that do not share files.
5. A film of every sequence, old beside new, after every group that is joined.
6. Work that needs a machine (building, filming, long tests) goes to helper cloud sessions, a branch each (`claude/helper-*`, set up by `tools/cloud/setup.sh`); the orchestrator joins them.

## Status
| Sequence | Stage | Notes |
|---|---|---|
| raid: FLASHOVER | approved, being built | the pilot |
| raid package 0 (split, shared pieces) | joined 2026-12-30 | `raid/BUILD_PLAN.md` |
| raid packages 1 clock, 3 walls, 4 hold | building | helper sessions `claude/helper-raid-clock`, `-walls`, `-hold`; brief `briefs/raidpack.md` |
| raid group 4, endings | building | helper raidend |

## Rulings of the orchestrator on the flow map (2026-12-30; the designer can overrule any of them)
1. The spine is option 1 of `FLOW.md`: ONE CITY, DOWN IS IN. No cuts between modes. Place crosses city edges, person crosses netrun edges.
2. Jack in (B3): the locked dive stays; a 4 s version for later runs is boarded beside it for the designer to choose.
3. The city view may show the Heat a run adds and the raid it draws: facts of the rules, shown as marks, never as advice.
4. Our plan is yellow pencil everywhere. "Act" = a new tier or the corp HQ opening. No hideout hub. No raids in the middle of a run (F8 is not boarded).
5. City edges are boarded and tried in a lab on the browser city (`tools/raid_board_lab/fixtures/city.json`, drawn by `RaidBoardMesher` / `RaidBoardStage`), not on the old one.
6. Shared once: a camera path from pose to pose that any press ends, and one layer for what crosses an edge. Built by the "doors" helper, used by all.

## Groups of transitions
| Group | Edges | Who | Stage |
|---|---|---|---|
| city: the city view and netrun choice itself | B1, B2, G5 | helper city | approved |
| rooms: room to room | C1, C3, C5, C6, D2 | helper rooms | approved |
| runend: how a run ends | D3, D4, H5 | helper runend | approved |
| doors: into and out of the game, the shared pieces | A1, A2, A4, A5, P1 to P4, H7 | helper doors | approved |
| answer: the city answers | E1, E2, G1, G3 | helper answer | approved |
| cityraid: city and raid | F1, F2, F6, F7 | helper cityraid | approved |
| firstnight: the start of a campaign | A3, A6, B4 | helper firstnight | A3 approved, building; A6 revised (a real flight); B4 shelved (no hub events in the rules) |
| end: won and lost | H1, H3, H6 | helper end | approved |
| stickers | G2 | helper answer | approved |
| world: one city, never left | all edges | helper world | `World` is on the hub: one city, one camera, title to street (`WORLD.md`); its screens move over one at a time |
| fight: the four-wedge fight | C1, D1 | helper fight | approved: the ring is the lock on the room's door |

## Always within reach (designer, 2026-12-30)
The designer confirmed "down is in" and added: "Several UI aspects should be always available like the pause menu, like the HQ panel, crew panel, etc. they all provide information necessary for players to understand their power, abilities, and options during raids, netrun combats. Only not available while in the title screen."
So everywhere but the title: pause, HQ, crew (and what else the group "panels" finds) open over whatever is going on, from the same place on the screen and the same key, and close back to exactly the same state. They are things laid over the city, not places: the camera stays, nothing cuts. In a fight, a netrun and a raid they inform; what may be changed where follows the rules, never the panel.
Every board leaves their fixed place on the screen free and says what happens when one is opened in the middle of it.

| Group | Edges | Who | Stage |
|---|---|---|---|
| panels: always within reach | HQ, crew, deck and powers, Heat and raid, pause (P1 with doors), from every mode | helper panels | approved |

## Rulings on raid group 1, opening and walking (2026-12-30)
Boards in `raid/` (`group_1_opening.md` first). Approved as drafts; the check of all raid boards together comes before building.
Bridges follow the rules (raised only while they walk). What the order hides stays hidden: a black bar for group 3 and no ring until group 2 has come. START takes the first step. Holding STEP runs. The line that brings the next group sooner is not drawn. KILL SWITCH may hit a unit that is not on the map yet.

## Rulings on group runend (2026-12-30)
D3, D4 and H5 are approved. The browser rules say of giving up: the runner "is lost for good". So giving up plays DOWN without the fight (2.8 s); OUT is not built. The report page goes, its numbers are on hover and in the crew panel. Group rooms keeps the street alive behind the rooms.

## Rulings on raid group 2, traps and units, and group 4, endings (2026-12-30)
Group 2: all five defaults of `raid/group_2_traps.md` are right. Only NAMED combos open the camera. Build its step 1 (facts and marks without a camera) first.
Group 4: the windows say it (amber ours, cold white they are inside, orange we burned it). The site no longer bursts into 0s and 1s: digits stay for units, people and the HQ, so that a lost person is seen. CELL HOLDS for the HQ, ALL BURNED for sites. No red cross and no bonfire on an HQ that stands. The rules stay as they are.
Raid entry: it starts from the city view's REST pose (`transitions/poses.md`), so `RaidBoardStage.arrive()` gets a start pose from outside.
The panels' three stickers hang at x 926 to 1078, y 0 to 52 in every mode; group 1's proposal for the left edge is void.

## Rulings on group city (2026-12-30)
The city view, B1, B2, G5 and the poses are approved: A LIT GROUND is the ground, C SEND SOMEBODY the gesture, B only as a red dashed line when a run crosses a raid line.
Facts from the browser rules (`growth.js`): Heat of a run, won or lost: tier 1 +7, tier 2 +8, tier 3 +10, a site we had and lost +12 (always a tier 1 run, can be tried again). Raids at 25, 50, 75, 100, after that with every run. Tier 2 opens after two of tier 1, tier 3 and their HQ after three of tier 2. A win gives one level; tier 2 and 3 also one raid upgrade; only tier 3 takes a power from the boss; sometimes a recruit. The next raid's start, target and way are known before the run. HQ: repair 15 credits, 6 more each time, gives 5 %; recruit 40, 25 more each time; pulling somebody out of a site costs 16, 24, then 32 Heat. Nothing else is sold in the city; implants and cards are bought on the street.
The look is not approved yet: our ground reads as a green carpet. It has to be the raid's night city, gritty, with ink and neon.

## Rulings on group doors (2026-12-30)
All nine boards and SHARED.md draft 2 are approved: in is down through the haze to our one light, out is up, and the light stays on. All five defaults stand. SaveService writes beside the old file and renames, and a failed save is said to the player. One holder keeps the finished city meshes for a session; its design belongs to group cityraid, everyone else borrows. The haze is night, not violet: nearly black blue, with hard steps, grain and the neon of the streets glowing through its lower edge (the designer: do not overuse purple).

## Rulings on group panels (2026-12-30)
Approved: three panels, PAUSE, HQ, CREW; the game stands still on the frame of the press and goes on from it; "only looking". All five defaults stand; a winner is locked at the site until the next raid is over (browser rules, checked). Added: HQ shows `/root`, the wheel of five wedges with its stickers, which crack at 80, 60, 40, 20 and 0 % of the HQ's health (this IS the HQ's health, in place of hearts), and what the boss has lost.

## Rulings on group rooms (2026-12-30)
Approved: in through the picked room's window, its back wall is a door, and how it opens says where we are; out is one path backwards and on to the next block. All five defaults stand: the elite's moment of dark every time, its sticker stays small, lime light on every walked room, one close-up of the Site per run, the cache room is edge C8 of this group. Doors, shutters and the rooms seen from close by carry grime, ink and light (style bible), never flat colour. Panels: on the way in (door shut or parting) the edge ends and the panel opens; on the way out the camera is held and goes on.

Correction (browser rules, checked): `/root` begins empty. Five milestones earn one sticker each, chosen from three on offer. The boss has five abilities; each tier 3 site we hold switches one off, and that is what HQ counts.

## Rulings on raid group 3, combos and powers (2026-12-30)
Approved: eleven names, eleven pictures. All defaults in the boards stand; in particular: the same combo again in one raid stays on the map (name and loop, 1.2 s); a named combo wins the camera over a roadblock breaking elsewhere in the same step; when two names fall together MUTINY goes before BLIND PANIC and CRUSH before ROADBLOCK FOR GOOD, whose name then lands on the map; the truck's wreck under ROADBLOCK FOR GOOD stays as scenery, without its symbol; beams of torches move, they never blink. Build order as in `raid/group_3_combos.md`.

## Rulings on group answer (2026-12-30)
Approved: the street shrinks to one light, that light is a place in the city; then always WON, GOT, PAID, NEXT; only what exists plays; the news are true before they are told; two lime chevrons = here you may choose. Heat stays hatched at the end of a run and fills in the city (changes D3 and D4).
Browser rules, checked: a boss has five abilities; WINNING a tier 3 site takes one away for good, also if the site is lost later (this corrects the ruling on panels). A recruit is in the crew at once. New sites open beside ground just taken, inside the open tiers. From Heat 100 on every netrun draws a raid. An upgrade won in a netrun and a `/root` sticker are CHOSEN, and the choice comes before the raid or the next run: the chevrons wait on our HQ, and the next thing that would go on (raid, send somebody) opens that choice first.

## Rulings on the raid as one film (2026-12-30)
`raid/COHESION.md` and `raid/BUILD_PLAN.md` are in force; where a board says otherwise, they win. All fourteen fixes are accepted. In particular: the long version of a trap or combo plays once per CAMPAIGN (kept in the save), after that the short one; the same name again in one raid stays on the map; at most ONE dive a turn for something without a name (the first trap or the wall that breaks), none after a named combo in that turn. The last point narrows the designer's list of moments for the camera; it is told to the designer, who may take it back. The map's roofs go from violet to blue-black, under 10 % of the picture.
Work starts with package 0 as soon as FLASHOVER is joined; the group of endings keeps out of view and marks until package 0 is done.

## Rulings on group cityraid (2026-12-30)
Approved: the camera tips over the same streets and the raided house never leaves the eye; `city_mesh.md` too (two builds, handed over block by block behind the light front; one holder for the session; no mesh file on disk). All seven defaults stand. Checked in the browser rules: one run that crosses two marks draws ONE raid, of the higher mark; with a raid at hand levels, stickers, repair and recruiting stay open, new runs do not. A choice that waits (upgrade, `/root` sticker) opens before TO THE POSTS goes on. The great block of a corporation is a stepped pyramid in both builds.

## Rulings on groups end and stickers (2026-12-30)
End approved: AT the tower, not down; our own struck boards on its wall; one second of nothing after the boss; the light runs over the city from the tower; the faces of the lost are frames with the lit city in them; after a win their papers snow and OUR sticker closes THEIR case. Checked in the browser rules: there are exactly five tier 3 sites and each has ITS power of the boss from the start of the campaign (known on the map); tier 2 takes none. Who won a site is not kept by the rules: the save records it. The HQ run is a street. H7 after a win: the tower turns ours, no folder.
G2 approved: our house on the map IS the wheel of `/root`. A sticker comes before an upgrade; neither the raid nor a new run starts while a choice is open.

## The designer's four rulings of 2026-12-30, evening. They go before everything above
1. **The first corp is Solace.** Their HQ is THE GENOME CORE, the double helix (`plates/solace_hq_*.jpg`). Every board, still and film that shows a corp shows Solace.
2. **A netrun fight is the four-wedge fight** of the browser build: ONE ring of 12 wedges, mostly 4 ours and 8 theirs at the start (each enemy has its layout), four kinds, three needles (rules: `plates/browser_four_wedge_fight.jpg`; LOOK: `plates/fight_*.jpg`, confirmed; the Godot screen exists on `port-campaign-b`). The two wheels are over; no new work on them. Group "fight" makes its look.
3. **The bar for polish is the netrun plates** (`plates/`), for the street, the HQ, the city and the raid alike. A film is judged beside its plate.
4. **No cut anywhere.** From the title to the raid it is one camera in one real city: it flies out of and into real streets and buildings. Nothing fades, wipes, shuts, collapses or fogs over to load something else.

What rule 4 means in practice:
- One world that is never left: title, city, street, room, fight, HQ and raid are places and heights in it (group "world"). Game screens become layers of drawing and input over it. No `change_scene` that a player can see.
- What is needed next is built in the background while the player still reads or chooses. If it is not ready, the camera is slower or waits where it is beautiful; it never hides.
- Every pair of neighbouring shots shares the same building, seen all the way.
- Haze is weather, never a curtain: at no moment may it cover the picture. Doors shut because somebody shuts them, not to change what is behind; a room is left through its window or its door, by the camera.
- Allowed over the world: panels, papers, photos, words, and bits falling off something that ends. Behind them the same place goes on.
- A press that skips jumps to the end of the MOVE; that is the player's own cut.

## Panels are the composition notebook (designer, 2026-12-30)
All of our panels (crew, HQ, archive, combos, the sticker choice) take the composition notebook look: `briefs/notebook.md`, `plates/notebook_*.jpg`. It is built already on the designer's local branches; until they are pushed, layout and motion are built with stand-in art in one look file.

## Open points
- **Memory of the one city.** Highest use of the program, played with `tools/transition_lab/all_transitions.tscn` at 320 by 180 on a renderer without a graphics card, so pictures and meshes count in it: F1 (plain city) 1.4 GB, H3 "two lost" 1.9 GB, A5 (CONTINUE into a run's street) 2.7 GB (2026-12-30). Not compared with the time before the World's fronts. Group end measures the same on the graphics side.
