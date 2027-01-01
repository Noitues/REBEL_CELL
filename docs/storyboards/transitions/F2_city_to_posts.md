# F2: TO THE POSTS (the tilt), 1.5 s
Sheet: `F2_city_to_posts.jpg`. Built: `RaidToPosts` on `World`; film: `cityraid_joined.tscn -- --edge=F2`. The joint itself: `../city_mesh.md`.

## 1. Idea
A netrun goes in; the raid **looks on**. The player leans over the city they know until they look down on it, and the same house is still under their eye: this is not another place, it is our streets as a table.

## 2. From and to
- **From:** the end of F1. Yaw 135, pitch 40, about 10000 m across, site on px (691, 610) in the example.
- **To:** the raid's own pose (90 / 58, 4508 m, site on px (724, 285)), first frame of `raid_open` beat 3. Order, red line, crosshair and name are there already.
- **Carries across:** four things, none of them leaves the screen: the site with its crosshair, the red line, the order (does not move a pixel), the streets.

## 3. Today
`RaidBoardStage.arrive`, 1.3 s, filmed. The turn is right and stays. Wrong:
- It starts round the raid's middle at 1.5 x its width: after the city view that is a jump.
- **The far side is empty**: a torn island in the dark, because only houses seen from above are built.
- Order, cards, crew and line fade in together while the camera still moves.
- It eases in: for the first 0.2 s nothing seems to answer the press.

## 4. Shots
| # | Time (s) | What happens | Camera | Eye, and what leads it | Light and value | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.15 | Press | Under way in the first frame | The site's crosshair | none | Verb peels; photos drop into their coins; tabs go | Order, line |
| 2 | 0.0-1.1 | The city tips and turns under us | See below | The site, straight up the picture | none | Heat line lifts out, 0.25 s | Order |
| 3 | 0.05-0.85 | The raid's light spreads from the site, block by block | on its way | Outwards and back | Power light out, map light and cyan streets in; each block's masses sink, its houses rise; torn edge, no fade | Plan only behind the front | Site |
| 4 | 0.1-0.9 | The one stroke lies down into the streets they will walk, from their end to ours | on its way | Along the line | Red | The line bends; it is never wiped | Crosshair |
| 5 | 1.1-1.5 | Still | Dead still | The site | Map light | none | All |

**The camera.** Not target to target: the **site's pixel** goes on a straight line from where it stood to where it will stand; the width changes by ratio; yaw and pitch run on the same ease. The target follows from these. Ease "answer": fast at once, long settle. In the film the site is never off its line and never under a panel. Built: `HeldPose`, a pose for the shared `CameraPath`.

**raid_open gets shorter.** Its beats 1, 2 and 4 are done here and in F1. Left: units pop, crosshair knocks, sheets, crew. Press to playable: 1.5 + 1.7 s in the first raid (was 5.0), 1.5 + 1.0 later (was 3.0).

## 5. Repeats and skips
Every raid, about four times. Same length every time: it is short, and the lesson "looks on" is worth repeating. A press ends it at once with the raid's own pose; it also acts if it is on a control that is already there (the order, the panels' stickers). Reduce motion, headless: end pose in the first frame.

**A panel opened in the middle:** time stops, the city stands half tipped behind it, then goes on. The stickers at x 926 to 1078 stay through it all.

## 6. Build list
- **WORLD. MUST 1:** the holder, and the hand-over from masses to houses (`../city_mesh.md`, 3 to 5).
- **LIGHT. MUST 2:** the front as one uniform, from the site, both ways (F6 uses it back).
- **CAMERA. MUST 3:** a path that holds a city point on a screen line (`HeldPose`, done); `RaidBoardStage` needs one public call that takes a camera.
- **MARKS. MUST 4:** the line bends from the city's stroke to the streets' course (48 pieces, matched by share of length).
- **UI. MUST 5:** order, line and crosshair are handed to the raid's board, not made anew.
- NICE: rain and low clouds slide past while it tips.

## 7. Open rule questions
None. For the orchestrator: the raid looks down at 58 degrees, not 90. *Default: 58 stays; the film reads as "from above".*

## 8. Checks for a stranger
1. Put a finger on the raided house at 0.0 s and follow it. Does the finger ever have to jump?
2. "Is this the same city?" Yes, without being asked twice. "Did we go in?" No.
3. Stopped at 0.5 s: no hole, no empty block, no doubled houses.
4. The order has not moved.

## 9. Test entry
`cityraid_joined.tscn -- --edge=F2` or `--stills=F2:0.6 --out=<dir>`: `raid_works`, frame 0.
