# Mock Q: Strike and Fade

A small browser mock of the raid. Open `index.html` from disk. Spec: `docs/design/raid_breach/MOCKS.md`, "Mock Q".

## How to play
1. The site falls in the end. Burn as much evidence as you can before the first squad gets there. It burns 4 a turn, never faster.
2. **Plan.** Place 6 quiet tricks on the streets and watch the dotted routes change. Pick 3 plays. Start.
3. **Every turn** arrows show what each squad does next: orange walks, pink chases. That is exact.
4. Give each cell one order: **Move**, **Strike quiet**, **Strike loud** or **Lie low**. For a strike, click the target, then where the cell
   fades to. Each fade ring says what happens there: unseen, how many squads chase, or caught.
5. A cell that strikes is **hot**: 2 turns after a quiet strike, 3 after a loud one. Squads that see it chase it. A hot cell that nobody is after goes cold when it lies low.
6. **END TURN.** Cells with no order lie low. Evidence burns, then the corp moves.

Keys: 1-4 pick a cell, M move, Q quiet, L loud, W lie low, Z undo, Space end turn (again to skip the corp's walk), X wait until something changes, Esc cancel. Click a squad to see its route.

What to look for:
- Wait for squads to bunch at a light or a false address, then strike the whole junction loud.
- Strike from an alley or a yard: nobody but a drone sees you there.
- A squad falls for a trick in full once, then at half. Spend the first time well.
- With an analyst on the streets, do not leave scenes on its route.

## Rules
- **Tricks (planning only, no evidence).** False closure: squads go round it if that is at most 3 streets longer; otherwise they drive past
  it, so nothing ever seals. Jammed light: holds each squad 1 turn, once. False address: a squad one street away checks it first, once.
- **Turn order.** Your orders, then: cells with no order lie low, evidence burns, squads move in the order of their number, timers run, events and
  new squads arrive. At 0 evidence the cells vanish before the corp moves. One squad on the site ends the raid.
- **Strikes.** Quiet hits one squad or junction, loud hits everyone there for longer and leaves more evidence. Numbers are on the buttons.
  GUNNER pins. SAPPER blocks a street (one at a time, each street once a raid; its smoke hides you). HACKER blacks out a junction
  (squads stop and lose sight, and cells in the dark cannot be seen). FIXER calls squads away.
- **Braced.** A squad that was held cannot be stopped again until it takes a step.
- **Sight and chase.** A squad sees along a straight line of streets, up to 3. It chases the nearest hot cell 2 streets a turn, for at most
  4 turns a raid (pink dots), then walks on by the shortest route. Reaching a hot cell identifies it: the cell is out and evidence goes up.
  Cold cells are never found.
- **Squads.** Patrol. Tracer: follows a cell that struck within 3 streets, seen or not. Drone: enters alleys, sees 2 streets round corners.
  Riot truck: ignores false closures and car fires. Analyst: each scene it passes counts again.
- **Events.** Two a raid, shown 2 turns ahead: a bridge shuts, a second column enters, a curfew doubles sight.
- **Plays.** One use each, one a turn, on top of the orders.

## Levers
All numbers are in `LEVERS` at the top of `sim.js`, each with a comment. Try others with `node bal.js --deals 24 --set "{\"PATIENCE\":5}"`.

## Files
- `sim.js` rules (deterministic, seeded). `index.html` the page. `node_api.js` `Game` with `state()`, `legal()`, `apply()`, `help()`.
- `check.js` rule tests and the page on a stub DOM: `node check.js`, exit 0 = pass.
- `bal.js` six bots and the feel checks: `node bal.js --deals 60` (about 3 minutes, 4 processes).
