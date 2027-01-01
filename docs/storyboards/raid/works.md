# OUR WORKS: DEAD END, STEEL GATE, ONE WAY, RUBBLE, GRIDLOCK
Drawn: `works.jpg`. Facts: `raid_works.json` (all five), `raid_middle.json` 69-73 (rubble). Metres = picture width.

## 1. Idea
What we built in earlier raids pays out quietly: the city itself is on our side. Works are places, not events. Only the gate acts; the others get one small sign at the moment they cost somebody a step.

## 2. From and to
**From and to:** map, during a step. **Carries across:** each work's own shape, the same in planning and in the raid.

## 3. Today
`works.avi`, `RaidBoardWorks`. Clear on the map: gate posts, rubble, lime arrows, walls. The gate slides in 0.6 s with no weight. Nothing happens when a unit climbs rubble, waits in a gridlock or meets a gate: it stands like a held one, without beads.

## 4. Shots
### STEEL GATE shut at them: map, 0.6 s
| # | Time | What happens | Eye | Effects and marks |
|---|---|---|---|---|
| G1 | 0.0-0.1 | Press on the open gate; its two bars light lime | Gate | none |
| G2 | 0.1-0.35 | Leaves run together, slow then fast, and meet | The gap | Knock 3 px at the meeting, sparks along the ground |
| G3 | 0.35-0.6 | Units beside it jolt back, lime beads if held; other ticks swing (as `roadblock` A2) | Outward from the gate | Beads, ticks |

The gate's second street shuts with the first, 0.1 s later. Opening: the same backwards, 0.3 s, no knock.

### STEEL GATE broken by a truck: close look when it is the turn's first break, 3.2 s
`roadblock` B, cue for cue, with two changes: the truck needs 6 steps, so the leaves are bent further by every blow before it (map: the bars bow, step by step); and at the crash they do not burst: one leaf is torn off and carried on the plough for a length, then falls flat with a long ring of sparks.
Eye: the leaf on the plough. End: posts standing, one leaf hanging, street open. The other street of the pair stays shut.

### The quiet four: map, inside the step
| Work | When it matters | What is seen | Eye |
|---|---|---|---|
| RUBBLE | A unit starts over it (3 steps) | The symbol goes to a third, two thirds, the end of the street, a dip at each stop; stones roll. From close: hands and feet, truck rocks axle by axle | Symbol part way along |
| GRIDLOCK | A unit comes to one of its corners (2 steps) | It stops among standing cars, one car's lights blink at it once; goes round them on the last step | Car lights |
| ONE WAY | A unit's way is changed by it when it is built, never during a raid | Nothing. The lime arrows are the whole message | none |
| DEAD END | The same | Nothing. A truck passes it without a look | none |

Cut: a truck that tries the DEAD END, a unit that reads the ONE WAY sign. The rules never bring them there.

## 5. Repeats and skips
Gate: shut once a round at most; broken perhaps twice in a campaign. Rubble and gridlock: many steps in raids that have them, so 0 s extra. A press ends the gate's film. Reduce motion: shut or open at once; a symbol in rubble stands part way.

## 6. Build list
**MUST**
1. Effects: gate leaves with a curve (0.25 s, fast at the end), knock and sparks at the meeting.
2. Marks: a symbol and model stand part way along the street while they climb (`smash` on a street in `works.rubble`: today it is drawn at its corner).
3. Effects: a torn leaf as a piece the truck carries; bent leaves by steps left.
4. Data: steps left at a gate or rubble (`smash_left`, as `roadblock`), steps left in a gridlock (`u.jam`: not in the frames today).

**NICE** acting: climbing poses. **NICE** effects: rolling stones, car lights in the gridlock.
**Reused:** gate, rubble and arrow meshes, `roadblock`'s cues, ticks, beads, sparks.

## 7. Open rule questions
- Does a broken STEEL GATE count as "a roadblock breaking" for the close look? Default: yes, first break of the turn.
- A gate shut on two or more units holds them 4 steps (GATE JAM, no name). Default: as G3.
- Is the gate whole again in the next raid? The words say it "starts every raid shut". Default: yes, repaired, no film.

## 8. Checks
1. Shut gate: can they say who was stopped, without beads?
2. In rubble: can they tell climbing from being held?
3. After a gate breaks: "which way is open now, and which is still shut?"
4. Nothing on the board draws the eye to a DEAD END during the walk.

## 9. Test entry
Gate opened: `raid_works.json` 0 to 1; shut: 10 to 11 (nobody near). **Missing:** a gate shut on a crowd, a gate broken by a truck, a stop in a gridlock; `export_fixtures.js` needs one raid for each. Rubble: `raid_middle.json` 69-73.
