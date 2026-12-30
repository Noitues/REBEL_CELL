# What each unit does
Drawn: `unit_signatures.jpg`. Facts: fixtures named below. All of it plays inside the 0.45 s step; nothing here moves the camera.

## 1. Idea
Five kinds, five habits, known by movement alone. A hold is a story in three beats: caught, held, off again.

## 2. From and to
**From and to:** map, or a close look opened by another board. **Carries across:** the habit: the same movement in the symbol and in the body.

## 3. Today
`RaidBoardPoses`, `RaidBoardFigures._live`, `RaidBoardMarks._unit`. Good: feet never slide. But:
- **A scout cutting a trap is not shown at all.** `cuts` and `found` are in every frame and nothing draws them. The trap just vanishes after three steps.
- **A commander freeing others is not shown.** Eight steps of hold become none (`raid_middle` 47 to 48), and nothing says why.
- Held units shake without end; the end of a hold is a bead that is missing.

## 4. Shots
| # | Who, when | On the map | From close | Eye | Quiet |
|---|---|---|---|---|---|
| 1 | **SCOUT finds a trap** (its step ends on it) | The triangle stops ON the sticker's edge, not over it; a small bite is out of the sticker's rim | Low, legs wide, claws lift a corner of the sticker | Bite in the sticker | Others walk on |
| 2 | **It cuts**, each further step | One more bite; the third step is the last | A snip, a strip comes off; eye bar green, steady | Bites, as a count | Scout's body |
| 3 | **Cut through** | The sticker falls in two and drains to grey, 0.3 s. No light | Halves drop; it steps over them | Halves | Everything: it is a loss |
| 4 | **BIKE** walks, two blocks a step | A dash: both blocks in the same 0.45 s, a red streak of one block behind it, 0.15 s | Leans in, straightens; back wheel slides at the stop | Streak | Rest of the column |
| 5 | **BIKE stops at a trap** | Dash ends one block early, symbol tips over its front | Brakes, back wheel comes round | The stop | |
| 6 | **TRUCK** walks | Starts 0.08 s after the others, arrives with a dip | Pushes parked cars to the kerb with its plough, does not slow; nose down as it brakes | Plough | Others |
| 7 | **COMMANDER** walks | Same step as all; its star does not turn or bob | Six legs in waves, body level: it never sways | Level body | |
| 8 | **It frees somebody** (at the start of a step) | A red ring runs from the star to the freed unit, 0.25 s; there every bead bursts at once | Body dips, aerial snaps upright, red lamp; what holds the other cracks | Star, ring, beads | The step waits 0.15 s |
| 9 | **CAUGHT** | Jolt, beads | As its trap says (up, forward, about, down) | Unit | |
| 10 | **HELD** | Beads, one less a step: the last on the right pops | One pull as each step begins, weaker each time; still between | Beads | Body, between pulls |
| 11 | **FREE** (last bead goes) | Symbol hops 3 px, tick unfolds | Foam cracks, one jerk loose (trooper raises the rifle, truck's engine catches, bike is stood up) | The crack | |
| 12 | **OFF AGAIN** (the next step) | It goes with the others | First stride long | Column moves | |

Order inside one step: frees (8), bites (1-3), beads (10-11), walk. All start within 0.15 s; the walk covers the rest.

**Loudness:** 8 and 3 catch the eye. 1, 2, 11 are found by looking. 4-7 are only manner.

## 5. Repeats and skips
Walks: 20-45 steps a raid. Cuts: up to one a raid. Freed: in few raids, then up to six at once. Always the same length. STEP pressed again finishes the step. Reduce motion: bites, beads and ticks change, nothing travels.

## 6. Build list
**MUST**
1. UI: bites in the trap sticker from `found` and `cuts`; the cut sticker falls in two.
2. Data: `cut_left` per scout (3, 2, 1); `freed` per step: [unit, by which commander]. The browser rules make both (`u.cut`, `loose`).
3. UI: the commander's ring and beads that burst at once.
4. Acting: hold as pull and rest, driven by the step, in place of the endless shake; one "free" jerk.
5. Acting: scout's cutting pose.

**NICE** acting: truck start and dip, bike slide and streak, first long stride. **NICE** world: the plough pushes parked cars.
**Reused:** poses, knocks, beads, foam lumps, tick.

## 7. Open rule questions
- May the player see how long a scout still needs? Default: yes, as bites, never a number; the 3 steps are on its card.
- Default for the commander: the ring only when it frees somebody; no circle shows its reach.

## 8. Checks
1. Symbols covered by grey dots: can they name bike, truck and scout by movement?
2. After `raid_middle` 48: "why is the truck loose?" - "The star."
3. One step before a trap is lost: do they see it?
4. Held units: is the picture still between two steps?

## 9. Test entry
Cut: `raid_first.json` 10-11, gone at 19. Freed: `raid_middle.json` 47 to 48; six at once in `raid_wall.json` 5 to 6. Bike: `raid_stay.json` 3 to 4; stops at a trap: `raid_middle.json` 45 to 46. Free by itself: `raid_turn.json` 15 to 17.
