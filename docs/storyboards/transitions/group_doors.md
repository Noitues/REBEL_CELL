# Group "doors": what the nine boards share
> **`doors_takes.md` comes first** (ruling 4: no cut anywhere). Section 1 and the lengths here are the old, covered version.

Boards: A1, A2, A4, A5, P1, P2, P3, P4, H7. Interface of the shared pieces: `../SHARED.md`.

## 1. One sentence
**In is down through the haze to our light; out is up through it, and the light stays on.** Learned once at A4, it is true for every door.

| Edge | Height | What crosses | Length without load |
|---|---|---|---|
| A1 launch | stays far | the haze's colour | 2.4 s (first ever 8) |
| A2 new campaign | stays far | OVERTHROW | 1.3 |
| A4 to the city | far to slant | our block | 1.4 |
| A5 into a run | far to the street | the photo | 1.5 |
| P1 pause | none | the whole picture | 0.18 / 0.10 |
| P2 to title | slant to far | our block, or photo to light | 1.3 |
| P3 resume | end of A4 or A5 | block or photo | last 0.6 of those |
| P4 quit | none | our light, last | 0.45 |
| H7 file to title | stays far | the city behind the paper | lost 1.55, won 1.25, and the load |

## 2. What the films of today show (nine edges, 6 fps, software renderer)
1. **One plain grey frame (75, 75, 75)** at A4, P2 and H7: the engine's empty window between two scenes.
2. **The city comes late or in pieces:** after the panels on the city page, about 2 s after them on the title.
3. **Continue into a run takes about 9 s** before the first choice, with the wireframe jack and the full dive.
4. **Pause shows a dim page without a menu** for a frame, options the same.
5. Read in the code: **a failed save is silent.** `SaveService.save_failed` has no listener, and the pause menu goes to the title whatever `autosave()` returned.
6. Read in the code: the save is written straight over the old file. A crash in that moment leaves half a file and no copy.
7. The title offers the campaign that has just ended as CONTINUE.

8. The whole browser city took **7.9 s** to build on the filming machine (once for the raid's view and once whole, together).

Load times on the filming machine say nothing about a player's; they are to be measured on a real one.

## 3. The city should be built once
The title, the city view and the raid look at the same model. Built by each scene anew, every door pays for it again. **Proposal:** one holder keeps the finished meshes of the browser city for the whole session; scenes borrow them. Then A4 and P2 wait only for panels. It needs a yes from the groups "city" and "raid", because it is their mesher. Until then the haze waits for `arrival_ready`. The title must in any case not build it at launch in front of the player: finished meshes saved with the game, or a still picture until they are ready.

## 4. Order of building
1. Camera path and run, with tests (pure).
2. Edge layer: haze, still picture, paper; carry; test that the switch runs exactly once on every way out. Grey frame gone for **all** scene changes at once: worth joining alone.
3. Saves: write beside and rename; failed save is said. Before any edge that leaves.
4. P1, P4 (small, no city needed).
5. A4 and P2 (one path, two directions), then A5 and P3.
6. A2, H7, A1.
7. `tools/transition_lab/doors_lab.tscn`; today's versions play in `doors_today.tscn` (exists).

## 5. Conflicts
| With | About | Proposal |
|---|---|---|
| city | poses, our block, panels in reading order on arrival | they own the screen, I call `edge_open` / `edge_done` |
| rooms, runend | `netrun_scene.gd` is theirs too | I touch only `_ready`, `arrival_ready` and the `resumed` flag; small commits, told before |
| end | case file (H6) and its last picture | they own the file up to the press on its button |
| cityraid | resume into posts, plan, walk | they own the way from slant to straight down; raid in the save is theirs |
| B3 (locked) | `go_to_netrun`, `jack_in_link` | not touched; A5 leaves that road |

## 6. Open questions, with what I do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | Title on the browser city now, or on today's until it is joined? | Lab on the browser city; in the game today's city with the same moves |
| 2 | OVERTHROW as the page's title instead of the yellow NEW CAMPAIGN | yes, on this page only |
| 3 | BREACH only for a campaign that is still running | yes |
| 4 | May I change `SaveService` (write beside, rename) and say a failed save? The brief gives me scene changes only | wait for a yes; until then the edge refuses to leave when `autosave()` fails |
| 5 | Our light is pink (the Cell's), on the title too | yes; the look sheet's neon pink `#f484c0` |
