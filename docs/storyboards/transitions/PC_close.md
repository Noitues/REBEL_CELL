# PC: a panel closes
Sheet: `PC_close.jpg`.

## 1. Idea
You look up, and nobody has moved. The game goes on from the very frame on which you asked, and your hand is where it was.

## 2. From and to
**From:** a panel is open. **To:** the frame of the opening press, with the card in hand, the pointer's choice, the pushed camera and the pencil line exactly as they were. **Carries across:** the tabs, and the picture itself. **Eye rests:** where it was before: the place that was brightest when the picture stood.

## 3. Today
The menu fades, while the game has run on under it: a wheel may have stopped, a walk may have gone by. The card in hand is gone.

## 4. Shots
| # | time | what happens | camera | the eye | light and value | effects | marks and UI | quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00 | the same key, Esc, or a press beside the things | stands | the tab | unchanged | none | tab up and dark in one frame | picture |
| 2 | 0.00-0.06 | the things lift off, as one | stands | falls through them onto the picture | things to 0 | none | the eye sign goes first | picture |
| 3 | 0.06-0.16 | the picture comes back | stands | finds its old place | two hard steps up, the blur goes with the first | none | none | picture, still standing |
| 4 | 0.16 | the game goes on | goes on | goes on | full | go on from their own time | none | nothing |

**A press between 0.00 and 0.16 is never lost:** the closing ends in that frame, the game goes on, and the press counts in it as usual. The press that closes counts for nothing else, down and up.

## 5. Repeats and skips
As often as PA. Always 0.16 s. Reduce motion: the picture is back in the next frame, and the game goes on.

## 6. Build list
- MUST (timing): the game's clocks go on from their value: `get_tree().create_timer`, `Time.get_ticks` and the shaders' `TIME` are the three that run on in a pause today (section 5 of `group_panels.md`).
- MUST (input): the closing press is used up, down and up.
- MUST (test): state and picture before opening equal those after closing, for each row of that section.

## 7. Open rule questions
None.

## 8. Checks
1. Lay the frame before opening over the frame after closing: the same?
2. A wheel that was spinning: does it spin on, without a jump and without a restart?
3. Is the card still in hand?
4. Closed with a press on a card or on SEND IT: did nothing happen there?

## 9. Test entry
As PA; and with a card in hand, with the wheels spinning, in the middle of a raid walk.
