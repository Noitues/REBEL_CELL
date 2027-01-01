# BLACKOUT
Drawn: `trap_dark.jpg`. Facts: `raid_dark.json` frames 0-3. Metres = picture width.

## 0. As built from close (31 Dec 2026)
It is about **one** of them (`RaidBoardDark.subject`): the nearest trooper to the power box, else the nearest of all. It stands foremost at its corner, facing the box; the camera looks over the box into its face, 22 degrees from the side.
1. The box blows before it: a hard cold light by fits and starts, an arm before its eyes, a step back. The street behind it goes out house by house: each goes as one, its stretch of road with it, no ring; the edge of the dark is soft over about the depth of a house and uneven; neon burns only beyond. As the dark reaches a machine the tubes' light leaves it: visor and chest sign stay.
2. Black for 0.3 s, but searched already: the lamps of the others come on as soon as the dark has gone over them, so at least two are lit. The camera creeps in on that one, in one move, no cut.
3. **A lamp on each head** (`RaidBoardDark.LAMPS`), that shines where the head looks. Its own comes on last, it was dazzled; the camera stays wide enough for several that search. Bent low, a hand before it, it feels its way a step toward us. The street between the beams is dark, not blue.

3.7 s the first time in a raid, 2.9 s later. Shots 1 to 5 below are replaced by this.

**On the map** (what is mostly seen: second trap of a turn, or nobody near the box):
1. Block after block, from the box outward, flares up and is out; its streets go to half their light, the plan of them stays (0 to 1.1 s). What stays is a dark quarter with a ragged edge, no longer a black disc; the houses are still to be made out. There is no ring: the houses right beside the dark have all their lights on, and that is the reach.
2. Each sign in it stops, and its torch flickers on (from 0.9 s).
3. The two that stand nearest to each other: one walks into the other, both start back, a burst of short white strokes (at 1.65 s). With one alone, or none near enough, they only sway.
4. As long as it is dark, every sign in it looks about with its torch. With reduced motion the torch is still, straight ahead.

The board waits for none of it: STEP comes back after 0.6 s as before.

## 1. Idea
We take the city away from them. Block after block goes out, last of all the lamp over their heads; then small torches come on, and they are only a few lights in our dark. The player feels the city on their side.

## 2. From and to
**From:** map; the sticker is pressed with units within two blocks. **To:** map with a dark patch two blocks round that corner, symbols in it still red, STEP ready. **Carries across:** the edge of the dark.

## 3. Today
`dark.avi` 0.6-3.5 s. The best single trap: real lights go out, torches light the street. Weak:
- The torches are on from the first frame of the close look, before it is dark, so nothing answers the blackout.
- Lights die in a scatter; the direction, from our trap toward them, is lost.
- "Half speed", and no unit is seen to move slowly.

## 4. Shots: first trap of a turn, 3.4 s
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | Press; the units walk under lit shops | Map to 300 m, aimed at the first units in reach, the trap's side in the open half of the picture | Red symbols under neon | Full neon: the most light this street ever has | none | Blueprint out; sticker flat if it is in the picture | Traffic |
| 2 | 0.6-1.2 | The dark comes from the trap's side: house after house, each blinks once and is gone; the lamp over the units is last | Still | With the dark, toward the units | Luma 70 to 25, a hard edge that travels | Front in block steps, 6 to 8 of them | Sticker, if there, peels | Units have stopped |
| 3 | 1.2-1.5 | Black. Only the red symbols and the rain | Still | The symbols, alone | The one moment of the raid without city light | none | none | Everything |
| 4 | 1.5-1.9 | Torches click on, one, then the next, and search | Still | Torch cone, first on the road, then on a wall | Road in the cone 101, shells 80 | Beams cut by rain | none | City |
| 5 | 1.9-2.8 | One unit takes one slow step and stops again; the torch sweeps back | Still | The foot that feels its way | Cones only | none | none | The others |
| 6 | 2.8-3.4 | Out | To map, 0.6 s | The dark patch, symbols in it | Rest of the city lit, a stepped edge | Patch stays | Blueprint thinner inside the patch; STEP back | The rest |

In shot 5 it ends where it stood: the rules have not moved it.
**A TRUCK** loses two steps more: at shot 3 its engine stalls, headlamps die; at shot 4 they flicker and fail.
**A SCOUT** finds nothing in the dark: it walks over the sticker with its torch beside it.

## Second or third trap of the turn: on the map, 0.8 s
Sticker pressed (0.1); blocks go dark in rings, two blocks out (0.1-0.6); symbols blink off and on, one shade deeper (0.6-0.8). No beads: nobody is held.
**While it lasts:** a unit that loses its step turns its torch instead of standing still. **When it ends:** lights come back all at once with one flicker, 0.3 s, inside a step.

## 5. Repeats and skips
The most common opening: 7 of the 15 first traps in the recorded raids. So 3.4 s only the first time in a raid; after that 2.2 s (shots 1, 2, 4, 6). A press ends it. Reduce motion: dark patch, torches on.

## 6. Build list
**MUST**
1. Light: the front runs in block steps from the trap toward the frame's units, timed to arrive 1.2 s in, however far the trap is.
2. Light: torches start at a cue (`dark_reached(unit)` + 0.3 s), not when the camera is near.
3. Light: shot 3's floor: windows and signs off, haze down, symbols untouched.
4. Acting: one feeling step; the head goes with the torch.

**NICE** effects: beams cut by rain. **NICE** acting: truck stalls.
**Reused:** `_spots`, `dark_front`, `sign_dark`, torches.

## 7. Open rule questions
- On a free COMMANDER it silences it (RADIO SILENCE, no name). Default: its aerial light goes out, no other beat.
- Two that touch join (CITY BLACKOUT, no name). Default: the second plays short.

## 8. Checks
1. Stopped at 0.9 s: can they say from which side the dark comes?
2. Is the picture at 1.35 s darker than any other in the raid, with every symbol still found within a second?
3. No torch is lit before the lamp overhead is out.
4. "What does it do to them?" - "They go slowly, they see nothing." Not "they are caught".

## 9. Test entry
Close: `raid_dark.json`, open at 0, show 1; its slow steps 2-3. On the map: `raid_first.json` 16 to 17 with the close look already used. Near trap: `raid_first.json` 27 to 28.
