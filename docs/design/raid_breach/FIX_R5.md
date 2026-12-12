# Breach prototype fix list R5 (designer 2026-12-12: roads are two real lanes)

Folder: `tools/proto_web/raid_breach/`. Rules: `BREACH_SPEC.md` section 0. Every number in LEVERS.

1. **Two-lane roads** in all four layouts (match the approved plates: roads 2 cells wide, alleys 1, overpass 2 if it
   fits). Keep the block shapes; the board may grow (about 14x14). Perches, intel spots and entries move with it.
2. **Routes** are authored on one lane per route (alternate lanes between routes where it reads well).
3. **Lane change rule**: a unit whose next route cell holds a live wall steps into the adjacent cell of the other
   lane of the same road when that cell is open (no wall, on the road), then continues along its route in that lane
   (shift the remaining route over by one lane). Otherwise it attacks the wall as today. Deterministic tie-break by
   unit id. Never leaves the road; never takes an alley it may not use. Show the shifted path in playback.
4. **Stacks** may stand in either lane; a DEFEND stack blocks only its own cell.
5. **Balance**: rerun mc.js; keep best-bot clean holds near 63-67 % per Heat and falls under ~15 %, adjusting HP
   multipliers or wall values only. Paste before/after per Heat (planner and smart).
6. `checks.js`: lane change happens when the lane is walled and the other lane is open; two DEFEND stacks seal a
   road; routes legal on every layout; existing checks updated for the new grids. `node checks.js` exit 0.
