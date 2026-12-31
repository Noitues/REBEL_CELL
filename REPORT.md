# Reports of helper 1 (group raidend), newest first

This file lies on `claude/helper-1`, not on a films branch: this session may push to `claude/helper-1` only. Films go to the designer directly.

## 2026-12-31: port of the raid's rules, slice 3: roadblocks and gates

- **Done:** roadblocks while planning and while they walk, those the MARKET throws, those of a SAPPER and the moves of a GUNNER in the last raid, moving them, STEEL GATES, taking back, why not, SPILL, SLAMMED SHUT, GATE JAM, what each act bought.
- **Against the browser:** 129 raids, 11,041 moves, 0 differ. Refused moves (with their words) and moves taken back count too.
- **Mended from slice 1:** a raid's map was never freed.
- **Your ruling on reports:** I may push to `claude/helper-1` only, so this file stays here. Please watch this branch.
- **From runend:** finding a raid's streets once took 7.5 s in a rare case; it goes to the worker too.
- **Next:** slice 4, the five traps.

## 2026-12-31: port of the raid's rules, slice 1 (and looking ahead, which was slice 2)

- **Done:** who comes and when, what the crew brings, posts, the walk step by step, rounds, evidence, STAY BEHIND, the end, the places of the last raid, lasting works in their way. `RaidB` is the door, `RaidBState` the raid. No piece can be placed yet: that is slice 3.
- **Against the browser:** 129 raids, 2,560 moves, 0 differ, compared after every move with when each unit will arrive. Six of them are committed (`tests/unit/test_raid_b_raid.gd`, 3 s).
- **Speed:** a look ahead takes 1.4 ms on average, 9 at most. A worker does it, on a copy with a map of its own (PORT_PLAN 5); built with slice 9.
- **Rulings taken in:** `ProtoRng` and `ProtoNum` unchanged, `RaidBDice` over them. runend knows about `aim`, `orders`, `ahead` only from you.
- **Found:** `raid_rules.js` read alone burns 8 and 4 percent for STAY BEHIND; `joined.js` sets the designer's 10. The game has 10. Anybody who takes numbers from `raid_rules.js` alone gets the old ones.
- **Merged in:** hub ae68bcf99, runend 5bb1202e0.

## Before that

- `03c340b4b`: the HQ's fall. Since batch 9 nearly the whole city lit up as ours; `set_wide_front` has an option `rest` (default true, winning unchanged), `HqLost` and `HqCaseFile` (group end's file) pass false.
- `7c2003bcf`: the test of the nine endings.
- Not mended: Godot can abort at exit while `CityMeshes` is still building (`GDScript::_tell`), seen once.
