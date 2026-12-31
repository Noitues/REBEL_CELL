# World: reports (newest first)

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
