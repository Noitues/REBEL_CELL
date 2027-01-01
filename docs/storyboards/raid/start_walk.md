# start_walk: they set off, one step
## 1. Idea
START strikes the match: the evidence burns and they walk, both from the same press. Every STEP is one tick of that race.

## 2. From and to
**Before:** planning, line and pieces set, START. **After each step:** units on new corners, still, STEP back at full; a trap that would catch somebody now glows. The eye rests on the head of the red line or on that glow. **Carries across:** the red line, whose near end is theirs and far end ours.

## 3. Today
`turn.avi` 0.0-3.6. Walk 0.45 s, sheet falls, line redrawn whole, new units pop up on their corner. Wrong:
- After START nothing moves; the flame appears only with the first STEP.
- The line is redrawn, not used up: its being shorter goes unseen.
- A new unit appears out of nothing.
- **Bug:** for one frame after START the burn cards stand at the TOP of the screen (`RaidBurnRow._seat` sets x only).

## 4. Shots
**START, once a round (1.5 s)**
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.2 | START peels off | Map, still | The button | none | none | Fresh corners of this round's pieces press flat, all at once: now it stays | Units |
| 2 | 0.2-0.6 | The end of the stack catches fire | Still | Top, a small flare | Flare lights the first sheets | Flame, one spark | Free streets sink to rest | Units |
| 3 | 0.6-1.1 | They set off: the first step (below) | Still | Along the red line's near end | Red symbols full | Sheet falls | STEP slaps on as they stand | Rest |

**STEP (0.45 s)**
| # | Time | What happens | Eye | Marks |
|---|---|---|---|---|
| 4 | 0.0-0.35 | All walk at once, the head first, each next one 0.02 s later | Head of the line | The head eats the line: it is wiped exactly as far as they have come. A sheet drops from the stack |
| 5 | 0.0-0.35 | A new one of this group drives in from beyond the edge, along its street | None asked; seen at the rim | none |
| 6 | 0.35-0.45 | They stand. Only now may something glow | The trap that would catch somebody | Ring round it beats; STEP full |
| 7 | 0.35-0.47 | See below | Site | Crosshair knocks |

**Near the site (7):** when the head is 3 corners or fewer from it, the crosshair knocks once as each step lands (1.15 to 1.0, 0.12 s). It states where they are. No red light, no countdown.

**How it closes in, all of it fact:** line shorter, stack shorter, more red on the map, the knock.

**Held units** do not lean or tremble on the map; one bead goes at 0.35. If nobody moves, the step is 0.25 s.

## 5. Repeats and skips
START 2 to 3 a raid, STEP 28 to 45 a raid, about 140 a campaign. From the second START on beats 1 and 2 overlap: 1.0 s. STEP never gets longer than 0.45 s. A press during a step finishes it and starts the next. Reduce motion: units and line in place, no flare.

Pause, HQ or crew panel in mid-step: units stop between two corners, flame and all, and go on from there.

## 6. Build list
- **Marks. MUST:** line that is used up: wiped by the distance the head walked, in step with it (piece B, near end).
- **Marks. MUST:** on the map new units drive in from off their first corner, as `_way_on` does in the close look.
- **UI. MUST:** flame lit by START, before the first sheet burns.
- **Camera, timing. MUST:** glow and STEP wait for the feet (cue list).
- **NICE:** crosshair knock; corners pressed flat.
- Exists: walk, stagger data, falling sheet, glow, button that peels.

## 7. Open rule questions
1. **Does START take the first step?** In the frames they are two. **Default:** yes, one press.
2. **RUN.** The browser build also has RUN: they walk on until there is something to decide. Here there is only STEP. **Default:** hold STEP (or Space) to walk on at 0.3 s a step, stopping where RUN stops.
3. The next group comes after 10 steps, or sooner when somebody crosses a line on the map once a piece of yours could have been used. The line is never drawn here; the browser build draws it. **Default:** not drawn; group 2's ring at its way in is all. Designer to say.

## 8. Checks
1. After five steps, sound off: "they got closer, and something of ours is burning".
2. Two stills three steps apart: which is later? By the line alone.
3. 20 steps by drumming: under 5 s, nothing torn or skipped?
4. A new unit: where did it come from? From outside, on that street.

## 9. Test entry
`raid_first` frames 7-11 (START, newcomers); `raid_middle` frames 65-77 (nearing the site).
