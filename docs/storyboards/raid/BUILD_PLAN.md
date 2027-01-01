# Build plan: raid groups 1 to 3
Out: FLASHOVER, group 4 (other session). Times and values: the grammar in `cohesion_raid.md`.

**Why a split comes first:** `raid_board_marks.gd` (1830 lines), `raid_board_view.gd` (1050), `raid_board_props.gd` and `raid_board_look_data.gd` are touched by nearly every board. Unsplit, no two builders can work at once.

## Package 0: seams and shared pieces (one builder, before all others)
**Must exist first:** FLASHOVER joined; `helper-1` (group 4) joined or told to keep out of view and marks for these days; the exporter changes of worktree `agent-ae3867a516724a365` joined.

**0a. Move, change nothing.** Proof: tests green, stills of four fixtures identical.
| New file | Out of | Later owner |
|---|---|---|
| `raid_board_event.gd` (RefCounted: which list, which frame, who has priority) | view | 0 |
| `raid_board_route.gd` | marks | 0 |
| `raid_board_beads.gd` (beads, ticks, wear) | marks | 4 |
| `raid_board_walls.gd`, `_jam.gd`, `_arrows.gd`, `_boxes.gd` | props | 3, 4, 5, 6 |
| `raid_board_torches.gd` | figures | 5 |
| `content/config/raid_shots/*.tres`, one a package | look data `shots` | each |

**0b. Shared pieces**
1. Cues: facts `settled`, `turned`, `landed`; looks `place`, `cause`; keys NAME, NAME_LATER, NAME_AGAIN. Runs on the view's delta only: no timers, no `TIME` (panels stop it).
2. Event: only NAMED combos dive; one unnamed dive a turn; order of names (MUTINY before BLIND PANIC, CRUSH before ROADBLOCK FOR GOOD, BACKFIRE before a broken wall); lengths seen before come in as a parameter, from the save.
3. Route: wipe and write only what changed; eaten from behind.
4. `raid_board_front.gd`: contact time along streets (fire, orders, bulbs, spark, dark).
5. `raid_board_acts.gd`: table of acts by name, one file of poses a package; digits leave with a direction.
6. `site_beat(marker)`; hop and landing pip on a card.
7. Exporter: missing fields, 14 combo and site and 5 card recordings.
8. One film scene for all: `raid_shot_film.tscn -- --raid= --from= --to= --mode=first|later|again|map`.
9. Map roofs from violet to blue-black.
10. Empty test files of all packages in `test_manifest.json`.

## Packages 1 to 7, at the same time
| # | Boards | New classes | Files it alone touches | Borrows |
|---|---|---|---|---|
| **1 Clock of the raid** | raid_open, start_walk, turn_end | `raid_board_opening.gd`, `raid_board_round.gd` | column, fuse, `stage.arrive` | route; sheets that fly to a target (group 4) |
| **2 Hand** | crew_post, plan_place, plan_extras 1-3, burn_card, crew_powers | `raid_board_spikes.gd`, `raid_board_ash.gd` | hands, card, crew, burn card and row | route, `site_beat`, pip; the driving wall (3) |
| **3 Walls** | roadblock, works, plan_extras 4-6, GARAGE | `raid_board_bridge.gd`, acts of the truck | walls, works | route, beads |
| **4 Stuff that holds** | unit_signatures, trap_foam, trap_fire, trap_jam, POWER | acts of holding | beads, jam, effects and its shaders | front |
| **5 Voice and dark** | trap_orders, trap_dark, STAMPEDE, BOOMERANG, BLIND PANIC, MUTINY | acts of the crowd | arrows, torches, flat stickers, dark spots | front, beads |
| **6 From above, and sites** | CRUSH, ROADBLOCK FOR GOOD, FREIGHT, MARKET, MARKET DAY, HARBOR, RADIO | `raid_board_stall.gd`, `raid_board_boat.gd` | boxes, debris | route, front, `site_beat` |
| **7 Bike, scout, blast** | WIPEOUT, SPILL, BUSY HANDS, BACKFIRE | `raid_board_trails.gd`, acts of bike and scout | (new files only) | front, walls, effects |

**Order inside a package:** facts and marks on the map first, then the dive, then NICE.

**Borrowing across packages**
- 7 starts with WIPEOUT and BUSY HANDS. SPILL needs 3's slap, BACKFIRE 3's ram and 4's short fire front: last.
- 6: MARKET DAY needs 4's jam and foam in two waves: last.
- 2: GUNNER needs 3's driving wall: last. FIXER does not.
- 4 owns the scout's bites and its cutting pose; 7 uses both.
- 5 needs any trap for BOOMERANG: today's foam is enough.

**Shared files after 0:** view, marks and event belong to the joiner. A builder who needs a hook asks for it by name; no edits. `DECISIONS.md`: lines in the hand-back, entered at the join.

## Tests
- 0: `test_raid_event.gd` (who dives, priority, lengths, one dive a turn), `test_raid_route.gd` (shared head and tail stay), cue lists have no faults. Every NAME list keeps the grammar: name after `settled`, one name, one exit.
- Each package: one flow test a board on its fixture: cues end, a press gives the same end state, reduce motion gives it too, the panel key loses nothing.
- Between gates `tools/precommit.sh`; full suite once, at each join.

## Films
Only `tools/run_windowed.py`, from a worktree, with the scene of 0b.8. Per board: first, later, again, map; old beside new; the board's own checks on a contact sheet. After all: raid 2 whole (`raid_middle`), then the last raid, judged against the rhythm table.

| Package | Fixtures |
|---|---|
| 1 | hand 0, first 7-20, middle 37-38 |
| 2 | hand 0-9, extras 3-5 and 13-15, the card recordings |
| 3 | wall 4-7, hand 12-15, works, middle 28-29 and 69-73, gate recordings |
| 4 | drop 1-3, middle 31-37 and 47-48, first 10-19, jam recording |
| 5 | found 1-3, dark 0-3, stampede, boomerang, panic, mutiny |
| 6 | crush, good, wall 4-5, marketday, three `site_*` |
| 7 | wipeout, spill, busy, backfire |

## Order of joining
0, then 4 and 3 (others lean on them), 1, 2, 5, 6, 7. With fewer builders: 1, 3, 4 first; they are seen in every raid. BACKFIRE, SPILL, MARKET DAY and MUTINY never came up in 48 plain raids: last of all.
