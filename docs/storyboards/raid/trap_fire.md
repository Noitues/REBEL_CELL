# CAR FIRE alone
Drawn: `trap_fire.jpg`. Facts: `raid_middle.json` frames 31-36. Metres = picture width.

## 1. Idea
The crossing's moment, not a unit's: a parked car goes up and the way is shut. The player feels a door slam; the reward comes on the next steps, when the column stops before the fire and bunches.

**The rule decides the film.** CAR FIRE alone holds nobody and burns nobody: it shuts its corner (3 steps). Only on FOAM does it hold (FLASHOVER). A unit shown in flames here would lie.

## 2. From and to
**From:** map; the CAR FIRE sticker is pressed while units are on their way to that corner. **To:** map, the corner burning, STEP ready. **Carries across:** the smoke, which still stands over the corner on the map.

## 3. Today
No film of it alone; `turn.avi` 7.6-10 s shows the car. The close look aims at the nearest unit: in `raid_middle` 32 a truck 490 m off, too far to fit with the car. Flames fall to scraps after about 1 s though the corner stays shut 3-4 steps: on the map the fire must still say SHUT. Units waiting before it (eight at one corner, frame 36) look like held ones.

## 4. Shots: first trap of a turn, 2.6 s
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | Press; sticker flat under a parked car in the crossing | Map to 240 m, low | The orange sticker under the car | Normal night, car dark | none | Sticker flat; blueprint out | Street empty |
| 2 | 0.6-0.7 | One breath | Still | Car | none | none | none | All |
| 3 | 0.7-1.0 | It goes up: a hop, doors off, a column twice its length | Knock 5 px | Straight up | 2 frames white, city -50 % | Column, 6 pieces, smoke starts | Sticker peels | Road |
| 4 | 1.0-1.5 | Fire runs OUT to the mouths of the crossing, one after another, and stands up across each | Still | Round the crossing, mouth to mouth | Walls and wet road take the light | Front on the ground, a low wall at each mouth | none | Car burns low |
| 5 | 1.5-2.0 | It stands: no way through | Still | The wall across the way they come from | Fire at least 95 average | Flames 60 %, smoke leans | none | Everything else |
| 6 | 2.0-2.6 | Out | To map, 0.6 s | Smoke, then the symbols on their way | City back | Fire keeps its ring | STEP back | The rest |

A unit within 260 m is let into the picture's edge, which then widens to 340 m at most. It does nothing: nothing has happened to it.

## What it is for: the next steps, on the map
| # | When | What happens | Eye |
|---|---|---|---|
| S1 | A unit whose next corner burns ends its step | It stops facing the fire; its white tick folds from an arrow to a bar | Bar against fire |
| S2 | Others arrive | They close up behind it, touching | The clump grows |
| S3 | Last step of the fire | Flames sink, smoke thins, char stays | Fire going out |
| S4 | The next step | Ticks unfold; they go in the order they came | The front one |

Each lies inside the ordinary 0.45 s step. No beads: they are not held.

## Second or third trap of the turn: on the map, 0.8 s
Sticker pressed (0.1); one tall flame at the corner lights two blocks (0.1-0.4); it drops into a ring round the corner, smoke starts (0.4-0.8). No camera, no hush.

## 5. Repeats and skips
About one a raid. 2.6 s, later in the same raid 2.0 s (shot 5 goes). A press ends it. Reduce motion: burning corner on the map.

## 6. Build list
**MUST**
1. Effects: a "shut" fire: walls across the mouths of its corner that stand at 60 % until its last step (`left`), then sink. FLASHOVER's front curve, run outward.
2. Camera: a place shot. When nobody is within 260 m, frame the crossing and do not search.
3. UI: the tick as a bar for a unit whose next corner is shut (`closed_corners`). Same for JAM.

**NICE** effects: BONFIRE runs one block further by the same fronts. **NICE** light: smoke lit from below on the map.
**Reused:** car, column, smoke, scorch, knock, fire light.

## 7. Open rule questions
- A unit on the corner as it is sprung: the rules leave it free. Default: it stands before the flames without a reaction and leaves on its next step.
- Is the tick (their next street) something the player should see? It is drawn today. Default: keep.

## 8. Checks
1. "What did the fire do?" - "It shut the crossing." Not "it burned them".
2. At 1.8 s: is there fire across every street of the crossing?
3. Three steps later: can they tell a waiting unit from a held one?
4. Does the map fire still read as shut in its last step?

## 9. Test entry
`raid_middle.json`, open at 31, show 32 (close), then 33-36 for the queue, 37 for off again. Map version: `raid_first.json` 35 to 36.
