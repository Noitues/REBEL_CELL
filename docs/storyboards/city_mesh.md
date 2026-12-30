# One city for both views
The hardest joint of F2 and F6: the slant (city view) and the raid's view from above must stand on the same houses. Design by group "cityraid"; measured, tried in `tools/transition_lab/cityraid_lab`, **not built into the game**.

## 1. What it costs, measured
`tools/transition_lab/city_mesh_probe.tscn`, 22 497 houses, headless on the filming machine (4 cores, up to three probes at once, so times are high rather than low). Memory = vertex and index data.

| Case | Vertices | Build | Memory |
|---|---|---|---|
| City view today (detail in a 7.3 x 5.2 km box) | 6 020 000 | 11.8 s | 350 MB |
| Raid today, raid 1 / last raid | 1 820 000 / 1 310 000 | 3.4 / 2.1 s | 105 / 74 MB |
| Every street and roof of the city in raid detail | 8 000 000 | 23.4 s | 450 MB |
| **Far city:** every house plain (walls, roof, roof edge) | **1 200 000** | **2.7 s** | **71 MB** |
| **Quarter:** the raid's box + 350 m in detail, with roads and plan (three raids) | **830 000 to 1 670 000** | **1.9 to 2.4 s** | **47 to 95 MB** |
| The far city's houses read back from a finished file (77 MB) | | 0.05 s | |
| The quarter's houses built on a worker thread | 708 000 | 1.3 s, longest frame meanwhile 7 ms | |

The last two ran headless with a warm disk cache: **upload to a graphics card is not in them**, and nothing here was timed on a player's machine.

## 2. The design: a far city, and one quarter in detail
1. **Far city.** Built once, on a thread at the first launch, kept as a file under `user://` (named after a hash of `city.json`, look and mesher), held by one object for the whole session. Title, city view, raid and dive all borrow it. This is the holder that group "doors" asks for: **yes from here.**
2. **Quarter.** The rules know the next raid before the run. So it is built on a thread when a run that crosses a raid line starts; the run is its loading time. Without a run (rescue, opened save) it starts with F1, which lasts 3 s. Freed at the end of F6.
3. **Both stand in one world,** drawn by one camera. The raid's stage adds its things (plan, roads, props, units) to it and takes nothing away.

**The exchange.** Detailed houses are cut back from the raid's streets and have lots filled between them, so they are not the plain ones with more on top. Changed at REST in one frame, 17 to 40 % of the pixels over the busy part of the quarter jump by more than 16 of 255 (elsewhere under 2 %): **a visible pop.** So each house changes when F2's light front passes it: its light changes at that moment anyway. In the vertex shader, no second mesh: a plain house of the quarter shrinks to nothing once the front has passed its middle, a detailed one stands only from then on. F6 runs the front back.

**One material.** The lab draws both looks in two viewports and tears one away. In the game there is one house shader: the raid's, plus the city view's power map (`ground_state`, `district_map`). That is also what the ruling on the city's look asks for (the raid's night city instead of a green carpet).

## 3. What has to change in the raid board's files
After the word "joined", by whoever is told to; small, in this order.
| # | File | Change |
|---|---|---|
| 1 | `raid_board_mesher.gd` | A house belongs to the quarter by its **middle** (the shader knows that), not by its first corner; otherwise houses on the border are doubled or missing |
| 2 | `raid_board_mesher.gd`, `raid_building`, `raid_ground` | Whose ground a house stands on comes from the district map, not from vertex colour and `CUSTOM0`: the far city outlives every change of owner |
| 3 | `raid_building.gdshader` and the four flat ones | `front` (x, z, metres) and the quarter's box |
| 4 | `raid_board_stage.gd` | `show_raid` borrows the far city and the finished quarter; one public call that takes a camera |

## 4. Peak load
F2 and the raid: 1.2 + 1.67 = 2.9 million vertices at worst, today 6.0 (city) and 1.8 (raid). If that is too much for the raid, the far city is cut into 16 pieces, so that the camera skips those it does not see: about a quarter of it lies in the raid's picture, so near 2.0 million. *That figure is an estimate.* To be measured on a real card first.

## 5. Rejected
| Idea | Why |
|---|---|
| Full detail everywhere | 450 MB, 23 s |
| The raid's mesh, only wider | Built anew for every raid, and gone in the city |
| Cross-fade of two pictures | Doubled edges on every house for a second; fades are not our language |
| Change under a cover (haze, paper) | Then it is another place, and F2 loses its meaning |

## 6. Tests to come
Every house is in exactly one part of the union (quarter + far city outside it); the exchange at front 0 and front "all" gives the plain and the detailed city exactly; same city file, same meshes; a missing or old file is built anew; the thread's result equals the direct one.
