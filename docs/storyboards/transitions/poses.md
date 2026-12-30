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
In code: `HqPose` (`scripts/ui/city_view/hq_pose.gd`), shown by `CityViewGround.stand_before_hq`; `city_pose()` gives the same as a `CityPose`. Metres in the tower's own frame: right, up, down the avenue. The foot is at city (-3141, -950) (`TheirHq.FOOT`), turned by pi / 4 + 0.33 (`TheirHq.TURN`); `TheirHq.spot(along, side)` gives a city point. Lens = degrees up and down. The ground under it has to be free of houses: `TheirHq.clear_ground(city)` before the masses are built.

| Pose | Eye | Looks at | Lens | Used by |
|---|---|---|---|---|
| **far** | (250, 1250, 4700) | (560, 60, 0) | 40 | end of H3, all of H6, start of H7 |
| face | (20, 6, 980) | (-8, 425, 0) | 62 | H1, H3: in the street, the whole helix |
| gate | (28, 5, 430) | (-20, 110, 0) | 62 | end of H1, start of the HQ run |
| crown | (26, 700, 330) | (-4, 690, 0) | 62 | start of H3, behind the last fight |

## Moves
| Move | Seconds | Curve |
|---|---|---|
| REST to PICKED | 0.45 | smoothstep, zoom in log scale |
| one PICKED to another | 0.35 | straight across, no trip out |
| PICKED to REST | 0.35 | smoothstep |
A press that chooses something sends the camera on from where it is; any other press ends the move at its end pose. Reduce motion: the end pose at once.

## What each neighbour takes over
- **Dive into a netrun:** starts at PICKED (or REST for a run that crosses a line), at the site's px, never at the screen's middle. A return (E1) ends at **REST**, first frame with the site at its REST px.
- **Raid (F2):** today `RaidBoardStage.arrive()` starts at yaw 135, pitch 40, but round the raid's own middle at 1.5 x its width. It must start at the city's REST city point and width instead, or the city jumps. End pose: the raid's own (`RaidBoardLookData.yaw_deg` 90, `pitch_deg` 58, `_fit`).
- **Raid over (F6):** the same path backwards, to the REST of the NEW ground.
- **Doors (A4), title haze:** come down to REST.

## What never moves
The Heat line (px x 340 to 900, y 22 to 42), the hand (from px 40, 584) and the verb (right edge px 1236, middle y 648) are screen things. They stay through every city edge; the hand and verb slide out only for a dive or a raid.
