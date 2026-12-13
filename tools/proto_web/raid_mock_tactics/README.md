# Mock B: tactics raid (Into the Breach-lite)

Open `index.html` in a browser. 8 turns; hold the site and keep HQ above 0.
1. Click an operative, click a blue cell to move up to 2 cells, then pick an action (Shot 1, or the role action) and click a magenta target; its number is the exact result.
2. Corp intents are always drawn: dashed arrow = move, red line plus a number on a red cell = the hit, `HQ-1` = an intel pull, hatched cell = a unit arrives there next phase. Stun crosses an intent out; a push that crashes deals 1.
3. Undo (or Z) takes back your moves and actions inside the turn; End turn (or Enter) runs the corp phase in unit order.
4. Roles: GUNNER attack 3 in a line (3 cells), SAPPER barricade (blocks, absorbs 2 hits), HACKER push or stun, FIXER heal +2 or repair a barricade.
5. `node check.js [--sample]` runs the checks (determinism, undo, preview = result, balance bands). Tuning numbers are the `CFG` block at the top of `sim.js`.

Deviation from the mock text: barricade hp 2 (not 1) and HQ 6 (not 5), to land sensible play at 20-40 % wins.
