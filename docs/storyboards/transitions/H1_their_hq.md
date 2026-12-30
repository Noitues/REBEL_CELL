# H1: TO THEIR HQ, 8.8 s the first time, 3.9 s after that
Sheet: `H1_their_hq.jpg`.

## 1. Idea
Every run so far went DOWN into a street. This one goes AT something: the slant levels out, the horizon comes up, and the tower we have seen since the first night stands over us. We look up its wall and read our own work there; what still burns is the fight to come.

## 2. From and to
- **From:** city view, their HQ picked, somebody sent, JACK IN (board G3 opened it).
- **To:** the street of the HQ run at DECISION, first room open to choose; the tower stands at its end. Where the run has only the gate: the gate (H2, kept).
- **Carries across:** the tower. It is in every frame. `person` rides in the lower left corner.

## 3. Today
No way in at all. A page fades in with the corporation's compound seen from above (filmed: Meridian). The gate then shows a panel with keycards. Nothing says that this run is another one, or what our tier 3 sites did.

## 4. Shots
**FIRST TIME**
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.50 | Lamps, names, hand and verb go. One line is typed at the foot: `jack --to SOLACE_HQ` | starts on the first frame | tower | city to 50 %, tower full | none | one typed line | Heat line |
| 2 | 0.50-2.60 | Along our own lit avenue, over the border, into their dark | 40 degrees to 4, slant lens to horizon lens, `fall` | tower, growing from 100 px | ours bright, then theirs | rain past us | line goes at 1.0, Heat at 2.0 | photo |
| 3 | 2.60-3.10 | Eye level. We stop, 980 m before the gate | `land`, then still | gate, the only white | their dark; red boards | none | none | all |
| 4 | 3.25-5.35 | Up the wall, board by board. One that is out: our pencil strikes it, photo and place name beside it | tilt with a longer lens, a halt of 0.25 s at each struck one | up with the boards | red against black | board hums and flickers once as we pass | yellow strike, photo, name | street |
| 5 | 5.35-6.25 | Whole tower. What is left can be counted | back to the lens of 3 | red boards | as 3 | none | strikes stay, names go | all; **the load is here** |
| 6 | 6.25-6.95 | Down and close to the gate; photo slaps on the wall beside it | `answer`, knock 4 px | gate, photo | white on wet ground | none | photo | boards |
| 7 | 6.95-8.80 | The rooms of the street open, links write on, markers, first room | the locked REVEAL, MARK, ZOOM, quicker | left to right, then first room | rooms light up | walls to bits | route | tower |

**AGAIN (3.9 s)**
| # | Time | What happens |
|---|---|---|
| 1 | 0.00-0.25 | as 1, no typed line |
| 2 | 0.25-1.50 | the same path, straight to the gate |
| 3 | 1.50-2.60 | The empty frames of all who fell here hang left of the gate, with their names. The new photo slaps on at the right (2.0). 0.5 s of nothing; the load is here |
| 4 | 2.60-3.90 | as 7 |

A board put out since the last try is struck in shot 3 of the short way, in the wide picture.

**From the locked jack-in:** its command line (one line, no window), its REVEAL, MARK and ZOOM. **Not:** terminal window, rain of digits, collapse, and the fall straight down. So the dive stays its own.

## 5. Repeats and skips
Once long; perhaps one to three tries more. No board out yet: shot 4 runs through in 1.2 s, the edge is 7.9 s. A press ends it in the street at DECISION and does nothing else. Reduce motion, headless: there at once.
**Panels:** it stands and goes on. In the load the press is remembered.
**Continue from a saved game (A5):** never plays this again.

## 6. Build list
**LIGHT AND WORLD**
- MUST 1. Their tower as a building: five storeys, each with a board and a band that is red, out or ours; gate; crown. One building for five bosses, with their colour and crest.
- MUST 2. An avenue from our side to its gate, kept clear of houses, and grime and ink fit for eye level.

**CAMERA AND TIMING**
- MUST 3. A path from the slant to eye level and up a wall (`CameraPath`; `lens` exists, a longer lens within a path is new).

**UI AND MARKS**
- MUST 4. Pencil strike, photo and place name at a board; frames by the gate.

**DATA**
- MUST 5. Per power: gone or not, by which site, won by whom. Who fell at their HQ. Tries made.

NICE: landmark bodies per corporation. NICE: the boss's wheel turns once behind the gate.

## 7. Open rule questions
1. Does the save know which site took which power, and who won it? *Default: stored at the win. Unknown: strike and site only.*
2. What does the run look like in Godot: a street, or today's compound page? *Default: the street, tower at its end. Until then shot 7 is today's fade.*

## 8. Checks for a stranger
1. At 2.0 s: is this the usual way in? No.
2. At 5.8 s: how many of its lights are out, who did it? (two, us)
3. Second try at 2.4 s: what happened here before?
4. Is the tower in every frame?

## 9. Test entry
`--edge=H1_first` (two boards out), `--edge=H1_none` (none out), `--edge=H1_again` (two fell here).
