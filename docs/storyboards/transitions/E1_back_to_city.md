# E1: RUN END BACK TO THE CITY, 2.35 s
Sheet: `E1_back_to_city.jpg`. **No cut** (the designer, 2026-12-30): one camera, one city, nothing goes dark. All of it is built, on `World`: the street of the run stands in the city and the camera leaves it.

## 1. Idea
We come up for air. The house we stood before gets smaller and smaller, and it is still that house when the whole city lies round it. Our photo comes up with us. At the end the player knows *where in the city* they were, and nothing has been told yet.

## 2. From and to
- **From:** the still end picture of D3 / D4, in the street at the site; after a loss where the runner fell (H5 for the last one). TO THE CITY is pressed.
- **To:** won: **close**, B1's lean over the site (PICKED, `poses.md`), because the ground lights up large there; E2 draws the camera back. Lost: REST. Always the OLD ground; Heat and lamps as they were when we left.
- **Carries across:** the site's house itself, in one piece; `person` (the photo); `heat`.

## 3. Today
Filmed with `tools/transition_lab/answer_today.tscn`, 6 fps, won and lost:
- **13 s from the press to the city** (film time). The street is built anew first; then the end page lies still over the moving street for about 4 s, then the empty street stands for 4 s, then the dive runs backwards.
- It ends on a wireframe and CONNECTING TO HQ. (My driver starts without a jack-in; after a real one the code opens a terminal there.)
- Won and lost are the same film but for grey. The person leaves with the page, and the city never says where we were.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Marks | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.45 | Off the still end picture, along the street. Verb and word peel; the photo hangs where it hung on the wall | one path, moves on the first frame | photo | as played | route wiped | Heat line |
| 2 | 0.45-1.00 | Up over the roofs. The street we ran in lies under us in its own block | the same path | the lit block | ours: its windows and signs are on | none | Heat line |
| 3 | 1.00-1.50 | The houses become the city's own. **One block is ours, all round it theirs**: it grows from 130 to 480 m, or the picture leaves nothing of it | the same path, no stop | our block, the photo beside it | theirs at its usual value, never black | none | none |
| 4 | 1.50-2.20 | The city comes in round the block. The photo is at its locked size at the site before the ground lights up | the same path, to the lean (lost: REST) | the block | our own ground comes in from the edge | coins, hand, in the last part, together | Heat line |
| 5 | 2.20-2.35 | Nothing. One breath | still | site | one block ours | none | all |

**After a loss:** the same flight. The block's light, ours for a moment, **dies** as soon as the picture is 700 m wide: off, on, off, on, off within 0.35 s, so the eye knows where it happened; then the lamp is on it again, still to take. The photo, crossed and half as large as a winner's, does not stay; it goes to its place in the hand all through the flight. The street is dark as the camera leaves it, the city gets its light back on the way.
**Given up** plays as a loss (ruling on runend).

## 5. Repeats and skips
About 24 times a campaign: always 2.35 s. A press ends all that moves **and counts**: the place that was under the pointer as it was pressed is taken, not the one the camera's jump puts there. Only with a raid at hand it takes nothing. Escape, H and C are the panels'. Reduce motion and headless: the end at once.
**Not ready?** The city is built while the end page is read. If it still is not, the camera waits over the street (shot 2 slows), it never hides.
**Panels:** any shot stands still and goes on.

## 6. Build list
**CAMERA AND TIMING**
- DONE 1. One rise from the street's picture to the end pose, in `World`: PICKED on the site after a win, REST after a loss (`AnswerView.come_from`). 2.2 s, agreed with world.
- WITH RUNEND: the first pose is the one their camera stands at as the verb is pressed (`world.shown()`). The lab starts at World's first stand, 40 m past the site.
- WITH WORLD: while the street's piece is under the camera (about 0.9 s) its edge against the city's roads is a hard white line.
- WITH WORLD: at PISTON GARAGE city houses stand in the run's street, one of them without a front. The films of `won` and `lost` start 90 m past the site for that reason (`--from=90`).

**DATA**
- DONE 3. The city opens with the state **last shown**, not the new one (`group_answer.md`, 2).

**LIGHT**
- DONE 4. One block of ours at the site before the news (`CityViewGround.set_seed`); after a loss it dies.

Goes: CRT, falling rain of digits, untyping, the collapse to one light, `Fx.cross` for this edge.

## 7. Open rule questions
None.

## 8. Checks for a stranger
1. Flick through the frames: is there one where you do not know where you are?
2. At the end, "where were we?" They point at the site.
3. The site is in the picture from 0.9 s on, and the photo stays beside it.
4. Lost run: "who came back?" Nobody.

## 9. Test entry
`answer_lab.tscn -- --run=won`, `--run=lost`: E1 and E2 as one piece, from the street. `--press=<seconds>` presses a place then; `--stills=<seconds> --out=<dir>` for single pictures (0 = in the street).
