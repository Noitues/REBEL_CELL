# E1: RUN END BACK TO THE CITY, 1.6 s
Sheet: `E1_back_to_city.jpg`.

## 1. Idea
We come up for air. The street shrinks to one light, that light is a place in the dark city, and our photo hangs beside it. At the end the player knows *where in the city* they were, and nothing has been told yet.

## 2. From and to
- **From:** the still end picture of D3 / D4 (`group_runend.md`, 2). TO THE CITY is pressed.
- **To:** city view at REST of the OLD ground, the site on its REST px (`poses.md`). Ground, Heat and lamps are as they were when we left. The eye rests on the site; E2 starts there.
- **Carries across:** `person` (the photo; an empty one after a loss), `place` (the lit house becomes the lit block), `heat` (does not move).

## 3. Today
`tools/transition_lab/answer_today.tscn`, 6 fps, and the code (`_street_reverse_from_page`, `JackSequence.play_out`):
- After the press the street is built anew before anything moves, waiting up to 600 frames.
- Then the whole 3.0 s dive plays backwards, a frozen picture holds the load, and a terminal opens and types itself away. It ends on the HQ page, not on the place.
- The photo is gone from the first frame. Nothing ties the street to the city.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.15 | Verb and word peel; the photo comes off the wall | starts back on the first frame | photo | as played | none | route wiped | Heat line |
| 2 | 0.15-0.60 | Back and up out of the street, the locked dive reversed | `fall` | the lit house, held on one px | house brightest, street falls away | rain streaks upward | none | Heat line |
| 3 | 0.60-0.75 | Collapse: all goes black but the house's light and the photo. **The switch and the load are here** | cut in the speed | light and photo | two bright things on black | collapse (exists), reversed | none | all: a finished still |
| 4 | 0.75-0.90 | The city opens round the light, 1300 m across, site already on its REST px | `land` | the light: a block now | city from black in two hard steps | none | none | photo |
| 5 | 0.90-1.45 | Rise to REST. The photo shrinks to 0.8 beside its site | 1300 m to REST (about 8800 m), site never leaves its px | the site, still; the city shrinks round it | their dark, our lit ground comes in from the edges | none | coins at 1.35, together | Heat line |
| 6 | 1.45-1.60 | Nothing. One breath | still | site | site still theirs, a small light in it | none | none | all |

**After a loss:** same path. The site has no light: the empty photo alone crosses the black. In 5 it does not stay at the site, it goes to its place in the hand (0.90-1.45). The site's lamp is on again: still to take.
**Given up** plays as a loss (ruling on runend).

## 5. Repeats and skips
About 24 times a campaign, never the first time only: 1.6 s always, load not counted. A press ends **E1 only**: city at REST, E2 begins on that frame, and everything in the city can be pressed. So three quick presses go from the street to picking the next site. Reduce motion and headless: REST at once.
**Panels:** shots 1, 2, 5, 6 stand still and go on. In 3 and 4 the press is remembered and the panel opens on the first full frame of 5.

## 6. Build list
**CAMERA AND TIMING**
- MUST 1. The dive's own path backwards at 0.45 s, from the live street view (no rebuild). Needs "rooms" to keep it alive.
- MUST 2. City path from the site to REST with the site pinned to its px (`CameraPath`, `fall` / `land`).

**ACTING**
- MUST 3. Carries `person`, `place`, `heat` through `COLLAPSE` (`EdgePlan`, group "doors").

**DATA**
- MUST 4. The city opens with the state **last shown**, not the new one (`group_answer.md`, 2).

**LIGHT**
- MUST 5. One light at the site that survives full dark: `set_hush(1)` with one spot; exists in the lab.
- NICE: the terminal's last line, `> jack_out.exe`, in the black, only while a load is longer than 1.2 s.

Goes: CRT, falling rain of digits and untyping on the way back.

## 7. Open rule questions
1. The jack-in is locked; is its reverse too? The bible names only the entry. *Default: same path and collapse, faster, without the terminal.*

## 8. Checks for a stranger
1. Stopped at 0.70 and 0.80: is it the same light?
2. At 1.6 s, "where were we?" They point at the site.
3. Flick through 0.75 to 1.6: the site does not move by a pixel.
4. Lost run at 1.6 s: "who came back?" Nobody.

## 9. Test entry
`--edge=E1_won`, `--edge=E1_lost` in `answer_lab.tscn` (stage 2). Now: `answer_stills.tscn -- --shots=e1_held,e1_over,e1_rise,e1_rest,c1_empty`.
