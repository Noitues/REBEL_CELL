# H1: TO THEIR HQ, 6.0 s the first time, 1.6 s after that
Sheet: `H1_their_hq.jpg` (frames of the film). **As built, 2026-12-30:** in the one `World`, at the one `GenomeCore`, through a real street of the city.

## 1. Idea
Every run so far went DOWN into a street. This one goes AT something: the slant levels out, the horizon comes up, and the helix we have seen since the first night stands over us. Its five lengths are the boss's five powers: what is dark is our own work, with our yellow cross over it; what still burns goes to alarm red as we look at it, and is the fight to come.

## 2. From and to
- **From:** city view, their HQ picked, somebody sent, JACK IN (board G3 opened it).
- **To:** the gate at the helix's foot. The run starts in this same street, so nothing has to be loaded or cut. The way on to its first rooms is `HqApproach.go_in`.
- **Carries across:** the Core. It is in every frame. `person` rides in the lower left corner.

## 3. Today
No way in at all. A page fades in with the corporation's compound seen from above (filmed: Meridian). The gate then shows a panel with keycards. Nothing says that this run is another one, or what our tier 3 sites did.

## 4. Shots
**FIRST TIME**
| # | Time | What happens | Camera | Light |
|---|---|---|---|---|
| 1 | 0.00-0.50 | One line is typed at the foot: `jack --to SOLACE_HQ` | starts at 0.1 | our city bright, theirs dark, the Core green |
| 2 | 0.10-1.37 | Over our border to the roofs of their street | slant to a horizon, `fall` | its green on the houses round it |
| 3 | 1.37-2.15 | Down between the houses | `land` | shops, wet road, traffic |
| 4 | 2.30-4.60 | Up the Core, length by length. Burning: it stutters, goes red, its name stands beside it. Dark: our cross, who did it and where | tilt with a longer lens, a halt of 0.32 s at each dark one, 0.10 s at the others | red is only alarm light in it |
| 5 | 4.60-5.00 | The whole Core over the roofs. What is left can be counted | still | crosses stay |
| 6 | 5.00-6.00 | Down the street to the gate in the plinth; the photo slaps on beside it | `answer`, knock 5 px | white gate on wet ground |

**AGAIN (1.6 s)**
| # | Time | What happens |
|---|---|---|
| 1 | 0.02-0.85 | the same way, straight to the gate; the crosses are on it from the first frame |
| 2 | 0.80-1.10 | the crossed photos of all who fell here hang left of the gate, with their names |
| 3 | 1.10-1.60 | the new photo slaps on at the right |

**ON TO THE FIRST ROOMS (1.2 s, `HqApproach.go_in`)**
The run goes along this street towards the Core, so its first rooms are at the far end. From the gate we draw back and up over the roofs, past every room that still lies between us and them, and come down before the first ones, on `World.first_pose()`, where a run begins. The empty frames stay at the gate and get smaller with it; our photo goes back to its corner. The rooms are then "rooms"' (`WorldRoom`).

If the street is not built yet, it waits at 35 % of the way in, high over the city (`HqEdge.waits_at`). A press builds what is left and goes to the end.

**From the locked jack-in:** its command line (one line, no window), its REVEAL, MARK and ZOOM. **Not:** terminal window, rain of digits, collapse, and the fall straight down. So the dive stays its own.

## 5. Repeats and skips
Once long; perhaps one to three tries more. No power out yet: 5.6 s. A press ends it at the gate and does nothing else. Reduce motion, headless: there at once.
**Panels:** it stands and goes on. In the load the press is remembered.
**Continue from a saved game (A5):** never plays this again.

## 6. Build list
**LIGHT AND WORLD**
- MUST 1. `GenomeCore` with our additions: alarm red a length (`set_alarm`), a gate in the plinth (`set_gate`).
- MUST 2. The street that runs at it, as the prepared street of their HQ.

**CAMERA AND TIMING**
- MUST 3. `HqPose`: an eye that never leaves the Core and never goes through a house (tested).

**UI AND MARKS**
- MUST 4. Pencil strike, photo and place name at a length; frames by the gate.

**DATA**
- MUST 5. Per power: gone or not, by which site, won by whom. Who fell at their HQ. Tries made.

NICE: the other corporations' buildings. NICE: the boss's wheel turns once behind the gate.

## 7. Open rule questions
1. Does the save know which site took which power, and who won it? *Default: stored at the win. Unknown: strike and site only.*
2. *Decided:* the HQ run is a street. It is this one.

## 8. Checks for a stranger
1. At 2.0 s: is this the usual way in? No.
2. At 4.8 s: how many of its lights are out, who did it? (two, us)
3. Second try at 1.3 s: what happened here before?
4. Is the Core in every frame?

## 9. Test entry
`--edge=H1_first` (two powers out), `--edge=H1_none` (none out), `--edge=H1_again` (two fell here).
