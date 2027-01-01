# turn_end: the next group is here
## 1. Idea
Time stops because they got reinforcements. First the bad news, then the hand fills. What the last round left lies where it lies, and the player starts to think again before the picture has ended.

## 2. From and to
**Before:** a step in phase run, just ended. **After:** planning: START, roadblocks refilled, streets lit where pieces may go; the eye rests on the hand, having just seen where the new ones stand. **Carries across:** every unit, fire, foam, wreck and piece, unmoved.

## 3. Today
`raid_first` 19-20, `raid_middle` 37-38. In the same frame: units walk, the first of the new group pops up, the ring with "2" is gone, the order inks its next row, card pips jump, STEP is START. Five changes at once, no cause.

## 4. Shots (2.0 s after the step)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.45 | The last step, as any other. STEP does not come back | Map, still to the end | Head of the line | none | none | none | None yet |
| 2 | 0.45-0.95 | The red ring "2" is wiped by the one that drives out of it | Still | Far edge: the only thing moving | Red full | none | Ring wiped 0.15; symbol drives in 0.35 | All else stands |
| 3 | 1.0-1.3 | Their order: row 2 is inked, the black bar slides off row 3 | Still | Order, left | Paper to full, then rest | none | Ink 0.15, bar 0.15 | Map |
| 4 | 1.3-1.55 | Ring "3" is drawn where those will come | Still | Out to the map | none | none | Pencil 0.25 | Rest |
| 5 | 1.6-2.0 | Roadblocks come back into the hand; START slaps on | Still | Right, then START | Free streets light up | none | One pip a roadblock, 0.06 apart; START 0.22 | Fire and smoke idle on |

After the third and last group beats 3 and 4 fall away: 1.4 s.

**What is left of the last round**
| Thing | How it looks in planning |
|---|---|
| Fire, foam, jam, dark still running | As they are, moving slowly; their beads stand |
| Wreck, container, spill of a broken roadblock | Lies there for the raid |
| Held units | On their corner, beads as they were |
| Pieces of earlier rounds | Flat; only new ones get the curled corner |
| Names and loops | Gone before beat 1. Nothing written carries over a round |

Nothing is swept, tidied or faded: the board remembers.

## 5. Repeats and skips
Twice a raid, 8 times a campaign. 2.0 s; a press ends it, and a press on a card or START counts as that press. From beat 2 on the pointer may already take a card. When a close look is still up, it ends first (camera back, 0.55 s), then beat 1. When a trap is still glowing as the round ends it stops: traps wait for the next START. Reduce motion: end state.

Pause, HQ or crew panel: time stops, then the next beat.

## 6. Build list
- **Camera, timing. MUST:** cue list for a new round, from the facts in the frame (round went up; who is new; what the hand gained).
- **Marks. MUST:** ring wiped by the arriving unit; next ring drawn (`joins`).
- **UI. MUST:** order row inked over time; redaction bar over the row not known yet (`RaidBoardColumn`).
- **UI. MUST:** pips that land (shared with `crew_post`).
- **NICE:** burning continues at half speed while planning.
- Exists: rings, order rows, START and STEP as stickers, rubble that stays.

## 7. Open rule questions
1. Showing group 3 only once group 2 is here follows the rules' own `known`; the fixtures give all away. **Default:** hide, as here. Needs `known` in the frame's data.
2. Hand limit is 3 roadblocks, 2 a round: with 2 left only one pip lands. **Default:** show what comes, not what is lost.
3. HARBOR: a boat takes 2 sheets when a new group comes; bridges can rise again. **Default:** two sheets fly to the boat between beats 2 and 3, 0.3 s; boarded by group 3.
4. A round may also end because a site fell in the last raid. **Default:** the fall first, then this from beat 2.
5. A turn's first trap gets a close look: "turn" is this round. **Default:** so again after every START.

## 8. Checks
1. "Why did it stop?" Because new ones came.
2. Where did they come in, and where will the next?
3. How many roadblocks are new in the hand?
4. Two stills, before and after: is every wreck and fire in the same place?
5. Can a card be taken 1 s after the last step?

## 9. Test entry
`raid_first` frames 19-20 (quiet board); `raid_middle` 37-38 (three containers left lying, last group); `raid_last` 16-17 (foam, dark and five held units left).
