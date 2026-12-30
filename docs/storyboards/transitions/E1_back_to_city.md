# E1: RUN END BACK TO THE CITY, 1.45 s
Sheet: `E1_back_to_city.jpg`. **No cut** (the designer, 2026-12-30): one camera, one city, nothing goes dark. The upper half (shots 3 to 5) is built; the street joins when group "world" has it in the city.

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
| 1 | 0.00-0.15 | Verb and word peel; the photo comes off the wall and stays at our side | moves on the first frame | photo | as played | route wiped | Heat line |
| 2 | 0.00-0.60 | Up out of the street: over the roofs first, then away, or it goes through a house | `fall` | the lit house, on a straight line to its place in shot 3 | the house is brightest; rain streaks upward | none | Heat line |
| 3 | 0.60 | **Over the site, 1300 m across.** One block is ours, all round it theirs | the same flight, no stop | our block | theirs at its usual value, never black | none | none |
| 4 | 0.60-1.30 | The city comes in round the block. The photo shrinks to its locked size at the site, before the ground lights up | `land`, 1300 m to the lean (lost: REST) | the block: it never leaves its px | our own ground comes in from the edge | coins, hand, at two thirds of the way, together | Heat line |
| 5 | 1.30-1.45 | Nothing. One breath | still | site | one block ours | none | all |

**After a loss:** the same flight. The block's light, ours for a moment, **dies**: off, on, off, on, off within 0.35 s, so the eye knows where it happened; then the lamp is on it again, still to take. The photo, crossed and half as large as a winner's, does not stay; it goes to its place in the hand during 4.
**Given up** plays as a loss (ruling on runend).

## 5. Repeats and skips
About 24 times a campaign: always 1.45 s. A press ends all that moves **and counts**: the place that was under the pointer as it was pressed is taken, not the one the camera's jump puts there. Only with a raid at hand it takes nothing. Escape, H and C are the panels'. Reduce motion and headless: the end at once.
**Not ready?** The city is built while the end page is read. If it still is not, the camera waits over the street (shot 2 slows), it never hides.
**Panels:** any shot stands still and goes on.

## 6. Build list
**CAMERA AND TIMING**
- MUST 1. One rise from the end page's picture to the end pose, in `World` (`WORLD.md`, their film `world_up`): PICKED on the site after a win, REST after a loss. Their near houses are masses again from 4300 m, so E2 starts on the same city it has now. `AnswerView` then keeps photo, signs, Heat and light, and gives its camera path to `World.go`.
- OPEN with world: the time. Theirs takes 6.4 s, this board 1.3 s; proposed 2.2 s.
- DONE 2. City path with the site pinned to its px (`CameraPath`, `land`).

**DATA**
- DONE 3. The city opens with the state **last shown**, not the new one (`group_answer.md`, 2).

**LIGHT**
- DONE 4. One block of ours at the site before the news (`AnswerLight.set_seed`); after a loss none.

Goes: CRT, falling rain of digits, untyping, the collapse to one light, `Fx.cross` for this edge.

## 7. Open rule questions
None.

## 8. Checks for a stranger
1. Flick through the frames: is there one where you do not know where you are?
2. At the end, "where were we?" They point at the site.
3. From 0.6 s on the site does not move by a pixel.
4. Lost run: "who came back?" Nobody.

## 9. Test entry
`answer_lab.tscn -- --run=won`, `--run=lost`: E1 from shot 3, and E2, as one piece. `--press=<seconds>` presses a place then; `--stills=<seconds> --out=<dir>` for single pictures (0 = shot 3).
