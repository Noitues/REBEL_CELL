# Mock R: Wrong Address

A small browser mock of the raid. Open `index.html` from disk. Spec: `docs/design/raid_breach/MOCKS.md`, "Mock R".

## How to play
1. The corp knows the district, not the building. One building is yours. Evidence burns 5 a turn. When a team searches your building the
   site falls, and what is left sets the penalty. At 0 you vanish clean.
2. **Every turn** the corp asks about one trait. Pick what it hears: the **truth** (free) or a **lie** (evidence: the number is on the
   button). Point at an answer to see which buildings stay suspects and where the teams would drive. The next two questions are listed.
3. The lit buildings are the suspects: they fit everything the corp believes (the six cards). With 6 or fewer, the teams drive.
4. When **nothing fits**, the corp throws out one lead: the one it can do without best (the card marked "doubted first"). Point at a card to
   see which buildings come back. A lie thrown out costs 6 evidence and that source tells the truth from then on. A truth thrown out is free.
5. **One crew move a turn**, on top of the answer: jam a light, phone in a tip, dress a building, move the source.
6. **END TURN**, and watch them drive to the wrong address.

Keys: Q W E answer, 1-4 crew move (again for loud), Z undo, Space end turn (again to skip), Esc cancel. Click a building to read it.

What to look for:
- The truth is free, and it often points somewhere else too. Lie when it counts.
- A far suspect buys more time than a near one. The river has two bridges.
- Prepare the second story before the first one breaks: dress a building so it fits when the corp throws out the lead it doubts first.
- A lie can make the corp throw out a true lead.
- The dots on a card count the questions about it. From the fourth on, a truth is checked: never doubted again. Six checked and the corp is sure.

## Rules
- **Suspects** fit every lead and were not searched. The corp never looks at your marks: lies, friends and rivals look like any other to it.
- **Teams** (two) drive 5 steps a turn to the nearest suspect no other team has (ties: lower building number) and search for 2 turns. If the
  building drops off the list they leave. With more than 6 suspects they wait.
- **Lies** cost 1 the first time the corp asks about a trait, 1 more each time it asks again. No answer = the truth.
- **Doubt.** The lead whose removal brings back the most buildings goes; ties: the newest. Checked leads never go. A true one is asked again next turn.
- **Sure.** With all six leads checked the teams drive twice as fast and need no search.
- **Crew** (quiet / loud). Jam: a driving team stands still 2 / 5 turns, once per search. Tip: one team / every team goes to a suspect you pick.
  Dress: change 1 / 2 traits of another building, not height, river bank or a checked trait. Source: swap today's lead with the next / the corp
  hears nothing today.
- **Rivals** searched while the corp holds 3 or more leads: every team stops for 3 turns. **Friends** searched: +8 evidence.
- **Complications**, two a raid, shown 2 turns ahead: an informant, an auditor, a third team, a blackout.

## Files and levers
All numbers are in `LEVERS` at the top of `sim.js`. Try others with `node bal.js --deals 24 --set "{\"SPEED\":4}"`.
- `sim.js` rules (deterministic, seeded). `index.html` the page. `node_api.js` `Game` with `state()`, `legal()`, `apply()`, `preview()`, `text()`, `help()`.
- `check.js` rule tests and the page on a stub DOM: `node check.js`, exit 0 = pass (a few seconds).
- `bal.js` nine bots and the feel checks: `node bal.js --deals 10` (about a minute; 60 deals take six); `--from 61` for deals the tuning never saw.
