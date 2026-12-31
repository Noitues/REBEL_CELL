# Raids played by hand

Two rounds. **Second round (31 Dec), below, is how it stands now.** The first one (30 Dec, hub 156c17c8) follows as it was written.

## Second round: the same five raids after the changes

Films `bh2_<raid>.mp4` on `claude/helper-cityraid-films`, on the hub of batch 16, each to its end. The first round's are `bh_<raid>.mp4`.

| # | Now | Where to see it |
|---|---|---|
| 1, 2, 20 | Gone. The camera goes down on the press that springs the trap, never before. A test shows the board does not depend on the next frame. | two 7.3, hand 23.3 |
| 3 | Gone. CONTAINER leaves with the other cards. | extras 12-19 |
| 4 | Gone in these raids: STEP's corner is kept free, nobody who is caught stands under it. | hand 24-26 |
| 5 | Gone, in the whole game: the ring comes only after a key press. | all |
| 6 | The first piece can be taken after 1.5-2 s (was 4.5-5); a press during the opening shows all of it. | hand 1.5 |
| 7, 17 | Gone. The piece stays in hand; right click or its card puts it back. "hand" takes 26 s to the same step instead of 31. | hand 9-15 |
| 8 | STEP is there when the name is; a press goes on. The second time in a raid stays short. | two 9.9 |
| 9 | The report is three times as fast from the second raid of a campaign on; a press shows all. The first is as it was. | two 20 |
| 10 | No change. | |
| 11 | "0" where the dots are. | hand |
| 12 | More room at the right; the hand comes back only when the map is nearly there. | hand 19-23 |
| 13 | Gone. Up close the ring goes round the machine, and it goes with the press. | hand 23-26 |
| 14 | Gone. Whoever is not hit stands beside the container. | first 16.8 |
| 15 | Gone. What decides a raid is seen from close, then the camera goes straight to the door. | two 13-18 |
| 16 | Gone. Two large signs: KEEP and what it is; else KEEP NOTHING. No order, hand or crew. | two 28-31, stay 21-22 |
| 18, 19 | Gone. Below the card, beside the list. | hand 13.5, 4.1 |

Found and mended in this round: after the last event the camera went over the map to the door; REROUTE stayed in hand after STEP and kept the board
dim; tags of the held hung over empty ground at the door.

Still there:
- The five raids are recordings: what a wrong press does can only be tried with the live rules.

---

# A late, hard raid, 31 December

`raid_late.json`: the third raid of a campaign, recorded from `tools/proto_web/joined2` by `export_fixtures.js … late` (campaign seed 10).
Four in the crew, all five traps and the roadblock, three groups, a commander, 71 frames. Up to 22 of them in the streets at once. Film: `bh3_late.mp4`, 105 s.
It plays through; the crew lets the wanted site fall. No wait over 2.7 s.

What cannot be read at a glance, worst first:

| # | Film, second | What | Whose |
|---|---|---|---|
| L1 | 78.8, 94.1, 95.3 | Three and four kinds stand on one corner, and the next corner is 40 px on: TRUCK, TROOPER and BIKE lie over one another in one red band. A BIKE under a TROOPER shows one eye. The commander is in the same row and no larger than the rest. | Symbols (Walls) |
| L2 | 40.0, 94.1 | The small white number belongs to one kind on the corner, but stands between two symbols: it is not clear which one it counts. | Symbols (Walls) |
| L3 | 36-60, 94-97 | Violet = walks back the wrong way. Nothing on the board says so, and the violet of FALSE ORDERS is the same while BLACKOUT causes it too. | Symbols (Walls), orchestrator |
| L4 | 94.1, 96.4 | The yellow ring of who a trap reaches lies on the symbols it means and covers their edge. In a crowd one ring holds one and a half symbols. | Board (cityraid) with L1 |
| L5 | 8.0-34 | The red route runs through the crew's beacon (HEX) and its corner, which are drawn over it: the way looks broken there. **Mended: the beacon leans aside.** | Board (cityraid) |
| L6 | 22, 38 | The red ring with the number of the next group lies on a roadblock. **Mended: it moves off it.** | Board (cityraid) |
| L7 | 89.6 | In the close shot of a dropped container the road sticker of a trap that is only LAID lies under STEP. The rule for the sprung one does not cover it. **Mended the same day.** | Board (cityraid) |

Good: the lost corner of the plan, the fire, the blackout, the one-way street, whose turn it is, and the close shots are clear even at 22 units.
The dead click at 28.0 is the tool's: it clicked where the trap had been on the map while the camera was still low.

---

# First round, 30 December

Five recorded raids (hand, extras, two, stay, first) played with real mouse events on hub 156c17c8, before batch 10.
Tool: `tools/raid_board_lab/raid_by_hand.tscn -- --raid=<name>`. It moves the pointer, clicks, and logs each wait and dead click.

- **Seconds** are those of the films `bh_<raid>.mp4` on `claude/helper-cityraid-films`.
- **The raid is a recording:** each press shows its next frame. A wrong or refused press was not played.
- **Waits** include 0.35 s of the player's thinking. The tool never pressed to skip, so a wait is what a patient player sees.
- **first** was stopped at step 39 of 47; its end is not on film. **extras**: the dead clicks at 26-33 s were the tool's own mistake (fixed).

## 1. Wrong

| # | Film, second | What happens | Whose, and a way out |
|---|---|---|---|
| 1 | two 6.7-10.0, first 50.4-53.9 | After STEP the camera dives to a corner where nobody is and stays 3-4 s. The trap that can be sprung is off the screen. | View, `_look_ahead()`. It reads the recording's next frame, so it dives before the player has chosen; a live raid has no next frame. It also looks for the victim before the step is on the board, so it aims where the bike stood one step ago. Way out: dive on the press only. |
| 2 | hand 26.5, stay 8.0 | The same dive, to the right place. It gives away which trap the recording springs, and the trap moves 162 px under the pointer. | The same. |
| 3 | extras 14.5-23 | The CONTAINER card stays in the middle of every close shot, over a truck and over the word STAMPEDE. All other cards leave. | Mine, `_extra` in the view. |
| 4 | hand 26.5-29.5, extras 19-22 | Enemies stand under STEP in the close shot: the truck that is turned round is half hidden. | View: `event_safe` needs the corner of STEP kept free. |
| 5 | all, from the second STEP on | A thick lime ring round STEP after a mouse click, for the rest of the raid. It is the keyboard's focus ring. | Kit, `VinylSticker.set_focus_halo`: only after a key press. |

## 2. Slow

| # | Film, second | What happens | Way out |
|---|---|---|---|
| 6 | hand, extras, first 0-4.5; stay 0-5.1 | 4.5-5 s before the first piece can be taken. The hand and the crew still slide in when the order can be read. | Hand and crew in with the order. |
| 7 | hand 11-17, first 6-10.7 | After each placing the hand is empty. Four roadblocks are four trips to the card, 1.5 s each. | Mine: the piece stays in hand while there is stock; right click or the card puts it back. |
| 8 | extras 18.9-23.2, two 11.2-15.3, first 54.8-59.3, stay 8.5-13.0 | 4.1-4.5 s from the press to STEP for a named combo, each time, also the second WIPEOUT of a player who knows it. | Tell the player that a press ends it, or a shorter list from the second on. |
| 9 | two 18.0-24.5, stay 17.2-21.8 | 6.5 s and 4.6 s from the last press to NEXT. The report writes line by line. | raidend's; the lines could come faster after the first raid. |
| 10 | first 16.9-31.3 | A plain step is 0.7 s and feels right. No change. | |

## 3. Unclear

| # | Film, second | What happens | Way out |
|---|---|---|---|
| 11 | hand 20-33 | JAM is grey all along: no stock. In extras FOAM and CAR FIRE too. Nothing says why. | Mine: "0" where the dots are. |
| 12 | hand 23.0, 30.0 | The driven roadblock and the units' signs lie on each other, and under the hand at the top right. | View: more room at the right for the map. |
| 13 | hand 26.5-29.5 | A second yellow ring goes round empty asphalt, and a yellow arc stands at the screen's corner. | Whoever owns the ring round those who are held. |
| 14 | first 21.9-23.0 | The container lands and a trooper stands in the middle of it, as if on top. | Drops: the one who is held steps back from the box. |
| 15 | two 17.5-19.3 | The WIPEOUT that decides the raid is told on the map in a second, small, while three other things happen. The one before had 4 s. | View: the last event of a raid always has the camera. |
| 16 | two 30-36, stay 23-27 | KEEP: the board comes back with a blank order, six grey cards and the crew, and none of it can be used. The two signs to choose from are the smallest things on the screen. | raidend's: leave order, hand and crew out; tell the choice in words. |

## 4. Twice, or restless

| # | Film, second | What happens | Way out |
|---|---|---|---|
| 17 | hand 5-18, first 5-16 | Order, evidence and START dim and light up again for every piece: 9-10 times in 13 s. | Mine: goes away with 7; else light up only after half a second with an empty hand. |
| 18 | hand 11.6 and 24.1, first 33.3 | ROADBLOCK's tooltip covers the right end of the evidence bar. | Mine: below the card. |
| 19 | hand 8.6 | The tooltip of a crew row covers the rows above it. | Mine: beside the list. |
| 20 | extras 13.2-14.8 | START, one step, and a dive 0.9 s later: cards, crew and order are on their way out before they have been seen. | Goes with 1. |

## What reads well

BLACKOUT from close (first 43.1-45.2), foam and the bike in it (two 12-14), GET OUT / STAY (stay 15.7), the route redrawn after each
roadblock, the upgrade picks (two 25-29). No click on a thing that was on the screen was lost.

## In which order

1 and 2 first: they stand in the way of the live raid. Then 5, 3, 4, 7 with 17.
