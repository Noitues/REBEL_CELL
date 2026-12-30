# Camera poses of the city view
For every edge that starts or ends in the city: the dive (B3, H1), the raid's tilt (F1, F2, F7), every return (E1, F6), the doors (A3, A4). In code: `scripts/ui/city_view/city_view_ground.gd` (`rest`, `leaned`, `between`, `stand`); numbers in `content/config/city_view_look.tres`. There a pose is Vector3(city x, city y, metres across) for the middle of the screen.

One pose = **[city point in metres, metres across the screen, the px at 1280x720 that point is on]**. The camera is `CityIsoCamera`: yaw 135, pitch 40, orthographic, distance 2600; 1 m = 0.1 world units, so `ortho` = metres across x 0.1. City x is east, y is south, as in `city.json`.

## REST: nothing picked
A fit, not a fixed number, because our ground grows.
1. Take every site that is ours, was just lost or can be taken, and their HQ (plus 96 px above its foot, for the tower, whose top may stand higher).
2. They must lie inside px rect **x 130 to 1090, y 100 to 670**. The Heat line is above it, the hand lower left, JACK IN lower right.
3. Never closer than **7600 m** across. The middle of the sites' box stands on **px (610, 385)**.
4. It is worked out again only when ground changes hands, and eases there in 0.6 s as part of that news (E2, F6). Picking, hovering and buying never move it.

| State | City point | Metres across |
|---|---|---|
| Campaign start (HQ, 3 sites free) | (-1131, -1399) | 7600 (the floor) |
| Between raids 1 and 2, two or three locked, or just after a raid | (74, -900) | 8798 |
| Late, their HQ open | (-332, -494) | 8798 |

## PICKED: a site chosen
From REST, about the site: **metres across x 0.66**; the site moves **45 % of the way from its px at rest to px (640, 340)**. Yaw and pitch do not change.
Example, PISTON GARAGE at (2743, -1396): 5807 m across, the site on px (803, 444).
Our HQ or our nearest ground stays in the picture: it is a lean, not a dive.
**Exception:** if the run crosses a raid line the camera stays at REST, because both their way in and our site must be seen.

## THEIR HQ: poses with a horizon
In code: `HqPose` (`scripts/ui/hq_edge/hq_pose.gd`), a stand of an eye; `HqPose.far().world_pose()` is the `WorldPose` for `World.show_from` and `World.go`. Read it, never copy it. Metres of the city: x east, y up, z south. Lens = degrees from side to side. The Core stands at (-3141, -950) (`GenomeCore.SITE`). All near stands are in the real street that runs straight at it from the south (street 1426 of the city file, middle x -3152, 25 m wide), and the run at their HQ takes place there (`world_city_layer.tres`, site `CityViewModel.THEIRS`).

| Pose | Eye | Looks at | Lens | Used by |
|---|---|---|---|---|
| **far** | (1000, 1250, 2600) | (-2500, 60, -950) | 55 | end of H3, all of H6, start of H7 |
| over | (-3080, 300, -150) | the Core, 110 up | 66 | H1, on the way down |
| street | (-3149, 6, -492) | the Core, 48 up | 80 | H1: arrival |
| face | the same | the Core, 325 up | 100 | H1, H3: the whole Core over the roofs |
| gate | (-3149, 5, -700) | the Core, 40 up | 80 | end of H1, start of the HQ run |
| last | 24 m behind crown, level | straight on | 64 | start of H3: in the room of the last fight, its door 12 m before the eye |
| back | over the roofs, 100 up | the gate | 72 | H1, on the way from the gate to the first rooms |
| crown | (-3080, 600, -480) | the Core, 640 up | 64 | H3, outside the last room's door |

Two things to know: a near stand names a point 90 m before the eye on its line of sight, because the World lights a street by how wide the picture is at what is looked at; the far one names a point 11 km off, because that thins the haze. The picture itself is the same.

## Moves
| Move | Seconds | Curve |
|---|---|---|
| REST to PICKED | 0.45 | smoothstep, zoom in log scale |
| one PICKED to another | 0.35 | straight across, no trip out |
| PICKED to REST | 0.35 | smoothstep |
A press that chooses something sends the camera on from where it is; any other press ends the move at its end pose. Reduce motion: the end pose at once.

## What each neighbour takes over
- **Dive into a netrun:** starts at PICKED (or REST for a run that crosses a line), at the site's px, never at the screen's middle. A return (E1) after a win ends at **PICKED** on the site, the picture we left with, and E2 draws back to REST; after a loss at **REST**.
- **Raid (F2):** today `RaidBoardStage.arrive()` starts at yaw 135, pitch 40, but round the raid's own middle at 1.5 x its width. It must start at the city's REST city point and width instead, or the city jumps. End pose: the raid's own (`RaidBoardLookData.yaw_deg` 90, `pitch_deg` 58, `_fit`).
- **Raid over (F6):** the same path backwards, to the REST of the NEW ground.
- **Doors (A4), title haze:** come down to REST.

## What never moves
The Heat line (px x 340 to 900, y 22 to 42), the hand (from px 40, 584) and the verb (right edge px 1236, middle y 648) are screen things. They stay through every city edge; the hand and verb slide out only for a dive or a raid.
