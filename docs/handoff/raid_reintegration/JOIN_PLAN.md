# The join: the port's game, shown our way

Ours = `claude/great-hopper-hlkzqz` at a27142efa. Theirs = `port-campaign-b` at f5b1b990b. Common base 885975b6. The merge has been tried in a tree of
its own; what is said to work below was run there (31 Dec 2026).

## Where the trial stands

- The merge gave 66 conflicts in the 85 files. All are resolved by a script, so it can be repeated when batch 12 comes.
- Every script compiles. For that 11 labs and 4 tests that played the old game were taken out, and single checks in 7 other tests (list in b and e).
- The joined game starts, and its scripted player opens the HQ, plays the guided fight and wins it.
- In the joined tree the port's own campaign tests pass: a whole golden campaign and a city campaign pressed through with the mouse, the raid flow (5), the
  screens flow up to the point where the run was cut off. **Not yet run:** the rest of its tests and the other golden runs; our labs; the game by hand.
- `RunOnStreet` (new, 80 lines) turns the port's run into what our street needs. Two campaigns' streets were tried: every one stands on the World's
  street, with a stand for the camera (428 checks).

Picture: `stills/join_fight_port_beside_plate.jpg` (left column the port; top right the plate `fight_forecast`; bottom right our drawing in the fight lab).
The port's fight is the approved look nearly line for line. **So the game takes the port's fight view, and our lab's own drawing of the face stays in
the lab.** What we add is the room, the lock, the way in and out. Seen in the picture: SPIKE has no sticker art in that lab scene, only a plain card; still to be checked in the game.

## Two answers needed from the designer

1. **Which rules?** "The game is the port's" and `CURRENT.md` (J2.12 is the newest word) do not agree; see f. I go on with the port's rules, and make J2.12 a slice of its own.
   Slices 1 to 3 and 5 do not depend on the answer. **Slice 4 does:** RaidBoard shows J2.12's raid, and the port plays another one.
2. **Which city?** The port builds a new city for every campaign (designer, 16 Nov). Our World stands on one fixed city (CURRENT, 30 Dec, newer). I follow the newer: the port's
   rules do not need a built city (they run on an abstract site list, "golden mode"), and `RunWorld.place_of` gives each of its sites a stretch of our streets.
   What is lost: another city every campaign, and the names and places that came from it.

## a) The 85 files

| Files | Side |
|---|---|
| `campaign_rules`, `demo_setup`, `netrun_session`, `campaign_state`, `operative_state` | gone (old rules) |
| `combat_scene`, `hq_scene`, `netrun_scene`, `title_scene`, `wheel_view`, `cam_feed`, `city_map_camera`, `design_lab/motion_lab` | gone (old screens). Our staging in them is read from history and written again in the slices |
| `street_route_data`, `street_route_overlay`, `street_route_view`, `route_rig`, `street_r2_materials`, `audit_dossier`, `ransom_lock` | ours, kept: pictures without rules. The parts that read the old session are cut |
| `run_manager` | theirs, with our "a failed save refuses to quit" |
| `save_service` | theirs in scope, our safe writing (`.new`, `.bak`) |
| `hud_bar`, `pause_menu`, `vinyl_sticker`, `notebook_look.tres`, `strings.csv`, `test_a075_focus_halo`, `test_raid_route` | theirs |
| `street_room_kit`, `city_building`, `route_room`, `corp_paper`, `vinyl_button`, `street_route` data and `.tres`, `ui_motion.tres` | both, by hand |
| `verb_sticker`, `holo_sticker`, `confirm_dialog` | both; our "no outline" switch went, because theirs has no outline at all |
| `DECISIONS.md`, `export_presets.cfg`, `test_manifest.json`, `schema_smoke_checks.gd` | both, one after the other (the manifest without files that are gone) |
| the rest (settings, fx, audio, dialogue, motion_skip, pencil_set, toast_note, heat_poster, grease_pencil_mark, city_map_overlay, combat_backdrop, project.godot, run_tests ...) | both, no contradiction |
| 18 old tests | gone, see e |

Three classes had the same name on both sides. Ours are renamed: `PanelNotebookLook`, `PanelNotebookCover`, `PanelTalentWheel`.

## b) Ours that leaned on what the port deleted

Besides the conflicts the port deleted 51 files that only draw (13,300 lines) and that we use: `netrun_art/street_r2_*`, `netrun_pose*`, `camera_rig`, the street
dressing, the dossier, some of the kit. They are restored and need nothing of the old rules.

| Group | File | What |
|---|---|---|
| rooms | `run_world`, `run_bridge` | rewired to `RunOnStreet` |
| rooms | `street_route_data.build`, `street_route_view.build_data` | dropped (old generated street) |
| title | `campaign_page` | target, ICE, home and first runner dropped: the port has no such choices. City seed stays |
| title | `run_bridge.home/down` | rewired: whoever calls says which page comes next |
| title | `held_picture` | rewire in slice 5 |
| panels | `panel_facts` | the reading of the old game dropped; to be filled from the campaign in slice 2. Until then the panels are empty in the game |
| panels | `crew_page` old wheel, `panel_sheet` old cards | dropped |
| end | `dossier_facts.build` | dropped; plain facts, to be filled in slice 5 |
| kit | `face_text`, `spinner_mini` | dropped |
| labs | `rooms_today`, `rooms_lab`, `doors_today`, `firstnight_today`, `answer_today`, `runend_lab`, `runend_game`, `runend_flight`, `panels_lab`, `modes_probe`, `lights_out_lab`, `panels_mock`, `fight_room` | `panels_mock` and `lights_out_lab` run again. The others are taken out and stay readable in the hub's history; the list of transitions says for each with which slice it comes back |

## c) The seams

The port has one owner, `BGame` (`scripts/ui/b/b_game.gd`): `apply_intent(move)` changes the campaign, `refresh()` puts up the view for `gs.c.screen`. **All our staging goes between these two; no picture ever makes a move.**

| Ours | Where it joins | How |
|---|---|---|
| World | `BGame._ready` | one World for the session, behind every view. Views lose their own backgrounds |
| street | `_set_view`, `_street_flow`, `_leave_street`; screen `netrun` | `WorldRouteView` on `RunWorld.route(RunOnStreet.of(gs))`; a chosen room is `go:<id>` |
| rooms | screens `fight`, `reward`, `safe`, `event` | the page hangs in the room the camera stands in |
| fight | `_show_fw` (it already takes the street picture away: `_drop_street_bg`) | `FwFightScreen` unchanged, clear background, in the hall; `RoomLock` round its ring; opens on a win |
| run's end | screen `nreward`; a lost fight | `RunEndStage`; the last frame of a loss as agreed with that group |
| WorldPanels | `_build_books`, `open_hq`, `open_workshop`, `open_menu` | our tabs (Esc, H, C), the port's books inside: CREW opens its ROSTER, HQ its ARCHIVE at OUR CELL, PAUSE stays ours. `BHudBooks` is not created. The port's HQ and weapons screens change things, so they are places of the map, not panels. Page by page: `docs/storyboards/PORT_PANELS.md` on `claude/helper-panels` (proposal, three points to rule) |
| CityView | screen `map`, `ops` | the port's sites as our places; `site_state` gives open, ours, lost. `BMapView` stays until this is accepted |
| RaidBoard | screens `brief`, `raid`, `after` | only with J2.12's raid (question 1). Until then `BRaidView` |
| title | `show_title`, `new_campaign`, `load_game` | `TitleCity`; resume through `RunBridge.down` |
| campaign's end | screen `end` (`_show_mounted`) | `BEndScreen`'s facts in our dossier and last flight |

A new class `BStage` holds this staging, so that `b_game.gd` gets only calls and stays easy to merge.

## d) Slices. After each one the game runs from title to end

| | What | Who | Done when |
|---|---|---|---|
| 0 | The merge itself | fight | compiles; port's tests and golden runs green; our labs open; a fight plays. The game looks like the port |
| 1 | World behind the game; street, rooms and fight in it; lock and door | rooms (street, rooms) and fight (hall, lock) | a run from the first choice to the last room without a cut |
| 2 | WorldPanels round the port's notebook, HQ, workshop, menu | panels | each opens from street, fight and city, and nothing moves behind; who is out reads as they are in the fight (`ss.fw.state`), FILES / ENEMIES fills from the four-wedge fight, BENCH and SELL are grey where they are refused |
| 3 | CityView as the map; city to street and back | city (with batch 12) | choose a site, run, come home, claim |
| 4 | Raid | raid | after question 1. If J2.12: rules first, then RaidBoard. If the port's: its raid screen stands in our city |
| 5 | Title, resume, run's end, campaign's end, lights out | title, runend | a campaign from title to title in one World |
| 6 | J2.12's other rules (f), if wanted | rules | one rule set at a time, each with its fixtures from the browser |
| 7 | Take out what no one shows any more; sounds; one look over the whole | all | full suite once |

1 first; then 2, 3 and 5 can go side by side. Only slice 1 makes `BStage`; the others add to it one after another through the hub.

## e) Tests

- **Go, their rule or screen is gone:** `test_vertical_pass2`, `abandon_quit`, `anim_p1_flow`, `anim_r2_city`, `anim_r3_combat`, `anim_r4_combat`, `anim_r5_city`, `anim_r5_combat`, `anim_r5_netrun`,
  `anim_r6_combat`, `anim_r6_netrun`, `art11_campaign_end`, `art12b_skin_chrome`, `b5_netrun_pages`, `bloom_wiring`, `heat_all`, `horizontal_pass20/21_screens`, `na23_route_flow`,
  `parity_netrun`, `plan1_1b_menu`, `street_override_hold`, `w1r1_sticker_fold`; and of ours `test_tide_raid_waits` (the raid inside an old run).
- **Taken out until their slice writes them again on the new game** (their subject stays, their old screen is gone): `room_passages`, `world_run_flow`, the lock hanging in the room (`room_lock`) and
  taking up a run in its own room (`run_bridge`) in slice 1; eight checks of `panels_stand_still`, four of `panels_pages` in slice 2; `run_end_stage`, two checks of `title_city`, one of
  `practice_flight` in slice 5; resuming from the backup file (`save_safety`) in slice 5, because the port writes its campaign save itself.
- **Already on the new game:** `run_bridge` (flight there and home), `world_route`.
- **New:** `test_run_on_street`.

## f) The port's campaign (10 Dec) and the browser's J2.12 (newer)

**The same:** the fight engine (v28, the same block by checksum), 3 energy, 5 cards, 9 statuses, four classes with 30, 30, 27 and 33 health, street generator, rarity, credits, card prices, Heat marks 25, 50, 75, 100.
Ordinary fights begin at 6 to 6 in both. "4 ours, 8 theirs" in `CURRENT.md` and `tools/fight_lab/RULES.md` is wrong: only AUTOCLAVE begins so.

| | Port | J2.12 |
|---|---|---|
| Raid | grid, weapons, devices, plays itself | the night of 13 minutes, roadblocks, five traps; the raided site is always lost |
| City | 5 chains of 3, HQ after three tier-3 wins | free districts; five tier-3 sites; HQ after three of tier 2 |
| Start | one of three pairs, no site, a guided fight | three people, three sites, a raid upgrade |
| Enemies | 18 | 42, chosen and strengthened by tier |
| Bosses | AUTOCLAVE | five by seed; powers over the tier-3 sites, a lost one is off for good |
| Fight costs | 2 free shields, then 1 health a wedge | no shield, 2 health a wedge |
| Cards | 87 | 94 |
| Crew's help | the same always | by level, then a rest |
| Heat | stops at 100, can fall | never falls; past 100 every run draws a raid |
| /root | 6 stickers on 20 wedges | 5 wedges in order |
| Only here | weapons, workshop, armory, stationing, events, uniques | locked site and PULL OUT, DMZ, raid upgrades |

Newer is J2.12. Largest first: raid; city and districts; campaign flow; bosses and enemies; talents; the rest are numbers. Not known: how tier-3 hacks stand
on the new fight, and whether the guided first fight and the uniques are to stay.

## Risks

- Both sides use key C: our CREW tab, and HOLO / CITY in the port's raid. One of them needs another key (slice 2).
- The renames of our three notebook classes are done in the merge; no group should do them again on its branch.
- The port draws its own city for map and street. With the World behind it both would stand at once, so slice 1 must not build theirs (`prefetch_city`, `_warm_screens`).
- The full suite takes much memory (about 5 GB a process here): two shards at most on a machine with 16 GB.
- `test_playtest_tools` fails here on Linux (it asks for Windows), on both sides.
