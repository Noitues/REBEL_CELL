# One city, never left
Design by group "world", stage 1. The proof runs in `tools/transition_lab/world_lab.tscn`; films `world_down.mp4` and `world_up.mp4` on branch `claude/helper-world-films`; sheet `plates/world_street_sheet.jpg`. Nothing of the game itself is changed yet.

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
| Raid (new, not in the game yet) | NEAR houses of the browser city | Unshaded | As the city view | 1.7 to 2.5 s, 44 to 89 MB |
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

**Seen in the lab, to be mended in stage 2**
- Beside the plate the fronts stand squarer to the eye and are lit more evenly; the plate has taller slabs, soft pools of light on the walls and more dark between them.
- At HERON HARBOR and RAVEN MAST (same code, other streets) some rooms are covered by fronts that stand out further, and two signs are cut by the house next door. The rules know today's rooms; they must be told these.
- HERON HARBOR's front row ends after six houses; the run needs the other side of the street or the houses behind.
- Seen as a whole run (400 m), the ground where the near houses stood is bare paving. It needs something on it.

## 5. `World`
One node, made once, before the title. It never leaves the tree.

- **Holds** the 3D world, the one camera, `CityMeshes`, and what is built: FAR, NEAR, one street.
- **Is told** where to look: `World.go(path)`. Every height, light front and bow follows from the pose.
- **Is asked** for a street: `World.prepare_street(site, seed)` when a place is picked, not when JACK IN is pressed.
- **If the street is not ready,** the descent waits at about 1700 m, turning slowly over the lit quarter. It never hides anything.
- **Its first users** after city to street are the takes of group "doors" (`transitions/doors_takes.md`: TITLE, OVER, CORE, REST). Their finding that a narrow lens puts the eye behind the sky does not arise here: the sky is the picture's background colour, not a thing in the world. Their painted sea at the city's edge has to become part of FAR.
- **Never** saves, loads or changes state (rule 4 of CLAUDE.md).
- **Layers:** title, city, run, fight, raid and HQ are Controls over it: words, papers, photos, input. A layer comes and goes; the place behind goes on. Pause, HQ and crew stickers are one layer above all, everywhere but in the title.

**Moving over, one at a time, the game whole after each step:**
1. `World` with FAR behind the city view. City view and title use it; their own stages go.
2. City to street and back. The run's screens draw over `World`; `CityView3D` stays for what has not moved.
3. Street to room, and the fight in the room.
4. Raid: NEAR and the raid board's own nodes in the same world.
5. Their HQ.
6. HQ pages as papers over our own block. `CityView3D`, the section, the bakes and the post chain go.

`change_scene` stays inside `RunManager` until step 6 as the switch of layers; from step 2 on no player sees it.

**Of `Fx.cross`** the carried things stay (photos and coins that fly), and so do the gate for presses and the reduced path. COLLAPSE, HAZE and every other cover go, each with the step that replaces it.

## 6. Budget
| Measured here | Value |
|---|---|
| Choosing the street, unrolling it | 5 ms |
| NEAR houses round 420 m of street | 0.5 s, can run on a thread |
| Fronts, signs, props of 26 houses | 3.4 to 4.6 s, today in one piece on the main thread |
| Drawn in the street | 186 calls, 294 000 triangles |
| Graphics memory, all together at 1280 x 720 | 249 MB |
| A frame in software here | About 0.35 s; the street of today 2.3 s |

**The fronts must be split:** geometry on a thread, sign pictures one per frame. The rules' result does not depend on when it is built.

**Not measurable here:** frame time and upload on a real card. By its counts the scene is light for a mid-range card at 1080p; the costly parts are the shader of the raid's houses, which fills the picture, and the road's nine reads. Needs one run on a real machine in stage 2.

## 7. Open questions, with what I take if nobody answers
1. May front houses be raised and Solace's ground be cleared in the city's data, once for all views? **Yes.**
2. May the way down take 6.4 s the first time at a place, and half of that later? **Yes; a press jumps to its end.**
3. `CityMeshes` is still on group cityraid's branch; this branch has it merged in. Who brings it to the main line? **Cityraid.**
