# P3 Resume into any mode: EXACTLY HERE
> **Changed by ruling 4 (no cut anywhere): the shots, the cover and the load of this board are replaced by `doors_takes.md`.** The rest stands.

Sheet: `P3_resume.jpg`. The way down is A4 or A5; this board is about the last half second and about being exact.

## 1. Idea
The screen that comes out of the haze is the one that was left: same cards, same wheel, same place on the page. The player needs one breath to remember, and gets it without having to ask for it.

## 2. From and to
- **From:** full haze (A4 or A5, beat 3).
- **To:** the mode as saved. **Carries across:** block for city modes, photo for run modes.

## 3. Today
The film quits and continues in the first turn of a fight: wheels, HP, cards and RAM come back exactly, and nothing is dealt again. The way there is wrong: wireframe jack, a tile dissolve that shows both pictures at once, and then the fight on a black ground for about 2 s until its building appears. Other modes were not filmed; what may play again there (typing, stamps, stickers) is to be checked page by page in the build.

## 4. Shots: the last 0.6 s, per mode
Order in every mode: **place, person, then the thing to press.** Everything stands at its rest; nothing that was already done is done again.

| Mode | Comes by | 0.00-0.25 the place | 0.25-0.45 the person and state | 0.45-0.60 focus | Never plays again |
|---|---|---|---|---|---|
| City | A4 | our block, slant | Heat line, crew | what was selected, else what is due | ring and tint of the last site |
| Street | A5 | street from this corner | photo at its stop | next room | the dive |
| Fight | A5 | both wheels at their angle | HP, block, RAM, planned cards | first playable card | dealing, start banner, enemy entrance |
| Reward | A5 | the room | the offer, all cards open | first card | VICTORY, drop |
| Mainframe, rest, workshop | A5 | the room | goods, sold ones gone | first that can be paid | page entry |
| Terminal event | A5 | the sheet lies there | text complete | first answer | typing |
| Run end | A5 | terminal | result, photo as it ended | CONTINUE | sticker slap, stamps |
| Raid: posts, plan | A4, then the tilt (F2, short) | straight down, same frame | posts and pencil lines as drawn | the last touched post | red route writing on |
| Raid: walk | as above | same turn, same frame, standing | units, fires, foam as they are | STEP | any step already walked |

Camera: `land`, 0.6 s, at most 6 % of the width; rooms and fights do not move at all, the haze only opens. Light: the thing to press is the last to reach full light. Quiet: ticker, sweeps, idle life start 1 s after arrival.

## 5. Repeats and skips
Every session. A press in the 0.6 s shows the whole screen and, on a control, acts. Reduce motion, headless: whole screen at once.

## 6. Build list
- **Data:** MUST 1: a flag `resumed`, given to the arriving scene once (as `take_street_entry` is), so that each page shows its end state. MUST 2: a table test: for each phase above save, reset, resume, save again: both files equal but for `saved_at`; and nothing is written during the edge. MUST 3: the same test twice in a row (quit, continue, quit, continue).
- **UI:** MUST 4: the end state per page: fight, reward, event, shop, run end.
- **Raid:** MUST 5, later: the walk is not in the saved game yet. Needed: seed, orders, turn, step. Owner: group "cityraid" with the raid agents. Until then the save lies before the walk, as today.

## 7. Open questions
1. Quit during the raid's walk: exact step, or back to the plan? Exact step cannot be used to try again; the plan could. **Default: exact step.**
2. Undo and rewind after a resume: checkpoints are in the save or they are not; the edge does not add any. **Default: as the tests hold today.**

## 8. Checks
1. A picture before quitting and one after resuming, laid over each other: only idle life differs.
2. Nothing appears late: the building behind a fight is there in the first clear frame.
3. For each mode the first press after arrival is the one they would have made before.

## 9. Test entry
`doors_lab.tscn -- --edge=P3 --mode=city|street|fight|reward|shop|event|rest|end`; raid modes when they can be saved.
