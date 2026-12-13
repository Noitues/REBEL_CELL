# Raid Mock E: building under siege

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]`. Balance explorer: `node bal.js [N]`.

1. A side cross-section: 6 rooms, 3 breach points outside (lobby door, garage shutter, roof). Every door shows its HP, every room its systems with power bars, every unit its HP. Red dashed lines show the route each corp unit will take (cheapest doors).
2. The game pauses every 5 ticks (command beat) and at the start of each of 3 waves. While paused: click a crew member, then a room to send them (1 tick per room); use + / - on the power panel (6 bars, max 3 per system, a crew member in the power room adds a 7th). Continue (Space), Skip to next beat, or pick the speed.
3. Systems: TURRET (lobby, ATTACK), DOOR LOCKS (HEAL doors, DEFEND), MED BAY (upper floor, HEAL), JAMMER (roof, STATUS). The matching operative standing in the system's room boosts it (MANNED).
4. Every hit shows its number and the counter: DEFEND > ATTACK > HEAL > STATUS > DEFEND (x2 on a win, x0.5 on a loss). Doors count as DEFEND: ATTACK units are resisted (x0.5), STATUS units tear them (x2).
5. A corp unit alone in the server core pulls 3 ticks, then escapes with 1 intel (5 intel; 0 = site falls). Between waves doors and crew recover. Hold through 3 waves.
