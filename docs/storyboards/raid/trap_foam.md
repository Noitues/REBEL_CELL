# FOAM alone
Drawn: `trap_foam.jpg`. Facts: `raid_drop.json` frames 1-3. Metres = picture width.

## 1. Idea
A crowd walks over a quiet crossing and the road comes up round it. The player feels weight: many legs, one white mass, nobody moves. At the end they know who is held and for how long.

## 2. From and to
**From:** map; the player presses the FOAM sticker while units stand in its reach (its corner and those beside it). **To:** map, foam lumps on those corners, beads under each held symbol, STEP ready. **Carries across:** the foam that swells in the close look is the foam that lies there on the map.

## 3. Today
`turn.avi` 3.6-7.0 s, `RaidBoardEffects._spill`, `Hits`. Good: the burst, the dark hollow round a unit.
- The sticker stands upright in front of the victim while the camera lands.
- Beads show with the burst, before foam reaches anybody.
- 2.6 s of hold on foam that no longer changes, and units that tremble without end.
- Held foam is brighter and larger than anything that follows (look sheet 2).

## 4. Shots: first trap of a turn, 3.2 s
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | Press. The sticker answers at once: pushed flat onto the road, the crowd on it | Map to 260 m, smoothstep; aimed at the largest group in reach | Sticker, then the red symbols on it | Lamp pool on the crossing | none | Sticker flat, units over it; blueprint out by 0.5; STEP to 35 % | Shops, rain |
| 2 | 0.6-0.7 | One breath | Dead still | Feet on the sticker | Shells lightest | none | none | All |
| 3 | 0.7-1.1 | Foam breaks out under the middle unit: up, then out | Knock 9 px | Up with the crown, out with the ring | White 2 frames, then lit foam | Burst, flung lumps | Sticker peels | Beads wait |
| 4 | 0.9-1.4 | The front reaches the nearest units first; each is stopped in its step | Still | From unit to unit, outward | City -45 % (`hush`) | Foam knee high on each | Beads on each unit as foam touches it | Lumps settle |
| 5 | 1.4-2.6 | All pull once, half of them once more, weaker; then still | 260 to 250 m drift, stops at 2.2 | Legs, then beads | Foam falls from lit to body tone, at most 80 average: it has set | Foam stretches once, cracks | Beads | Everything from 2.2 |
| 6 | 2.6-3.2 | Out | To map, 0.6 s | The white patch and the symbols in it | City back over 0.6 s | Lumps stay | Blueprint, STEP back | The rest |

## Second or third trap of the turn: on the map, 0.8 s
| # | Time | What happens | Eye |
|---|---|---|---|
| A | 0.0-0.1 | Sticker pushed down, 0.85 of its size | Sticker |
| B | 0.1-0.5 | It peels; lumps swell from its corner along the streets it reaches | Outward |
| C | 0.3-0.8 | Each symbol jolts as foam reaches it, beads pop on | Symbols |

No camera, no hush, no flung lumps. The next press counts from 0.1 s.

## 5. Repeats and skips
About one FOAM a raid. First close FOAM of a raid 3.2 s, later ones 2.3 s (shot 5 ends at 1.7). A press jumps to the end of shot 6. Reduce motion: map, lumps, beads, no camera.
A truck sinks to its axles, its wheels spin twice and spray foam back.

## 6. Build list
**MUST**
1. Camera and timing: the `strike` cue list (pressed, landed, burst, reached(unit), set, leave) on FLASHOVER's cue player; hold length per repeat.
2. UI: the sticker flat on the road under the units; beads on `reached(unit)`, not on the frame.
3. Light: foam falls to its body tone as it sets; `hush` held until the leave.
4. Acting: one pull, one weaker, still (shared with `unit_signatures`).

**NICE** effects: foam higher against each unit than between them; truck wheels spray.
**Reused:** burst, lumps, hollows, hit light, knock.

## 7. Open rule questions
- Holds run to 17 steps but only 6 beads are drawn. Default: up to 6 beads; from 7 on, one bead with the number in it.
- FOAM with a truck also shuts its corner to others (TAILBACK, a combo without a name). Default: plays as plain FOAM.

## 8. Checks
1. Stopped at 0.65 s: can they point at who is about to be caught?
2. Do beads appear on the near unit before the far one?
3. Is nothing moving but rain at 2.4 s?
4. Map version: can they say how many symbols were caught?
5. In grey at 320 px the units are found within a second.

## 9. Test entry
Close: `raid_drop.json`, open at frame 1, show 2. Map: the same with that turn's close look already used (`raid_hits_mock` `--only=FOAM --afar`). Scout alone: `raid_turn.json` 10 to 11. Truck: `raid_hand.json` 16 to 17.
