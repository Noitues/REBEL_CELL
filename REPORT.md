# World: reports (newest first)

## a7b0d471a - FINISHED, for batch 34: the start on hub 33 (4e4bc53d4) (2027-01-01)

The old start is the default. The cuts are in, the new start is behind `city_first` / `-- --on-a-thread`, and `python tools/start_minute.py` is ready for the designer.

- **Merging hub 33:** one conflict, `city_view_ground.gd` (your `_thick` kept, it asks `CityLuck` now). The `Node3D` types broke one line, in `test_world_route.gd`; mended. After that
  every script parses, and `test_start_is_small` still passes.
- **Fast tier in parts, 3 at a time: 503 scripts, 501 pass.** `test_city_pg2` and `test_playtest_tools` fail, the same two that failed on untouched 9cb1183fc in this container.
  I did not run them on untouched 4e4bc53d4.
- **Started for real, both ways:** the title stands, and 75 s later the five other pages I asked about are loaded, no errors.
- **You may see red lines in `start_minute.log`** ("Could not resolve external class member", `b_end.tscn`): the measuring ends the game one second after the words, while it is still
  loading its other pages. They do not come when the game is left running. `start_minute.txt` is not touched by it.
- **start_minute here:** 6 min 25 s, longer than yesterday's 3:44. This container is slower today: yesterday's c7504bd44 takes as long on it (old way 31.9 s; merged 30.2 and 30.7).
  Without a card: city 18 s sooner, words 29 s later. The two-minute limit on the designer's computer is still a guess, and Windows is untried.

**Not checked:** the full tier, `whole_loop`, a Windows export, a real card.

## c7504bd44 - your points 2 and 3 are ready; still on hub 32, NOT the hash to join (2027-01-01)

Waiting for the name of hub 33; then I merge it, mend the types and run the fast tier in parts. That hash is the one for 34.

- **The old way is the default.** The new start: `city_first` in `title_city_look.tres`, or `-- --on-a-thread` for one start. `-- --at-once` forces the old one. The cuts stay.
- **For the designer: `python tools/start_minute.py`** in the project's folder (Godot not found: `--godot "C:/path/to/Godot.exe"`). One start to warm up, six measured, old and new by
  turns, each ends by itself; then `start_minute.txt` with the table and one sentence. Your 0.5 s is in that sentence.
- **Saves and settings:** the game runs in an empty folder of its own. Checked here with checksums before and after: nothing changed.
- **How long:** 3 min 44 s here without a card, reading in included. On the designer's computer I expect under two minutes, but have not measured it; reading in new files for the
  first time comes on top. Tried on Linux only, not on Windows.
- From the project's folder scripts are read more slowly than in an exported game (old way here 17.7 s against 9.7), so a difference shows larger than a player would have it.
- "Longest freeze" counts from the city until one second after the words; before the city both ways show the still picture.
- Here, as expected without a card: city 11.7 s sooner, words 13.6 s later, "the old way stays".

**Checked:** the check before a commit, 22 tests, 0 failing. This replaces `user://start_times.txt` and the four exported starts I asked for below.

## c8a2fc852 - FINISHED, but please read "the catch": the start shows the city first and reads the game on a thread (2027-01-01)

On batch 32 (9cb1183fc). New main scene `scenes/b/start.tscn`. Measured in the exported game, in this container **without a card**, second start:

| milliseconds after the program began | old start | new start |
|---|---|---|
| lines of script before the first picture | 247,000 | **37,000** |
| the living city is seen | 9,600 to 9,800 | **4,000 to 4,100** |
| the title's words, so the first possible press | 9,600 to 9,800 | **17,300 to 17,500** |
| the same on OpenGL: city / words | 7,900 / 7,900 | 2,600 / 10,600 |

**The catch: here the words come later.** The software card takes the processor the reading needs. A real card should not do that (three busy programs beside it slow
the reading just as much; read at once it takes 4.6 to 4.9 s), but I cannot measure it. If it stays so on the designer's machine, the change is not worth it as it is.

**Question to you: may the designer start the exported game four times?** Twice as it is, twice with `-- --at-once` (the old way). Each start leaves a line in
`user://start_times.txt`; those four lines decide. To take only the new start back: `run/main_scene` in project.godot to `res://scenes/b/b_game.tscn`; the cuts can stay.

**Your goal of 2.5 s after the first line** is not reached here on Vulkan (3.6), on OpenGL it is (2.3).

- **The cuts** (more than 14 in the end): Settings, Fx, RunManager, the World and the title ask for the rest by name. New small files: `ScriptKind`, `ExitJobs`, `OpenModals`,
  `RaidBoardShaders`, `CityLuck`, `BSlotFiles`. The rule and why: TECH_SPEC, "The start". `test_start_is_small` fails above 45,000 lines and names the way a class came in.
- **For everybody:** `World.street`, `.raid`, `.hall` are `Node3D` by type now: `var plan: WorldStreetPlan = world.street.plan`, not `:=`. All 2,479 scripts here parse; a branch that
  is still out may need this in a line or two.
- **Others' files, technical only:** rooms (one type in `world_route_rig`), walls / cityraid (`raid_board_stage`, `_effects`: constants moved), run end (types in `end_world`).
- The content (1,817 files) is read after the title's city, no longer before it.
- The handover is not seen: 0.14 of 255 between the last picture before and the first after.
- Window closed while it reads: it goes at once, the program ends when the reading has. Jumps, `--boss1` and the playtest bridge skip the new start.

**Checked:** the fast tier, 498 scripts, 496 pass. `test_city_pg2` and `test_playtest_tools` fail, and fail the same way on untouched 9cb1183fc in this container. They ran in
pieces: one process over 190 scripts grew past 6 GB and was killed; I did not look whether that is old. **Not checked:** the full tier, `whole_loop`, a Windows export, a real card.

## City's 2c3e772d8 tried on top of 267494eda: the start picture still fits (2026-12-31)

Tried in a copy, nothing new on my branch: 2c3e772d8 merges with 267494eda without a conflict. `splash_shot --check`: 0.45 of 255 apart, 2.0 are allowed. So if that is
city's last hash, **the start picture I already took (f17f58d43) is the final one** and need not be taken again. test_world 26 and test_title_city 8 pass. My skyline
patch is in both already and sits well beside city's new colours by owner. The rest of the tests did not run on this mixture.

## 267494eda - FINISHED, for 32: the city behind our street steps back in the overview (2026-12-31)

One commit on f17f58d43 (batch 30, city d2247e70a, start picture). Picture: `films/overview_steps_back.jpg`, above before, below after, together with rooms' 35d4afe1f.

- `World.step_back(share)` dims all of the city but the prepared street. Measured in the picture: the houses behind at 0.72 of their brightness with their windows
  lit, our street 1.0, the view at the choice unchanged. A third less LIGHT looked like a sixth, so the number is 0.58 of the light (`steps_back` in WorldLookData).
- **It does nothing until rooms adds one line** in their `world_route_rig.gd` (under `sky.show_at(over)`: `world.step_back(over)`); I have told them. If both are on
  your table at once, put it in while joining.
- The street only. The climb's overview at THE GENOME CORE is untouched.
- `sky_cars.gdshader`: that rooms uses it for its lanes stands in DECISIONS now.
- `check pre`: 69 tests, 0 failing. Not run: the full suite, a real card.

## f17f58d43 - FINISHED: batch 30 and the finished city in my branch, start picture (2026-12-31)

Merged plainly: hub 3aed80c93, then city d2247e70a. Two conflicts, both only text: CARD_MINUTE.md (your one-line start, my five rows) and test_raid_board_view.gd
(city still had tests in it that the hub has moved to test_raid_board_hand.gd; the hub's order kept, nothing lost).

- **The start picture came too early.** I had taken it when your word to wait for city's new colours arrived. It fits d2247e70a, so `--check` is green until
  city's next hash joins; then I take it again when you give me that hash. To spare the repository one megabyte, join c723496ee instead: the same without the picture.
- **Programs waited for, in the merged state** (start to the raid's turn, empty caches): still 0. The finished city brought none with it.
- Your question whether the 5.1 s and the street's jerks went away with the old map's model: the 5.1 s did not come from it, see 19a32682f below; batch 30 alone
  still has them. The street needs the designer's file.
- `check pre` against 3aed80c93: 66 tests, 0 failing (parse, smoke, validate clean). Not run: the full suite, a real card.

**Correction to point 6 of the report below:** counted on batch 29. In batch 30 `scripts/ui/raid` is down to 349 lines and nothing outside names its classes any more.
`CityView3D` is still named by 32 scripts outside `scripts/city3d`. The largest are the fight's old backdrop (`arena/combat_backdrop`, backdrop_catalog, backdrop_city_store), the
old street (`b_street_*`, b_jack_run, b_room_fx), the old map (`b_map_view`, map_ahead), title_city and run_manager (one line). The knot is 555 scripts, 159,700 lines.

**What the playtest bridge would need for a raid on the new board** (not built, as you said). Today it answers "the raid waits in the city" and gives no moves: a tester who plays
through it is stuck at the first raid.
- What is there: `RaidLive.play(move)` takes a move as plain data, `is_busy()` says when the next may come, `refused` says why not, and every frame carries what is
  allowed now (`RaidBHand.of`: who may be posted, reroutes, containers, cards, traps left). So no rule has to be written again.
- To build: (1) one file `moves_raid.gd` that turns a frame's "may" lists into moves with arguments: trap (kind, corner), wall (street), post (person, place), take back, the
  cards, spring / again, start, step, keep / nothing afterwards. I expect about 200 lines. (2) A way from the city's page to its running `RaidLive`. (3) "Go to the raid" as a move of the
  city's page. (4) `moves_b._raid` asks the new file. (5) One flow test: a raid from its start to its report through the bridge alone.
- One thing to decide: a map has many corners. I would list only those the crew can reach and that matter (on the attackers' ways), with street names, and say how many
  were left out. Otherwise a tester reads a hundred lines a turn.
- For now `game_raid_by_hand` plays raids by mouse without the bridge.

**What waits for you:** the word that the clean-up is on the hub (then the 14 cuts), and city's hash (then the start picture).

## 19a32682f - FINISHED: the city's 5.1 s and its 30 jerks were mine; 83 waits for the driver are 0 now (2026-12-31)

One commit on 755feef80. Please let it into the next batch: every player with a real card feels it.

**1. City.** Your guess (the old map's model) was not it. With empty caches batch 29 does the same here: 25 pictures in the city that wait, the longest 3.8 s,
all of it in drawing. Two causes, both in the World:
- `FirstUses` (my warming up) DREW each pair of shader and mesh once. What is drawn before its program is there makes the picture wait for the card's driver.
- The engine builds programs ahead for the edges in the PROJECT's settings (off), not those of the view (4x). So each was built once for nothing, and the
  right one while the picture waited. That hit every new thing in the World, not only the warming up.

Now `PictureQuality.put` tells the engine what the player chose (it takes it while running), and the pairs hang there hidden: built in the background.
Programs of the 3D picture that a picture waited for, counted from the start, empty caches, software renderer:

| on arriving at | batch 29 | now |
|---|---|---|
| city | 28 | 0 |
| street | 47 | 0 |
| fight | 81 | 0 |
| raid | 83 | 0 |

The count is what this machine can prove; the milliseconds only the card can. 22 of the 2D pages remain (the engine makes none of those ahead).

**2. Street: not explained.** I found nothing that comes twice a second: scripts 1 ms in every picture, no program built, memory and nodes unchanged, no thread
at work beside it, no picture far from the others. "Two a second" is an average; they may all have come in the first seconds. 34 programs were waited for between
street and fight in batch 29, so it may be the same cause, but I have NOT shown that. The new file will say it.

**3. card_minute.** Says in which second the jerks came, and for the ten longest: game / draw / rest, the 3D picture's processor and card time, programs waited for
or built beside, change in draws, nodes, video memory. The window is 1920x1080 whatever Settings say. New row "its turn": the raid while its turn plays.
`--only=city|street` stops early. The table is in WORLD_COST.md, without the computer's name. **One more minute on that computer is worth it**, best twice
in a row: the second run shows what is left once the driver's own cache is full.

Checked: `check pre` against 755feef80: 24 tests, 0 failing. Not run: the full suite, a real card.

**4. The exported game plays, with the same numbers** (755feef80, plain export; so not format 15 yet):
- A whole raid by mouse, `--seed=2 --win=300`: 72 frames, 70 moves, won (23 of 67 left). All 82 checksums (every frame, report, city after) equal the
  editor's. The exported program crashed (segmentation fault) once AFTER everything was over, while closing without a renderer, with my walk's player built in;
  I have not looked for the cause. The run walks closed properly.
- Runs through the playtest bridge: four campaigns to their end, 500 moves, everything each page offers equal to the editor's. 14 campaigns in a row
  without a script error. One line repeats in the log without a renderer (`rp_texture is null`), which is a picture asked for where none is drawn.
- **Found on the board, told to cityraid:** the RADIO MAST gives traps of any kind, but a card whose own traps are used up is locked at 0, so the free one cannot be that
  kind; with all kinds used up it cannot be laid at all. The rules allow it.

**5. (a) Reading on a thread, the try you asked for.** The title does not stutter: with everything read on a thread (280,000 lines) the longest picture is 29 ms, none
over 50. Reading takes 8.6-9.3 s beside drawing instead of 5.75. **But** any script the main thread loads meanwhile, even 42 lines, waits until the whole knot is
read: 7.2-7.6 s frozen. So the knot has to be cut first. Today the largest is 170,000 lines (564 files); with the 14 cuts it is 14,400 lines, about 0.3 s. Then:
read in pieces, leaves first, and everything the title itself needs before the thread begins. (b) waits for hold's clean-up as ordered.

**6. Who still uses the old screens.** `scripts/ui/raid` (38 files, 16,709 lines) is reached from: b_map_view (STEP_BRIEF, raid_stop_marks), b_game (three VIEWS),
b_ops_view and b_hq_look (raid_look, raid_glyphs, raid_look_marks), moves_b (BRaidView, b_raid_place_model), settings_panel (a path in the key table), two .tres and
tests. `CityView3D`: run_manager once (the prewarm), the rest inside `scripts/city3d`. Note: the playtest bridge knows only the OLD raid page; when that goes,
testers have no moves in a raid until the new board gets some.

Next: city's finished d2247e70a and batch 30 into my branch, then the start picture.

## 755feef80 - FINISHED: the title has its dark towers back; paper for the start scene (2026-12-31)

One commit on 494895ecd.

**A correction first.** The report below said the skyline patch held both changes and that its third picture showed both. It held only the limit on rooms'
fronts; I had tried the two one at a time and never together. Now both are in, and `films/skyline_three.jpg` is new: before the join, joined, now.

**1. Skyline.** Fronts only in the ring round the Core and from down in a street; the evening light only on the map (city's own wording of the line, so
the two branches do not clash). Same stand, before and after:

| | changed |
|---|---|
| city from above, down to the street, the street, the choice | nothing to see |
| foot of the climb | the ring keeps its fronts; a few houses behind it are dark |
| climb, step 4; flight to the Core; half height | their far houses lose the warm windows and pale walls |
| **the climb's overview** | **darker and calmer all over, the Core stands out more. Rooms should look at this one**, it is their picture |

Checked: the check before a commit, 16 tests, 0 failing; world 25, title 8, climb 23, Core 3, city view 29, all pass. `--check`: fits (0.2). City's next
state makes it old again; I take the last picture when that joins.

**2. Paper: what is read before the title.** Exported, second start: 6,900 ms until the game's first line. **RunManager alone is 5,750 of them.** The
engine takes 500, the content about 600. RunManager knows Fx, Fx knows Settings, Settings knows the playtest bridge, and that knows the whole game.

*The five greatest parts of the 283,000 lines it pulls in:*

| | lines | needed for the title's city? |
|---|---|---|
| `scripts/ui/kit` (HUD, notebook, map marks, motion) | 55,000 | hardly: Motion, Palette |
| `scripts/core` (rules) | 45,000 | no |
| `scripts/city3d` (the old map's city) | 42,000 | a few builders |
| `scripts/ui/raid_board` | 29,000 | its shaders and house builders, not the board |
| `scripts/ui/raid` | 17,000 | no |

*In this order the knot comes apart* (lines the start still needs, after each cut; counted, not tried):

| what the start no longer knows | left | whose |
|---|---|---|
| BGame | 243,000 | mine |
| the playtest bridge (one line in Settings; a tool, and in every player's start) | 224,000 | raidend |
| PanelLayer (Fx, RunManager) | 206,000 | panels |
| WorldRoom | 187,000 | rooms |
| HqEdge (one line in the title) | 145,000 | HQ |
| the old map's CityView3D | 129,000 | city |
| RaidBoardView, RaidBoardStage | 97,000 | walls, cityraid |
| HudBar, NeonCity (Fx) | 82,000 | HUD |
| CityPrewarm (RunManager), CityMapOverlay | 55,000 | city |
| WorldStreet, PageTransition | **45,000** | rooms, Fx |

- **What to expect:** at the same speed per line, about 1 s of reading instead of 5.75, so the living city some 4 to 5 s earlier. An estimate.
- **What comes behind the still picture:** nothing. The still goes when the city lives; the rest is read on a thread while the title is seen, and the
  first press waits for it if it is quicker.
- **What I try first, before any cut:** whether reading 240,000 lines on a thread makes the title stutter. If it does, the plan has to change.
- **How:** Settings, Fx and RunManager ask for these by name when they need them, not by class. No rule and no save changes.

**3. The exported game's walk (a raid and a run):** I have offered raidend to do it and wait for their answer.

## 494895ecd - FINISHED: the start of the game on city's join; an exported game keeps its numbers (2026-12-31)

On city's ce65cc13b, with dc9f431ce and the export repair d51be77bd in it. raidend's 8a564d7b8 is already in the hub.

**1. Please take the export repair even if the rest waits.** In every exported game **65 number lists in 33 files are empty**, among them all the raid's
numbers per raid and all combo values. No error is shown. `@export var x: PackedInt32Array = []` loses its values on export; written
`= PackedInt32Array()` they arrive. Hub 29 still has 46 such lines.
- The hub alone: `git am films/export_on_hub_1a3cbdab0.patch` (this branch). Three test scripts run there, all pass; not exported again from that hub.
- With this branch: all 46,204 stored values are the same in the pack as in the editor.
- It changes only the spelling in seven files of `scripts/data` that belong to raid, walls and city. A test names any new one. Delete `.godot/exported`
  before an export, or Godot takes the old files.
- raidend's 7ffca692b repairs other things (pictures, presets) and does not overlap.

**2. The skyline: two causes, not one. Not in this hash**, I am waiting for a yes from rooms and city. Pictures: `films/skyline_three.jpg` (before the
join, now, with both changes).
- Rooms' fronts make the far walls pale, as you said. My limit: the ring round the Core, and everywhere from down in a street.
- City's new evening light round HQ shines on the title too, turns the towers brown and the windows too bright. One line: only on the map.
- Ready as `films/skyline_on_5dd8465ed.patch`. The title is looked at with it, the climb and the streets not yet.

**3. The start picture, part of your gate:** the command in the head of `tools/transition_lab/splash_shot.gd` with `-- --check` says `SPLASH fits`, or
`SPLASH IS OLD` with exit code 1. It compares the picture with the living title, not a hash of files, so a change nobody sees does not call for a new
one: the same city differs by 0.6, the one before the join by 5.1, 2.0 is allowed. It needs a window, so it is a tool and no test. **City's next look
(c5148f8d6) and the skyline patch both need a new picture.**

**4. The 14 s, measured in the exported program** (official release template, Linux, here without a card, milliseconds from the start):

| | from source | exported, second start | exported, very first start |
|---|---|---|---|
| scripts and data read, first line of the game runs | 14,000 | **6,500 to 7,200** | 7,500 to 7,700 |
| the title is set up | about 16,000 | 7,500 to 7,800 | 10,100 to 10,600 |
| the living city on the screen (picture 2) | 16,000 to 20,000 | 11,000 to 12,000 | 30,000 to 31,000 |

- 6.3 s of the 6.5 to 7.2 stay without any renderer: it is reading, not drawing. **That is above your 5 s, so by your rule: the start scene, after hold's
  clean-up.** I do not begin before you say that hold is done. The still picture of the city stands there meanwhile.
- The very first start spends about 27 s more in the **graphics driver**, which here is a program and no card. Godot's shader baking does not help (tried:
  0.7 s). What a real card needs for it is unknown; worth one look when somebody has one.

**5. Costs with rooms' tiles** (one run, against the city in the same run): raid map 1.07 (was 1.31 to 1.40), raid close 0.62, street 1.43. Nothing to do.

**To join:** one conflict with hub 29, in `tests/unit/test_raid_board_view.gd`: keep the hub's test (`test_houses_give_way_to_the_units_as_they_are_drawn`).

**Checked:** the check before a commit against ce65cc13b, 42 tests, 0 failing; before that, one by one, the tests of world, title, climb, flight and city
meshes. A round map, JACK IN, street, fight and back was filmed without an error. The start picture is taken anew and fits. **Not checked:** full suite,
`whole_loop`, this branch together with hub 29, a Windows export, a real card.

## dc9f431ce - FINISHED: the city from the first second of a start; CONTINUE waits for nothing (2026-12-31)

On 99a0b1b17. **Goal reached with one limit:** the city is on the screen about **half a second** after the start, but as the engine's still picture. The
living city takes its place, in the same spot, after 18 to 20 s here. 14 of those are Godot reading our scripts (below).
Film: `films/cold_start.mp4`. The second of dark at 0:15 is my recording (the test window lies beside the screen until then), not the game.

**Table first** (cold start here, no card, 1280 x 720, milliseconds; single runs move by 10 to 20 %)

| from the program's start | before | now |
|---|---|---|
| first picture of the city | about 23,000 (before it: the old violet city, then dark) | **about 500**, a still |
| engine and autoloads: reading all scripts | 14,000 | 14,000 |
| notebook covers painted before the title | 2,700 | 0 (a thread, after the title) |
| far city | 4,100 | 430 |
| houses round HQ | 830 | 340 |
| rest of the title | 280 | 270 |
| the card's first picture of the city | 3,600, dark | 3,000 to 4,000, the still stands |

| CONTINUE, pressed 3 pictures after the title (with raidend's 8a564d7b8) | before | now |
|---|---|---|
| until the campaign is there | 11,000 to 12,000 (your number) | **20 to 1,160** |
| the same, first time ever for this city | | 8,000 |
| NETWORK after 25 s in the city | | 1,700 until its city stands |
| NETWORK at once | | 9,000 until its city stands |

**What I did**
- **The start picture** is the title's own view, no longer the old violet city, and it stays until the card has really drawn the city.
- **The city's meshes** lie in `user://world` (4.7 MB), named by a hash of the scripts and content they are made from. Missing, broken or from another
  build: it is built as before. First start after an update: about 4 s more.
- **The old map's model** belongs to NETWORK alone now. It is made quietly once the player has stood in the city for 3 s.

**To join**
- **Take raidend's 8a564d7b8 with it.** Without it, a start with a saved game still stops for about 5 s on the title. It applies on top without a conflict.
- City is joining 99a0b1b17 at the moment. I leave that alone, and put this on top of their result myself. Against today's hub it has one
  conflict that is new, in `b_game.gd`; the others are those city is solving.
- **The start picture must be taken again after every change of the city's look**, else the start jumps from one city to another. One command, in
  `tools/transition_lab/splash_shot.gd`. I do it after city's join.

**Checked:** the check before a commit, 141 tests, 0 failing; twelve new tests in three scripts. The two halves together: measured, not run through the
tests together. **Not checked:** full suite, `whole_loop`, a real card, a real full-screen window, an exported game. NETWORK opened at once shows its
page without a city for those 9 s.

**The 14 s: your decision.** The game's 338,000 lines are read on one thread before its first line runs, because Settings, Fx, RunManager, the World and
the title all hang together (1,189 files). To get a living city early, a small start scene would have to need only the World, and the rest be read
while the title is seen. By my count, 14 cuts bring that part from 279,000 to 45,000 lines, so perhaps 14 s down to 3 or 4; that is an estimate, not
measured. It touches `Settings`, `Fx`, `RunManager`, the HUD and the panels, which belong to others. **I propose it as a batch of its own, after 29.**

## Walls' new look of the map, measured: nothing to do (2026-12-31)

Hub 446b3f84e + walls d4ee28c97 + my 99a0b1b17, two runs, milliseconds a picture:

| | run 1 | run 2 | against the city in the same run |
|---|---|---|---|
| raid, the map | 573 | 608 | 1.31 and 1.40 |
| raid, close | 334 | 365 | 0.76 and 0.84 |
| the street | 685 | 767 | 1.56 and 1.77 |

The map is still cheaper than the street. **Rooms' tiles (ea0e7ecc7) are not measured with it:** four conflicts. City is joining them now; I measure after that.

## 99a0b1b17 - FINISHED: the raid board costs what the street costs (2026-12-31)

Your message of 13:18. Base: walls c8264b10a on top of 716231bd6, hub 28 was not out. City was told to take 716231bd6.

Milliseconds a picture here, without a card; single runs move by 10 to 20 %.

| | before | now |
|---|---|---|
| `card_minute`: raid board | 962 | **527** |
| its 3D part alone | 845 | 470 |
| street in the same run, whole / 3D | 471 / 433 | 478 / 446 |
| map (planning), against the city of its run | 2.42 | 1.27 |
| closest look, against the city of its run | 0.79 | 0.74 |

**What was dear on the map** (931 ms, one part switched off after the other): houses 572, smooth edges 134, the city's ground 53, shadows 45. Rain, units, ink and mirrors did not stand out from the noise. The closest look was never dear: 302 ms, cheaper than the city.

**What I changed, all technical:**
1. Rails, stairs, tanks and drinks machines were 546,000 of the houses' 777,000 triangles. From above, the shader threw every pixel of them away. They are meshes of their own now, hidden for exactly as long. The street and our HQ have the same.
2. Three `discard` in the raid's houses made the card work out every wall twice. Inside the World the corners decide it now.
3. The wet mirrors are hidden on the map, where none is ever lit.

**Is anything lost?** Laid over one another with the light standing still, the map differs only at the moving signs. One thing can differ in the closest look, and I did not stage it: a billboard in front of an event goes as a whole, not cut along a circle.

**A fault in c8264b10a you should know of: inside the World its wet mirrors do not compile, so in the real game none is seen.** Walls cured it in a2c44033d; I took their `raid_mirror.gdshader` word for word, and the mirrors show (lower right of the sheet). Please do not join c8264b10a without that file. One literal colour in `raid_board_mirrors.gd` line 105 failed the lint test; it comes from the look now.

Walls' newer map look (up to cb6478dff) is **not** in this and not measured. Nothing to propose to walls or cityraid: no look had to go.

**Sheet:** `films/world_raid_cost.jpg` (left before, right now; map above, closest look below).

**Batch 28 came out while I measured. Please take this as one patch, not as a merge of my branch: `films/raid_cost_on_hub28.patch`** (`git am` on 446b3f84e). A whole merge meets nine conflicts, nearly all of them city's light against my quarters. That is the join city is making now, so I left it to them. The patch is 99a0b1b17 alone, with the hub's own fix of the mirrors kept. On 446b3f84e the map goes from 870 to 581 ms (1.79 to 1.30 of the city), the pictures are the same but for a few moving pixels, and eight scripts pass (world, city_meshes, cityraid_joined, raid_end, lint, world_route, the_climb, gl_light). Batch 28 has the mirrors' compile fault cured already. After city's join I merge the hub and look at the dive again.

**Tests:** quick check green (129 tests), cityraid_joined, raid_end, the_climb, world_route and five more pass; a real round of 877 frames without an error, which plays no raid. Full suite and `whole_loop` not run. Measured only without a card.

## 716231bd6 - FINISHED, take this instead of 24e018ed4: my two faults of the dive, and one command for the user's card (2026-12-31)

Your message of 12:17. The hub's 64addcd7c is merged in. `shaders/city_view/*` was not touched after 24e018ed4; city knows that hash and how the quarters' map works, and needs to change nothing for this.

1. **The strip at 4.4 s is gone.** The light climbed 0.3 m for each metre it ran along the street, so at first it lit a low band of all houses. Now it is 12 m: house after house lights up whole.
2. **The dark houses at 3.0 to 3.5 s.** They were the quiet ground I had made round every place for its pin. It wakes now as the eye comes near, and near houses carry their quarter's two colours. Still a little darker than what is round them at 3.0 s; at 3.4 s no more, to my eye.
3. **FirstRun** was already in 24e018ed4.
4. **One page, one command: `docs/handoff/raid_reintegration/CARD_MINUTE.md`.** City, street, fight and raid board, 60 s each, played by itself, into `card_minute.txt`. For the user:

       python tools/run_windowed.py --allow-main-checkout --timeout 900 --log card_minute.log -- --resolution 1920x1080 res://tools/transition_lab/card_minute.tscn

   I ran it here with 10 s each and no card, never on Windows or a real card. City 387 ms, street 471, fight 250, **raid board 962**. So look at the raid row first.
   The flights between the four are not in it; `world_cost.tscn -- --card` stays for those.

**Pictures:** `films/world_dive_sheet.jpg` (four seconds of the dive in the real game), `films/world_district_round.mp4` (made new).

**Cost of 1 and 2:** not clear from one noisy run. The whole machine was about 20 % slower in it (the city, unchanged, 421 against 352). Against the city the street is as before (1.61 to 1.65).

**Tests:** quick check green (41 tests), eleven scripts round World, stage, shaders and lint pass, the real round runs through without an error. Full suite and `whole_loop` were not run on this hash.

## 24e018ed4 - FINISHED, take this instead of dab3c2abf: with rooms' 1607165f8, and FirstRun (2026-12-31)

Your two messages of 10:56 and 11:07 reached me after dab3c2abf. Everything under dab3c2abf below holds here too.

- **rooms 1607165f8 is merged in.** We had both cured the noise in the far city's windows; one cure is left, in the shader itself. rooms' fix of the ten times too large crosses is kept.
- **One thing changed in rooms' rule:** the near side of a street goes down only when the camera looks across it. On the way up from a taken street, that hid the street. From 10 to 20 degrees down it now goes down anyway (`bow_steep`). THE CLIMB looks level and keeps rooms' picture; a test holds both.
- **FirstRun:** wedges, near quarters, far city and the street's plan go through it. I took `scripts/core/first_run.gd` from end 65939949a unchanged, without its test: that comes with end's branch.
- **Cost with rooms' windows:** the city 352 ms, 4.0 s down 617, the street 582 (before my work 399, 569, 598). So the middle of the dive is about 8 % dearer than before. Measured on d08ad75e3, before `bow_steep`.
- **Better by the merge:** the target at 4.4 s stands out less, since its neighbours have living windows too.
- **Pictures and film** are made new: `films/world_district_round.mp4`, `world_district_before_after.jpg` (its 3.0 s from dab3c2abf), `world_climb_before_after.jpg`. In the last one the warm windows on the right come from batch 27: those quarters are ours there.
- **Tests:** quick check green (39 tests). Eighteen scripts passed on d08ad75e3; five of them again on this hash. Full suite not run. The real round runs through without an error; `whole_loop` was run on 3e58a7105, not again.

## dab3c2abf - FINISHED: the city lit by district, the middle of the dive, the far city behind THE CLIMB (2026-12-31)

Batch 27 (8a4df26e3) is merged in. rooms' files were left alone. No row of CURRENT.md changes.

**Pictures:** `films/world_district_before_after.jpg` (left before, right now: the city, then 3.0, 3.8 and 4.4 s down), `films/world_district_page.jpg` (the real page with its pins),
`films/world_climb_before_after.jpg`. **Film:** `films/world_district_round.mp4`, the real game: city, street, room, taken, city (36 s).

- **By district:** light keeps together in quarters of about 430 m, with dark ground between. Each has two colours: a warm and a neon one on our ground, two cold ones on theirs. Main streets are light veins. The harbour is calm.
- **Pins:** for 230 m round every place the city is quiet.
- **Middle of the dive:** roads are dark, wet asphalt with lamps and lane marks from about 3.0 s. The pale slabs are gone: they were the light on the chosen place, which never went out on the way down. The target's fronts come later and climb faster; its neighbours have more shop light.
- **THE CLIMB:** the far city's windows and streets stand behind the near houses, and the noise in its windows is gone (it was there before, too).
- **Cost:** not dearer. City 399 -> 358 ms, 4.0 s down 569 -> 568, street 598 -> 563, on a processor without a card; two runs differ by up to 10 %. Table in WORLD_COST.md.
- **Stutters:** the new map takes 58 ms in the pool, and 0.3 ms in a picture when places change. The table under d6b7d1ab2 was not measured again on this hash.

**Not yet good, by my own eye:**
1. At 4.4 s the target still shows for about a tenth of a second as a cut-off strip, while its light climbs.
2. Between 3.0 and 3.5 s the houses round the target are darker than before and after that.
3. No blind critic has seen this. Your 6.6 and 7.0 are not measured again.

**Tests:** quick check green (19 tests); fourteen scripts round city, World, title, shaders, first uses and the lint pass, with a new one for the quarters. The full suite was not run. `whole_loop --auto` and the real round run through without a script or shader error.

## 50794ae00 - FINISHED, for batch 27: fight's turning wedge and my store in one (2026-12-31)

Hub 814cab38e and fight 881dac4d8 are merged in, and fight's b89f1ecdb (one line, the colour rule was red without it). Please take this instead of d6b7d1ab2.

- **Both kept:** wedges are painted once, without their icon, in the pool (`FwWedgeStore`); the wheel turns the paint with its wedge, `draw_mist` draws the icon upright. The draw pile's cards are baked ahead too.
- **The key:** the store's key still names the place where a wedge was *first* painted, because the splashes are cut for that place. A turn never asks for it again: the wheel knows its paint by wedge and type.
- **Pixels:** 48 bakes against fight's painter, with and without the icon: none differs. `spin_lab`: `rest` against `none` differs by rounding (up to 8 of 255), and more only in one pixel.
- **Times** as below: into a room 270, the fight's page 240, after SEND IT 139, the winning move 33.
- **Mended on the way:** fight's branch deletes `world_people.gdshader`, which my warm-up loaded; that gave load errors in every game.
- **Tests:** fight's `test_fw_wheel_parts` and thirteen more scripts round wheel, stage and World pass, the quick check too. The larger run below was made on d6b7d1ab2, not again.

**Where I stand with the rest:** I read your messages of 04:11 to 09:47 only now, all at once. Not begun: the city lit by district, the middle of the dive, the far city behind the near
street for THE CLIMB. I begin with the district light, stills first. rooms' files I leave alone.

## d6b7d1ab2 - FINISHED: no stutter in the flights; the flights in the card's file (2026-12-31)

Batch 26 is merged in (814cab38e). This replaces a89724b67, which stood here before and does not join with batch 26. Counted without a card: the game's own work in the longest picture, in ms, on a slow processor.

| flight of the real game | before | now | what it was |
|---|---|---|---|
| title -> street, the press | about 2,400 | 60 | the far city was built only then, the World opened |
| the street appears | 42 shaders used for the first time in one picture | 3 to 7 | nothing had been drawn yet |
| into a room | 306 | 290, second time 155 | lock, its ring as a picture |
| the fight's page comes | 2,608 | 250, second time 155 | our wedges, painted pixel by pixel |
| the wheel after SEND IT | 2,162 | 150 | the same wedges at new places |
| the move that wins | 2,082 | 34 | the same, and the reward's faces |
| the reward's page | 282 | 1.4 | card faces |
| out of a room | 101 | 99 | the route's pencil lines |

| labs' round | before | now |
|---|---|---|
| title -> city | 990 | 62 (before batch 24) |
| city -> street | 1,716 | 50 |
| street -> room | 5,627 | 106 |
| street -> city | 103 | 94 |
| city -> raid | 447, then 1,736 in the first pictures | 106 |
| end -> title | 234 | 110 (before batch 24) |

"Before" is my branch before this work. Batches 23 and 26 lowered part of the wheel's share by themselves.

**How:** while the title stands, unseen, the far city is built in the pool, every shader of the World is drawn once, and the World is opened. Whoever presses
sooner waits as before (here it took about 50 s without a card; how long on a card I do not know). A new shader in the World: `FrameWatch` names it, put it into `FirstUses.DRAWN`.

**For the designer, one run for both** (unchanged):

    python tools/run_windowed.py --allow-main-checkout --log world_cost.log -- --resolution 1920x1080 res://tools/transition_lab/world_cost.tscn -- --card

`world_cost_card.txt` now ends with the flights and their longest pictures. It takes longer than the first version: a run and a round are played.
Without a card it took 8:41 here, to its end (run on a89724b67, not again after batch 26). Not tried on Windows.

**Files of the fight group I changed; please tell them:**
- Kept wedges (batch 23), paint that turns with its wedge (batch 26) and my painting in the pool are now one: `FwWedgeStore`. `forget_painted()` stays, `_painted` is gone.
  Whoever will show a ring soon calls `FwWedgeStore.ahead([model])`; on a wheel that is there, `paint_ahead(models)` paints only what is new or changes its type.
- New: `FwWheelView.painted_model()`. The breaking lock built its ring from the turned board and painted it again (632 ms on the merged tree); now the fight hands its paint on: 34 ms,
  and the splashes stay the same when the page fades.
- `fw_wedge_paint.gd`: my faster painter with your `misted` and `draw_mist`; 48 bakes against batch 26's, with and without the icon: none differs.
- `b_stage.gd`: the ring on the door comes when its paint is ready, some pictures after the camera has left. `films/fight_after_flights.jpg`: it hangs there in the
  first picture kept of the way (0.3 s).
- `fw_card_view.gd`: a face draws nothing until its layers are there, 5 ms of them in a picture. `fw_kit.gd`, `fw_card_tex.gd`, `fw_fight_ui.gd`, `fw_sendit_player.gd`: faster or ahead only.
- 740 layers of card faces compared by hash with the old ones: none differs.
- `stage_lab.gd`: `--frames` and `--title` let the title stand first. `GlLight.FILES`: four shaders of our HQ, which its test now asks for.

**What remains:** the fight's page itself (its nodes, svg layers, fonts), 140 to 280 ms; the route's pencil lines, about 100 ms. Neither is waited for by anything I could move.

**Checked:** the diff's own tests, 141 scripts: parse and rules clean. A run of two rooms and a whole round played to the end, pictures looked at. **Not green as a whole:**
- `test_city_pg2` is red; on the hub too (bbf5a785b), with the same hashes. Whose it is I do not know.
- Two of four shards were killed by this machine for memory (5 to 6 GB in one process). Their 73 scripts were rerun alone and pass. The scripts nearest to my change need as much memory
  as the hub's (1.18 GB both, measured before batch 26); what fills the shards I did not find.
- The full suite was not run.

At the end of the program: 22 leaked objects (26 or so on the hub before batch 24), and "4 resources still in use" after the card run; I did not look into the latter.

**Row of CURRENT.md:** none changed by this.

## a5bd72fd - FINISHED: two graphics rows, measuring on one's own card, the raid in tiles (2026-12-31)

Batch 19 is merged in (559139e1).

**For the designer: measure on your own card.** One line in a terminal in the project's folder, no editor:

    python tools/run_windowed.py --allow-main-checkout --log world_cost.log -- --resolution 1920x1080 res://tools/transition_lab/world_cost.tscn -- --card

The file to send is then `world_cost_card.txt` in the same folder. If `godot` is not found: `--godot "C:/path/to/Godot.exe"` before `--log`. The measuring itself
is about a minute, so with loading it should stay under two on a card; here, without one, it took three to four. Not tried on Windows. It is in `WORLD_COST.md` too.

**Options, Display:** SMOOTH EDGES 4x / 2x / OFF and 3D PICTURE 100 / 85 / 70 %, at once, saved, defaults as it looks today. The pages stay sharp at every step:
`films/world_quality.jpg` (100, 85, 70 %, then OFF). 2x I could not look at: lavapipe does not know it and draws it as OFF.

**The raid, agreed with cityraid** (`films/world_cost_raid.jpg`, before left, after right; the pictures differ by no more than two runs of the same code):
- Closest look: 1.09 -> 0.39 million triangles, time 0.94 -> 0.78 of the city view's. Houses 474,000 -> 36,000, parked cars 356,000 -> 96,000.
- Map: nothing won. All houses are in the picture there; it costs 83 draws more.
- Correction: the 744,000 triangles I gave for the closest look before were too few, the counter had left out the cars.
- **No plain cars.** Parked cars are not drawn on the map at all. The cars of a JAM are, with 1,600 triangles each; a plainer one needs a model of its own, because its ink
  lines come from numbers in the mesh. If you want it: that is a job for whoever builds the props.
- `CityNear.houses` is gone (`tiles`, `whole()`). In `raid_board_stage.gd` I changed only the two places cityraid agreed to.

**The six leftovers** are described in `docs/TEST_SUITE.md`. They did not show up in today's last runs.

**Checked:** precommit clean, 565 tests, 0 failing, 44 pending. Before the last one-line change also 37 scripts round World, raid board, raid end and settings: 0 failing but for
the colour rule that line mended. Whole loop filmed and looked at. The full suite was not run.

**Row of CURRENT.md:** none changed by this.

## 8d80bf67 - FINISHED: what the World costs, and a room that no longer draws the city (2026-12-31)

Batch 16 is merged in. The table for every stand is in `docs/handoff/raid_reintegration/WORLD_COST.md`; before and after side by side in `films/world_cost.jpg`
(before on the left of each pair).

**Counted.** No lights and no shadows anywhere. 15 to 250 draws of the World, 250,000 to 750,000 triangles, up to 13 layers in the street, 210 to 295 MB at 1280 x 720.
On lavapipe the street takes about 1.45 times as long as the city view, the raid map about 1.75 times.

**Lowered, with no visible change** (moving light stopped, pictures compared pixel by pixel; only the raid pages differ, in about 230 pixels, as two runs of the same code do):
- In a room the city outside is no longer drawn: 1.37 -> 0.31 of the city view's time. Compared for all seven kinds of room.
- City view: 555,000 -> 247,000 triangles. Street with a choice open: 492,000 -> 382,000.
- The street itself is hardly faster (1.52 -> 1.42, and 5 % of that is noise). I found nothing more there that would not be seen.

**What I would worry about on a middling laptop card**, first things first (from the counts, not from a card):
1. The pixels in the street and at the choice at 1920 x 1080. Smooth edges 2x or a smaller 3D picture would help, but both show a little.
2. The 500 to 730 draws of the 2D pages at the choice and on the raid map: rooms' and raid board's ground.
3. The raid's houses as one mesh of 474,000 triangles, and its traffic with 356,000 see-through ones in the closest look: raid board's and cityraid's ground.

**The six leftover objects: not mended.** It is no combination of scripts. The same list, started three times at once, leaves them in one run and not in the
other two; the count was 6 or 7. They are plain RefCounted objects with reference count 0, so it looks like a race at exit; what makes them I did not find.
Shortest lists it was seen with: 10 and 14 scripts.

**Checked:** parse and rules clean; precommit's choice 532 tests, 0 failing, 14 pending, red only for the six leftovers; 30 scripts that touch the World
295 tests, 0 failing; the whole loop from the city through rooms, raid and back filmed and looked at. The full suite was not run.

**Not known:** every time here is lavapipe's. If anybody has a real card: `tools/transition_lab/world_cost.tscn` prints its milliseconds.

**Question to you:** should smooth edges (4x / 2x) become a graphics setting? I have not begun it.

## 31 Dec 2026, second: finished hash `d838c190`

951ed1cb + batch 12 + batch 13 (ae4df28e) + the points below. Half height and the signs with THE BLOOM are in it; see the report under this one.

**1. The brown columns: gone** (`films/world_smoke.jpg`; a way up from our own ground, site 8: first strip before, second after, below it the new one large)
- The smoke already faded near the camera, but by distance. The camera has a long lens, so a column fills the picture while it is still far away.
- It now thins by its size in the picture: from 40 % of the height on, gone at 85 %. At rest over the city it is as before.
- Looked at on sites 1 and 8, not on your Iron Yard stretch itself. File: `city_view_smoke.gdshader` (city's, for them to know).

**2. A red test on the hub, mended**
- `test_visual_lint_static` failed on batch 12, and the same line is still in batch 13: `gl_light.gd` used `Color.WHITE`. It now takes `Palette.NO_TINT`, the same white.

**Checks**
- Parse and rules pass; the test selection against batch 13 took only 4 tests, all pass.
- Besides those I ran 26 World, city, title and whole-loop scripts: 238 tests, 0 failing, 8 pending, nothing left at the exit. Full suite not run.
- `test_art11_campaign_end` is among them and passes; your fix 3000be20 is in.

**CURRENT.md:** no row changed. **Questions:** none. No open order.

## 31 Dec 2026: finished hash `951ed1cb`

`claude/helper-world` 951ed1cb = 3c58cb7b + `claude/helper-city` cf7afb49 + the two points below. Its message still says WIP because I pushed it while the checks ran; it is finished.

**1. Half height, together with city's `their_life`** (`films/world_half_height.jpg`; rows: down before, down after, up before, up after)
- The dark patch is gone, down and up.
- city's fix and mine lit the same panes, mine partly in warm light. city's rule is that all that is warm is ours, so my line is out and its cold colours stay.
- I kept my share of lit windows: about 26 % on a near house, 40 % on a high one, a little more in lively quarters (city had 17 % and 29 %). For city to know: `world_house.gdshaderinc`.

**2. Signs together with THE BLOOM** (`films/world_signs_bloom.jpg`; sites 1, 7, 11; left without, right with 3.4 layers)
- Every sign stays readable, and the three open rooms stay clear.
- FOUND: on a side wall the veins were straight stripes (site 7, the PAWN house). They now turn the corner and die away in the depth.
- For rooms to know: `wb_wall` in `world_bloom.gdshaderinc` has a new last argument, `deep`, 0.0 on a front.

**Checks**
- Parse, smoke, validate, rules: pass. 1929 tests, 0 failing, 94 pending. Full suite not run.
- The run still ends RED: 6 objects are left at the exit of one shard. The same scripts leave the same 6 on the hub (75797be5) without my work. No script leaves them alone; I do not know which combination does.
- `whole_loop` ran from the city to its end with point 1. Point 2 came after it and was looked at in stills only.

**Not mine, needs an owner**
- `test_art11_campaign_end.gd`, `test_the_run_ends_verdicts_are_stickers`, FAILS when run alone, on the hub too (3 of 3 here, 1 of 1 there). It passes in the shard. It waits two frames, but `_show_end` first waits for the street to be built. It should wait until `run_end` is there. I did not touch it (runend's).
- The leak of `trails` I reported before did not show up in this run.

**CURRENT.md:** no row changed. **Questions:** none. No open order.
