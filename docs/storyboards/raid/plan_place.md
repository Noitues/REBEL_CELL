# plan_place: a piece goes down, their way answers
## 1. Idea
The player thinks with their hand. A piece is slapped down and the red line answers: they will go round. The pleasure is that answer, at once, every time.

## 2. From and to
**Before:** planning; map, red line, cards, START. **After:** the same, with one more thing on the street, one pip less and a red line that is true again. The eye rests where the line changed. **Carries across:** the piece: card, hand, street.

## 3. Today
Fixture `hand` frames 4-9, `turn` 2-4. Carrying, yellow ring, red slash and slap (0.22 s) exist. Wrong:
- The line jumps to the new way in one frame. The one consequence of a roadblock is the one thing not shown.
- 124 small cyan rings while a trap is in hand; the free ground reads as noise.
- Nothing says which pieces can still be taken back.

## 4. Shots
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | press, 0.0-0.1 | The card stays, pressed; its sticker is at the pointer | Still, always | Pointer | Streets that may take it at full, the rest at 25 % | none | No rings | Order, fuse, START at 35 % |
| 2 | while held | Near a good place the sticker is drawn to it and lies half down | Still | The yellow ring | Unchanged | none | One ring, 0.12 s; wiped when left | Rest |
| 3 | click, 0.0-0.22 | SLAP: 1.9 to 1.0, shadow closes under it | Still, no knock | The sticker | Sticker white border | none | Ring gone as it lands; pip leaves the card | Red line waits |
| 4 | roadblock only, 0.25-0.65 | A cloth takes the part of the line that is wrong now; the pencil writes the new part | Still | From the roadblock along the new way | Red alone moves | none | Wipe 0.12, write 0.28; the unchanged part is not touched | Everything |
| 5 | rest | A corner of the fresh sticker stands up: it can come off again | Still | Free | Streets back to rest light | none | Curl 0.15 on this round's pieces until START | Rest |

If the line does not change, beat 4 does not happen.

**Taking back:** press a piece with a curled corner: it peels (0.15 s) and flies to its card, the pip returns, beat 4 runs the other way. Pieces of earlier rounds lie flat and cannot be lifted.
**Refused:** red slash through the place, 0.1 s, stays while the pointer is there. A click hits the slash a second time (6 px, 0.1 s). The piece stays in hand. No sign, no word.
**Putting it away:** right click or the same card: back to the card, 0.12 s.
**What it would do is never shown.** No red what-if line, nobody ringed.

## 5. Repeats and skips
10 to 14 times a raid, about 50 a campaign. Trap 0.22 s, roadblock 0.65 s, never blocking: the next card can be pressed while the line is still being written, which then finishes at once. Reduce motion: everything in one frame, wrong part of the line gone, new part there.

Pause, HQ or crew panel: time stops; the piece stays in hand, the line half written.

## 6. Build list
- **Marks. MUST:** a red line that changes only where it changed: compare old and new `routes`, keep shared head and tail, wipe and write between. Shared piece B.
- **Light. MUST:** where it may go is light on the streets, not rings: free corners and streets to the road shader as `heeds`, rest at `heed_least` 0.25. A free corner lights its crossing.
- **Marks. MUST:** fresh corner: `curl` 0.15 while the piece is in `placed`; roadblock the same.
- **Marks. NICE:** magnet: within the catch radius the sticker eases to the place at 60 %.
- Exists: slap, peel, slash, ring, carrying, catch radius.

## 7. Open rule questions
1. A trap reaches its corner and sometimes those round it (FOAM 1 block, BLACKOUT 2). Should its reach show while it is held? It is a property of the piece, not a forecast. **Default:** no, until the designer says so; pointing at the card explains it.
2. The round sign beside the slash contradicts "a red slash, no text" in spirit. **Default:** drop it.
3. After placing, is the hand empty? **Default:** yes, so that a second click takes the piece back.

## 8. Checks
1. After one roadblock: can they show with a finger where the line went before, and where now?
2. With a card in hand: name three places it may go and one it may not, without moving.
3. Which of the pieces on the map can still be taken back?
4. Six pieces in 12 s without once waiting?

## 9. Test entry
`raid_hand` frame 4 to 9 (roadblock on street 13, taken back at 6). Long change of the line: `raid_first` frame 2 to 3 (14 to 18 corners). Refusal: `raid_turn` frame 2, FOAM on corner 102.
