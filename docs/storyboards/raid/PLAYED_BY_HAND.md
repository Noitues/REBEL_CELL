# Raids played by hand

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
