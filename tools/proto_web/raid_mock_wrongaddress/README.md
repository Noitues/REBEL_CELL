# Mock R: Wrong Address (round 2)

A small browser mock of the raid. Open `index.html` from disk. Spec: `docs/design/raid_breach/MOCKS.md`, "Mock R round 2".

## How to play
1. The corp knows the district, not the building. One building is yours. **Pick another to take the fall: the frame.**
2. **Every turn** the corp asks about one trait. Pick what it hears: the truth, or a lie. Each answer lists everything that follows this turn.
3. Telling **the same story again** is free and adds support. Two support and a lead is **backed**: the corp stops asking.
4. One **crew move** a turn helps: dress a building, plant proof at the frame, jam a team, hold a question back.
5. **END TURN**. Teams drive to the buildings that fit (lit).

Two ways out, both clean:
- **The case is complete**: all six leads backed, all fit the frame, and your building does not.
- **All evidence is burned.** 9 burns a turn.

If a team searches your building the site falls, and the evidence left sets the penalty.

Keys: Q W E answer, 1-4 crew move (again for loud), 5 move the frame, Z undo, Space end turn (again to skip), Esc cancel.

What to look for:
- A frame that differs in one or two traits needs few lies. If it is the only building left, the teams get there before the case is done.
- Never change a story lightly. Change the frame instead: leads that fit the new one count at once.
- Plant under a fresh lie. The weakest lead is the one that gets checked.
- A dressed building keeps the list from running dry. Backed leads can no longer be dressed for.

## Rules
- **Lies** leave 6 evidence the first time. **A new story** about a trait leaves 14, and the corp checks that trait. No answer = the same story, or the truth.
- **Checks.** The corp learns the truth about a trait, for good. A lie it catches leaves 14 evidence. It checks its weakest lead (least support, then
  the newest; backed ones last) once a turn at most, when nothing fits or when a team finds an empty building (backed leads are safe from that).
- **Questions.** Of the three at hand the corp asks the one that splits its list best, and what it has checked last.
- **Teams** (four) drive 7 steps a turn to the nearest suspect no other team has, and search it the next turn. With no suspect they go door to door.
- **The frame searched early**: the case breaks, its leads fall to 1 support, every team loses a turn. Moving the frame leaves 10 evidence.
- **Crew**, quiet / loud, evidence in brackets. Dress: 1 / 2 traits of another building (12 / 18); a look that fits adds support at the frame.
  Plant: 1 / 2 support for a lead that fits the frame (2 / 4). Jam: a driving team loses 2 / 3 turns, once per search (3 / 5).
  Hold back: the corp asks its next best question / you choose the question (3 / 5).
- **Rivals** searched: every team loses a turn. **Friends** searched: 8 evidence.
- **Over 100 evidence** the corp finds a trace: one truth.
- **Complications**, two a raid, shown 2 turns ahead: an informant, an auditor, an extra team, a blackout.

## Files and levers
All numbers are in `LEVERS` at the top of `sim.js`. Try others with `node bal.js --deals 24 --set "{\"SPEED\":4}"`.
- `sim.js` rules (deterministic, seeded). `index.html` the page. `node_api.js` `Game` with `state()`, `legal()`, `apply()`, `preview()`, `text()`, `help()`.
- `check.js` rule tests and the page on a stub DOM: `node check.js`, exit 0 = pass.
- `bal.js` bots and the seven checks of the spec: `node bal.js --bots all` (60 deals, half a minute); `--from 201` for deals the tuning never saw.
