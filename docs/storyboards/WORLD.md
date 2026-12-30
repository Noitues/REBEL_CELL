# One city, never left
Design by group "world", stage 1. The proof runs in `tools/transition_lab/world_lab.tscn`; films `world_down.mp4` and `world_up.mp4` on branch `claude/helper-world-films`; sheet `plates/world_street_sheet.jpg`. Stage 2 has begun: `World` is built and tested; the city view can run on it (`CityView.new(world)`). The real city view goes down into the street and back on it (`world_lab.tscn -- --edge=jack`). The game's campaign does not run on it yet.

## 1. The answer first
**The street of a run can stand on the real city.** The film goes from the picked city view (about 5 km wide) to the fronts of TAR HARBOR's own avenue (126 m wide) in 6.4 s, in one take: one world, one camera, no picture laid over another. The way up is the same frames backwards.

- **The street is real.** The avenue runs 47 m from the site, 826 m long, and turns 2 to 4 degrees. Its houses stand 15 to 17 m from its middle.
- **The fronts are StreetR2's own.** The plate's rules (`StreetR2Rules.plan_pass`) dress the true footprints and heights: kits, signs, shops, pipes, lamps, crowns. Each front is a skin 1.8 m before the house's wall; the house stays.
- **The scale fits by itself.** 1 unit of the street rules = 5.8 m of city. A floor of the rules is then 11 m, which is also a floor of the raid's houses.
- **The light is new.** Today's street is lit by lamps, fog and a chain of picture effects; the city is not. The skins use the city's hard tones, so street and city are one picture. That is why it can be one take.

## 2. Every place as it is today
| Place | Geometry | Light | Scale, origin | Build |
|---|---|---|---|---|
| Title | A still of the generated city (`CityBakeCache`), blurred | Baked | Lots | A bake once per look |
| City view (new, not in the game yet) | FAR masses of the browser city | Unshaded, by district | 1 m = 0.1, city's own origin | 1.2 s on a thread, 26.5 MB |
| HQ and City Grid in the game | `CityView3D`, the generated city | Lamps, fog, post chain | Lots, district centre | Not measured alone |
| Street of a run | The same `CityView3D`, a "section" cut out of it | As above | BU, 1 = 5.8 m by the finding above | About 82 s here until the first picture, 2.3 s a frame |
| Room | Boxes behind the street's fronts (`StreetRoomKit`) | Vertex colours | BU | With the street |
| Fight | 2D, on a drawn close-up (`CombatBackdrop`) | Drawn | Screen | - |
| Raid (on `World`, not in the game yet) | NEAR houses of the browser city | Unshaded | As the city view | 1.7 to 2.5 s, 44 to 89 MB |
| Their HQ | `HqCompoundStage` in `CityView3D` | Lamps, own materials | BU, own place in the generated city | Not measured alone |

**What clashes:** two cities (generated and real), two kinds of light (lamps and post, or unshaded), two units. City view and raid already agree in all three. So everything moves to theirs: **browser city, unshaded, 1 m = 0.1, y up.**

## 3. The four levels, and how each hands over in sight
The width of the picture alone decides; no clock. So every height can be stood still in, turned round in, and filmed twice the same.

| Metres across | What stands there | How it changes |
|---|---|---|
| Over 4300 | FAR masses | - |
| 4300 to 1500 | NEAR houses round the street | A light front runs from the site. Each block's mass sinks while its houses rise (cityraid's pattern). The houses wear the mass's own light at first: same dark, same pale lines, same lit streets |
| 1700 to 700 | The same houses | Brick, frames and shops come through the light from above |
| 2300 to 750 | The near side | **The city bows out of the line of sight:** a house between the eye and the far fronts goes down as far as it hides their foot, whole, as on a lift. It comes up again on the way out |
| 1000 to 260 | Fronts, signs, wet road | A line of light runs both ways along the street from the site and climbs each front; behind it the skin is on. The road turns wet under the same line |
| Under 60 | Room | Through its window. Group "rooms" owns this; the lab only shows lit bays |

**The bow replaces today's section cut.** It is a few lines in the vertex shaders and works for any street, camera or raid.

**The wet road** mirrors truly: fronts and signs are drawn once more upside down under the ground, and the road reads them back, long and broken by puddles.

**One jerk found on the way:** `CameraPath.LEAST_LENS` (3 degrees) is seen when the slant opens into depth. The lab starts at 0.1 degrees with a frustum camera; then no frame jumps (measured from frame to frame, the sharpest change is 1.08 times its neighbours'). SHARED.md should take that over.

## 4. What does not fit
1. **Low houses.** A lane needs one floor of 11 m above the shop. Half of the city's houses are under 45 m and hold one or two rooms above each other, not three. At TAR HARBOR three of the eight steps hold three, five hold two. Default: the run's street gets its three lanes by choosing high houses; where there are none, the front houses of that street are raised once in the city's data, for every view.
2. **Length.** Eight steps with a house each need 320 to 450 m. TAR HARBOR gives that; its row has a cross street in the middle, so two steps lie further apart. That reads well.
3. **Four weak sites:** OLD CRANE YARD, CHROME GARAGE, NORTH MAST and PLUM MARKET have few houses or crooked streets near them. Default: their run takes the next good street, up to 160 m away.
4. **Bends.** A bend up to 5 degrees is taken by placing every house by itself. The wet road and the bow still use one straight line; a crooked street needs a course of several.
5. **Solace's HQ.** The helix's plinth is 70 units across, 400 m at the street's scale. At SOLACE's site the largest houses are 130 m; there is no free ground of that size. Either it is drawn at half that scale, or the blocks round it are cleared once in the city's data. Default: clear them. Group "doors" already looks at the Core on this very spot, 420 m high, from the title on; so its ground belongs in the city's data before their takes move into the game.
6. **The fight** has no place yet: it belongs into the room, with the room's back wall behind the ring. For groups "fight" and "rooms".

**What stage 2 did about it**
- 1, 2, 3: every site has a street with eight steps and three lanes; a wide house may hold two steps. BOLT STATION and IRON YARD have the thinnest rows.
- 5: half scale, see section 5.
- **Light:** walls are dark brick, concrete, steel or Solace's teal. Lamps, shops and signs lay soft pools of their colour on them (`WorldStreetLight`). Few signs are loud. Rooms are darker than signs until chosen.
- **Foreground:** wet road out to 400 m, parked cars with their lights. Steam rises from the ground and takes the colour of the wall behind it.
- Rooms and signs stand further out than any relief, so nothing covers them.

**Still open:** bends (4); the sea ends in a soft line at the horizon.

## 5. `World` (built: `scripts/ui/world/world.gd`)
One node, made once, under every screen. It never leaves the tree. **It is drawn only while a screen has borrowed it**, so what has not moved yet costs nothing.

```gdscript
var world := World.of_session()
world.lend(self)                             # drawn as long as this screen is in the tree
world.open(city_json, district_map, from, to, size)   # the first one builds, the next ones find it
world.set_places(model)                      # as CityViewGround; World IS a CityViewGround
world.keep_home(world.at(CityViewModel.HOME))         # near houses round our HQ, for good
world.prepare_street(site, art_seed)         # when a place is PICKED, not when JACK IN is pressed
world.descend(world.street_pose(40.0))       # down; waits high up if the street is late; returns a CameraRun
world.ascend(pose, 2.2)                      # up again (3 s when no time is given); then drop_street()
world.on_slant(view.stage.rest(model))       # a stand of the city view as a pose
world.set_dark(0.8)                          # the lights of the street go out
world.go(CameraPath.new(world.shown()).to(pose, 1.2)) # every other move
world.add_place(node_3d)                     # your own things in the world
world.pixel(metres, height)                  # where a point is on the screen, for marks and words
```

**The rules of living in it**
- **Units:** 1 m = 0.1, x east, z south, y up. In the street 1 unit of the kit (BU) = 5.8 m = 0.58.
- **Low eye:** `low_eye` (0 from above, 1 low) redraws far houses and roads with windows, shops, wet asphalt and cars (`shaders/world/world_low.gdshaderinc`), and Solace's quarter round the Core. It goes over by the pitch, so nothing switches.
- **No lamps, no fog, no picture effect.** What you add must shine by itself (unshaded). `shaders/world/world_street.gdshaderinc` has the haze.
- **Poses are `WorldPose`**, never plain `CityPose`: it opens the slant into depth without a jerk.
- **One camera.** Start every path from `world.shown()`. Nobody else moves it.
- **No level is switched by hand.** Houses, fronts, bow, wet road and haze follow from the pose.
- **Screens are Controls over it**, with no background of their own. They call `lend` and nothing else is needed when they go.
- **Rooms:** `world.street.fronts.rooms["r<step>_<lane>"]` is the bay; `fronts.choose(id, share)` lights it. Unchosen rooms are darker than the signs.
- **City view and street:** `CityRunWay.new(view, world, seed_of)` joins them. It prepares the street when a place is picked (`run_of`: kinds and stretch of that run), `down(site)` goes in (`arrived`), `up(to, seconds)` comes back (`returned`). The view's signs go and come with the width of the picture.
- **One front, one sign:** `world.street.front_of(room)` gives corners and height, `set_front_light(room, dark, ours)` darkens it and lets our light climb it in four steps, `signs_with("SOLACE", room)` finds the corporation's boards, `keep_sign(id, 0)` leaves one lit in the dark.
- **A room you can enter:** `WorldRoom.behind(...)` builds the hall and `open_in(world)` cuts its hole (`World.open_bay`: the window, then the wider hall; one at a time). `prepare_street(site, seed, kinds, stretch)` takes what the run has where, and which of the place's three streets (0 to 2, for sites of the campaign that share a place): `{"r2_1": {"kind": "router", "elite": true}}`; where it has nothing the front stays whole.
- **A raid:** `CityMeshes.prepare_near(id, model)` early, `board.open(model, 0, false, seen, near)`, then `world.open_raid(board.stage, near)` gives a `WorldRaid`: `front(site, metres)` is its light front (0 none, 9000 all),
  `things(share)` what stands in the streets, `plan(left)` the blueprint, `leave()`. The board goes on as ever: its stage's camera is followed, also down into the street. City to board is `RaidToPosts`, back is `RaidOver`. A `RaidBoardOpening` told `from_city` goes on where `RaidToPosts` ends. A board that is freed takes its raid with it.
- **HOME:** the near houses round it go back to masses from outside in as the eye rises (`home_eye`).
- **Their HQ** is `world.core`, a `GenomeCore`: 200 m wide, about 720 m high; `set_tower(bars, gate)` lights its five parts, `core.set_levels([...])` lets a power run or flare.
- **It never** saves, loads or changes state (rule 4 of CLAUDE.md).

**The layer over the city** (`content/config/world_city_layer.tres`, made by `tools/world/make_city_layer.gd`): which street each site uses (the rules' own numbers), which two more its other sites use (`others`), 368 front houses raised, 37 houses gone under the Core. The browser's file is not changed: streets, crossings, blocks, sites and house numbers stay as they are (tested). `CityMeshes` lays it on, so every view sees the same city.

**Solace's ground, checked:** 400 m would take 12 streets away, one of them a main road. At 200 m the Core stands on the crossing where its own four side streets meet and covers their last 100 m, in the picture only. No recorded raid comes nearer than 308 m.

**Moving over, one at a time, the game whole after each step:**
1. `World` with FAR behind the city view. City view and title use it; their own stages go.
2. City to street and back. The run's screens draw over `World`; `CityView3D` stays for what has not moved.
3. Street to room, and the fight in the room.
4. Raid: NEAR and the raid board's own nodes in the same world.
5. Their HQ.
6. HQ pages as papers over our own block. `CityView3D`, the section, the bakes and the post chain go.

`change_scene` stays inside `RunManager` until step 6 as the switch of layers; from step 2 on no player sees it.

**The whole game once round in one World:** `tools/transition_lab/whole_loop.tscn` (by hand, or `--auto` for a film): title, city, street, two rooms, city, raid, city, every page the real one, no loading screen and no cut. What the game itself still does otherwise, joint by joint:

| Joint | In the game today |
|---|---|
| Title to city | the title stands in the World; then `RunManager.change_scene` to `hq_scene.gd`, which draws its own city (`CyberdeckBackground`, `WireframeBackground`) and does not use `CityView` |
| City to street | another scene change, to `netrun_scene.gd`; its street is in the World only when `street_route.tres` has `world.on` (off), else `RouteRig` builds a `CityView3D`; `hq_run_view.gd` builds one too |
| Street to room to fight | `WorldRouteView` is ready behind the same switch; `combat_backdrop.gd` and `combat_scene.gd` still build their own city |
| Street to city | scene change back to `hq_scene.gd` |
| City to raid and back | the raid in the game is not `RaidBoardView` yet; `RaidAtHandCity`, `RaidToPosts` and `RaidOver` run in the labs only |

**Of `Fx.cross`** the carried things stay (photos and coins that fly), and so do the gate for presses and the reduced path. COLLAPSE, HAZE and every other cover go, each with the step that replaces it.

## 6. Budget
| Measured here | Value |
|---|---|
| Choosing the street, unrolling it | 5 ms |
| NEAR houses round 420 m of street | 0.5 s, can run on a thread |
| Fronts, signs, props | In pieces, 6 ms of a frame; the rules on a thread. Longest single piece 12 to 25 ms here (was 3.7 s) |
| Drawn in the street | 186 calls, 294 000 triangles |
| Graphics memory, all together at 1280 x 720 | 249 MB |
| A frame in software here | About 0.35 s; the street of today 2.3 s |

**On a real card** one command measures all of it, eight stands from the title to the street (from the repository's folder; a small window opens in the background for about a minute):

`python tools/run_windowed.py --allow-main-checkout --log world_measure.log -- res://tools/transition_lab/world_lab.tscn -- --measure`

The lines that start with `MEASURED` in `world_measure.log` are the answer. In software here it only shows that it runs.

## 7. Decided (orchestrator, 2026-12-30)
1. Front houses are raised and Solace's ground cleared in a layer of our own over the city, never in the browser's files.
2. 6.4 s down the first time, 3 s from then on; a press jumps to the end.
3. The bow goes to all groups. The plate wins on light.
