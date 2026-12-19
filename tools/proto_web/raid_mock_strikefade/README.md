# Mock Q: Strike and Fade

A small browser mock of the raid. Open `index.html` from disk. Spec: `docs/design/raid_breach/MOCKS.md`, "Mock Q round 2".

## How to play
1. The site falls in the end. Burn the five evidence files before the first squad gets there. 5 evidence burns a turn, never faster.
2. **Files.** Each file that is not fully burned costs what it says. Click a file to burn it now; change at any time. The file the corp wants costs more.
3. **Plan.** Place 4 quiet tricks on the streets, keep 2, pick 3 plays. Start.
4. **Every turn** arrows show what each squad does next: orange walks, pink chases. That is exact.
5. Give each cell one order: **Move**, **Strike quiet**, **Strike loud** or **Lie low**. For a strike, click the target, then where the cell
   fades to. Targets say what the strike does, rings say what happens there: unseen, found, chased or caught.
6. **END TURN.** Evidence burns, then the corp moves.

Keys: 1-4 pick a cell, M move, Q quiet, L loud, W lie low, Z undo, Space end turn (again to skip the corp's walk), X wait until something changes, Esc cancel. Click a squad to see its route.

## Rules
- **The raid ends** when one squad reaches the site, or when every file is burned.
- **A place works once.** A cell that strikes burns the place it struck from: no cell can stop there again. The nearest free squad within
  1 street leaves its route to search it, and finds any hot cell within 2 streets.
- **Hot and hunted.** A strike makes a cell hot. A hot cell cools when it lies low, or after 2 turns (quiet) or 3 (loud) out of sight.
  While a squad sees it, stands beside it, saw it enter a courtyard or has its trail, it is hunted: it cannot cool or strike. Cold cells are never found.
- **Chase.** A squad sees 3 streets along a straight line. It chases the nearest hot cell, 2 streets a turn, for at most 4 turns a raid
  (pink dots), then runs back to its route. Three or more squads on one junction send half. Caught: the cell is out and the Roster gains 10.
- **Strikes** leave evidence in the file that burns now. GUNNER pins, a hunter for longer. SAPPER closes a street (one at a time, each street once a raid).
  HACKER hides cells and blinds squads. FIXER calls squads up to 2 streets away. A loud strike works once on each squad; its name then stands beside the squad.
- **Tricks.** Each fools 2 squads, and no squad falls for the same kind twice. False closure: squads go round it if that is at most 2 streets longer;
  your cells cannot pass it. Jammed light: 1 turn. False address: a squad one street away checks it first.
- **Squads.** Patrol. Tracer: follows a cell that struck within 3 streets. Drone: enters alleys, sees 2 streets round corners.
  Riot truck: ignores closures and car fires. Analyst: finds the evidence of each burned place it enters a second time.
- **Events,** shown 2 turns ahead: a bridge shuts or a curfew doubles sight, a second column enters, the corp wants another file.
- **Plays.** One use each, one a turn, on top of the orders.

## Files
- `sim.js` rules (deterministic, seeded), with all numbers in `LEVERS` at the top. `index.html` the page. `node_api.js` `Game` with `state()`, `legal()`, `apply()`, `help()`.
- `check.js` rule tests and the page on a stub DOM: `node check.js`, exit 0 = pass.
- `bal.js` the bots and the spec's seven checks: `node bal.js --deals 60` (about 2 minutes, 3 processes). Try other numbers with `--set "{\"PATIENCE\":5}"`.
