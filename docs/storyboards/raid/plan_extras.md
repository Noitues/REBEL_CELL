# plan_extras: DOUBLE UP, TRIPWIRES, gate, bridge
## 1. Idea
Four small tricks with the player's own things. Each is one gesture that looks like what it does: a second sticker under the first, a wire pulled tight, steel sliding, a street that stands up.

## 2. From and to
**Before:** planning, a trap or gate on the map; for the bridge: they walk. **After:** the same thing, changed for good to see; the red line true again if it had to change. **Carries across:** the trap, gate or bridge itself. The camera never moves.

## 3. Today
- DOUBLE UP, TRIPWIRES (`extras` frames 3-5): pink sticker carried to a trap; click; second sticker or wire is simply there. No contact.
- STEEL GATE (`works` 0-1, 11): the leaves slide, good, but both streets of the pair and the red line change in the same frame, and the flat bar on the map jumps.
- Bridge (`middle` 28-29): the street gets a hazard cross. No bridge rises; there is no model.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | press | DOUBLE UP or TRIPWIRES in hand; the traps that can take it stand full, all else steps back | Map, still | The few lit stickers | Streets at 25 % | none | Pink sticker at the pointer | Rest |
| 2 | DOUBLE UP, 0.0-0.3 | The pink one slaps on the trap, and turns into a second of its kind that slides out under it | Still | The trap | none | none | 0.18 slap, 0.12 slide to its place (`TWIN_AT`) | Rest |
| 3 | TRIPWIRES, 0.0-0.4 | A peg left, a peg right, the wire between them snaps tight and hums twice | Still | Left, right, centre | Wire flashes white 2 frames | none | 0.1, 0.1, 0.05, hum 0.15 | Rest |
| 4 | Gate, 0.0-0.45 | Press: both leaves slide; the second street of the pair 0.1 s later | Still | The pressed gate, then its twin | Lit bar on the leaves: lime shut, dark open | A little dust as they meet | Flat bar parts or joins with the leaves; one ring round both while pointed at | Rest |
| 5 | Gate, 0.5-0.9 | Their way answers, if it changes (roadblock, gate and bridge alike) | Still | Along the new line | Red moves alone | none | Shared piece B, as in `plan_place` 5 | Gate |
| 6 | Bridge, only while they walk, 0.0-0.4 | Both halves tip up; the road is a wall | Still, no knock | The bridge | Its two edge lamps go amber | Water drips, small dust | Glyph peels; 2 beads on it | Units |

The bridge then has beat 5 as well (0.4-0.8 s). Two steps later it drops back in 0.3 s and its glyph is crossed out: the least of what happens in that step.

One gesture, one place, no names, no words.

**Taking back in planning:** press the doubled or wired trap with the same card in hand: slides back, or the wire drops. **Refused** (trap of an earlier round, gate used up, too near to them, would seal the map): red slash.

## 5. Repeats and skips
DOUBLE UP once a round for a FIXER's crew that carries it (up to 9 a campaign); TRIPWIRES once a raid; a gate up to twice a round where one was built; bridge once each a raid, more with the HARBOR. All 0.3 to 0.9 s, never longer the first time. A press finishes. Reduce motion: end state.

Pause, HQ or crew panel: time stops, nothing is skipped.

## 6. Build list
- **World. MUST:** a bridge that opens: two faceted road leaves on the bridge streets of `features`, 0 to 1, in `RaidBoardWorks` beside the gate, same clock.
- **Marks. MUST:** piece B after gate and bridge.
- **Marks. MUST:** twin and wire with a state 0 to 1 (offset; pegs, then wire).
- Exists: gate leaves and their clock, `TWIN_AT`, `_wire`, slaps, slash.

## 7. Open rule questions
1. **The task speaks of raising a bridge in planning. The rules allow it only while they walk** (`why`: "Not now." outside phase run), and only when somebody is about to cross. **Default:** the rules stand; it is boarded here as a move while they walk.
2. A wire can be taken off in planning until START, never after. **Default:** as the rules; at START the pegs sink flush, like every fresh corner.
3. CUT OFF and LOADING TIME (bridge effects without a combo name). **Default:** no extra picture: more beads on the bridge; more sheets burn.

## 8. Checks
1. Three traps on the map: which is doubled, which is wired? At a glance, in grey.
2. Gate shown open and shut as stills: told apart at 320 px?
3. After the bridge: "the road stood up and they turned round".

## 9. Test entry
`raid_extras` frames 3-5 (DOUBLE UP, TRIPWIRES); `raid_works` frames 0-1 (open), 10-11 (shut while they walk); `raid_middle` frames 28-29 (bridge on street 75, with the HARBOR).
