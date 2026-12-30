# One city for all views: the holder and the hand-over
The hardest joint of F2 and F6, and the holder that "doors" asked for. Design by group "cityraid"; **the holder is built** (`scripts/ui/city_meshes/`, tests `test_city_meshes.gd`); the hand-over is `WorldRaid` in the one world, seen in `tools/transition_lab/cityraid_joined` on the holder's meshes and waits for the raid board's files.

## 1. What it costs, measured
`tools/transition_lab/city_mesh_probe.tscn`, headless on the filming machine (4 cores, often shared with other work, so times are high rather than low). Memory = vertex and index data.

| Case | Vertices | Build | Memory |
|---|---|---|---|
| City view before the new look | 6 020 000 | 11.8 s | 350 MB |
| Raid today, raid 1 / last raid | 1 820 000 / 1 310 000 | 3.4 / 2.1 s | 105 / 74 MB |
| Every street and roof of the city in raid detail | 8 000 000 | 23.4 s | 450 MB |
| Every raid house of the city, plain (first draft's far level) | 1 200 000 | 2.7 s | 71 MB |
| **FAR: masses, soil, streets, all of the city** | **436 000** | **1.2 s** | **26.5 MB** |
| **NEAR: the raid's quarter in whole blocks, with ground, streets, plan, roads (two raids)** | **794 000 / 1 555 000** | **1.7 / 2.5 s** | **44 / 89 MB** |
| **SPOT: near houses, the blocks within 350 m of one place** | **32 000** | **0.1 s** | **1.8 MB** |

FAR, NEAR and SPOT are timed from the call to the signal, on worker threads (`--case=holder`): FAR 0.9 to 1.1 s with its block map; the longest frame meanwhile was 20 ms, mostly under 11.

**Not measured:** upload to a graphics card, and anything on a player's machine.

## 2. Two builds, not one
| Build | Is | Used for |
|---|---|---|
| **FAR** | Masses: a block cut into a few boxes, high ones drawn higher and thinner | City view, title, the haze, the raid **beyond its quarter** |
| **NEAR** | The raid's houses: true outlines, roofs, awnings, shops | The raid's quarter; a spot round one place |

**Rule by distance:** FAR down to 3.5 m a pixel (the raid's own pose; tried only dimmed, at its edges), NEAR for all that is closer. **By tilt:** none of its own; the raid's pose is where both meet.

They share blocks, streets and river to the metre. They do not share houses: in the raid of `raid_works` 984 masses stand for 1950 houses, half of them under 39 m and 50 m, the highest 243 m and 170 m. Changed in one frame, that is a pop.

## 3. The hand-over
In F2 the raid's light runs outwards from the site. **A block changes when that front passes its middle:** its mass sinks into the ground while its houses rise out of it. The higher one is seen, so a block is never empty; its light changes at the same moment, so the eye reads "the light has come here".

| In the lab | Value |
|---|---|
| Blocks in that raid's quarter | 72 of 576 |
| They change | from 0.27 to 0.53 s of the tilt |
| One block takes | 4 frames of 1/60 s or more |
| At once | at most 47 |
| Beyond the quarter | masses stay, at 0.3 of their light |

F6 runs it backwards. Both builds stand in **one world, one camera**. No fade, no second picture, no doubled edges. Cost: one small map (520 x 520, each texel holds its block's middle) and three lines in the vertex shaders.

**Seen frame by frame in the films (24 and 20 a second):** no hole, no doubled house, nothing torn through the middle of a house.

**Great blocks.** The city lists a pyramid's steps as houses of one height, and real streets run through it. In NEAR it is the masses' pyramid cut by those streets (`CityGreatBlock`). All blocks under it count as one, so it changes whole. A block in which no near house finds room keeps its masses.

**F6's streets.** The blueprint fades in 0.4 s into streets like all others; the raid's roads, black from this high, are left out. No black grid. Barricades and cars sink in 0.3 s.

**If NEAR is not ready** the tilt runs all the same, over masses; the front waits at the site.

## 4. The holder
One object for the whole session, `CityMeshes`, not a scene. Scenes borrow; nobody else builds.

| It keeps | From | Until |
|---|---|---|
| FAR and the block map | Game start, on a thread, 1.1 s | Quit |
| One NEAR quarter | The start of a run that crosses a raid line (the rules know the next raid); with F1 if there was no run | The end of F6 |
| One SPOT | A site is picked (B1) | The dive has landed |

- **No file, neither shipped nor saved.** At 1.1 s beside a running game the masses need none. 
- **Calls:** `CityMeshes.of_session()`, `open(path, look)`, `borrow_far()`; `prepare_near(id, model)`, `borrow_near(id)`, `drop_near(id)`; the same three for `spot`, with the place in metres.
- `far_ready`, `near_ready(raid)`: a signal each; "doors" waits for them with its haze. Borrowed too early, the caller waits.
- Meshes carry no owner, power or Heat: those are uniforms of whoever draws. So no change of ground makes a new mesh.
- **Most at one time:** FAR + larger NEAR = 2.0 million vertices, 115 MB.

| Who | Borrows |
|---|---|
| Title (A4), returns | FAR |
| City view, B1, B2, E1 | FAR |
| Dive (B3) | FAR, then SPOT; they change inside the haze |
| F2, raid, F6 | FAR + NEAR |

## 5. What has to change in the raid board's files
After the word "joined", in this order.
| # | File | Change |
|---|---|---|
| 1 | `raid_board_mesher.gd` | Nothing must change. Better: a public way to ask which houses it built (the holder reads `_whose`) |
| 2 | `raid_building` and the flat shaders | The hand-over's lines and the block map, as in `city_raid_hand.gdshaderinc` |
| 3 | `raid_board_stage.gd` | `show_raid` borrows; FAR stands in its world; one public call that takes a camera |

And in the city view's: its three nodes can stand in another stage's world.

## 6. Rejected
| Idea | Why |
|---|---|
| One set of triangles for all | Masses are mush in the street, houses are noise at 7 m a pixel |
| Raid houses everywhere | 450 MB, 23 s |
| Cross-fade | Doubled edges on every house for a second |
| Change under a cover | Then it is another place, and F2 loses its meaning |
| Change at REST, before the tilt | Seen at once: nothing else moves |

## 7. Tests
Every block is drawn by exactly one build at front 0 and at front "all"; same city file, same meshes; the thread's result equals the direct one; the holder builds each thing once however often it is asked; what is dropped is freed. *Still to come, with the shaders:* front 0 and front "all" as pictures.
