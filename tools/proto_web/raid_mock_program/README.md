# Raid Mock J: Program Table

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]`. Balance table: `node bal.js [deals] [bestTries]` (about 2.5 minutes at 12 / 4). All tuning numbers are the LEVERS at the top of `program_sim.js`.

1. The site always falls; the cell scrubs evidence on its own (10 evidence, one per 8 ticks, no button). When the first corp unit reaches the site, the unscrubbed evidence comes off integrity. The red CORP ETA marker shows when that happens with your program as it stands, and what you would lose.
2. At each of the 3 pauses (one per squad) click an operative, then a block rooftop on the board: it acts on the 4 streets around that block (drawn in its color). No street cards: the four operatives are the whole toolkit, and nobody ever dies.
3. Program each operative: click a cell (priority IF / THEN checked first, then main IF / THEN / ELSE), then pick a chip from that operative's own set. Free reprogramming at every pause; U undoes the last edit.
4. The corp decker hacks the table (FREEZE a cell, SWAP an action for a glitch, INVERT a condition). The next pause's hacks are shown ahead of time; HACKER and FIXER can each patch one (they idle for the first ticks of the run).
5. Press Run (Space). During playback the cell that fired lights up, the street shows the effect with its ticks, and the log names the operative, row and cell. Chain operatives with IF ALLY ACTED (HACKER jams, then GUNNER pins the jammed unit for a combo).

Balance (`node bal.js 12 4`, evidence lost of 10): random 6.75, greedy 3.50, smart 2.25, best found 1.92 (reaches 0 in 1 of 12 deals).
