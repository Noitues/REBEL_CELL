# FALSE ORDERS
Drawn: `trap_orders.jpg`. Facts: `raid_found.json` frames 1-3. Metres = picture width.

## 1. Idea
Our voice in their helmets. A squad stops, listens, and calmly walks back where it came from; the player feels mischief, not force. At the end they know who obeyed and which way they now go.

It must not be STAMPEDE, which is a running crowd, wide, with a name. Here nobody runs.

## 2. From and to
**From:** map; the sticker is pressed with units on its corner. **To:** map, those units violet, their ticks pointing back, STEP ready. **Carries across:** the violet symbol, the same in both views.

## 3. Today
`orders.avi` 5.0-7.4 s (as STAMPEDE); `RaidBoardPoses.blow`, `_lay_arrows`, `_tint`. Good: arrows painted on the road, symbols that change colour.
- The turn is a full spin on the spot with a hop: a toy, and it ends facing the wrong way before a second turn.
- All change in the same instant, white, so nobody is seen to obey.
- The road board that gives the order is off the picture.

## 4. Shots: first trap of a turn, 3.0 s
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.6 | Press; sticker flat, the squad steps onto it | Map to 260 m; more room behind them than ahead | The nearest red symbol | Lamp pool | none | Sticker flat; blueprint out | Street behind them |
| 2 | 0.6-0.9 | They stop in mid step. The road board at the kerb flips to our violet arrow | Still | Board, then heads that lift toward it | Board is the one new light | none | Sticker peels | All else |
| 3 | 0.9-1.3 | Symbols turn from red to violet, one unit after another, 0.1 s apart, nearest the board first | Still | Chest to chest | Violet pools at their feet, city -30 % | none | none | Feet |
| 4 | 1.3-1.7 | Each turns about once, heavy, in the same order: head, body, feet | Still | The backs we now see | Same | Dust at the heels | Arrows write themselves on the road from their feet, back the way they came, 0.35 s | Board |
| 5 | 1.7-2.4 | They walk off along the arrows, in step | Still: they leave, it does not follow | Along the arrows out of the picture | Crossing empties, lamp pool stays | none | Arrows | Crossing |
| 6 | 2.4-3.0 | Out; the last is still in sight as it lifts | To map, 0.6 s | Violet symbols on the map, ticks reversed | City back | none | STEP back | The rest |

**In a mixed squad** those who hear a free COMMANDER do not obey: they stay red, look once at the ones who go, and face forward again.
**A TRUCK** cannot turn on the spot: it backs up, reversing lamps on. If it will ram something on its way, nothing in this film points there.

## Second or third trap of the turn: on the map, 0.8 s
Sticker pressed (0.1); a violet ring closes onto the symbols (0.1-0.3); they turn violet one by one and their ticks swing round (0.3-0.6); arrows write along their way back (0.4-0.8).
**When it ends** (`back` is 0): symbol red again, tick swings forward, inside the next step, 0.2 s. No extra beat.

## 5. Repeats and skips
About one a raid; a HACKER brings two. 3.0 s, later in a raid 2.2 s (shots 2 and 5 at half). A press ends it. Reduce motion: violet, turned, arrows drawn.

## 6. Build list
**MUST**
1. Acting: a turn about (0.4 s, head first, one direction) in place of the spin in `blow("ORDERS")`; a truck reverses.
2. Marks: symbol colour per unit on `told(unit)`; today the whole group at once.
3. Marks: arrows write on from the feet, in `front` order as the fire front does.
4. Camera: aim with the room on the side they will leave by (first corner of `way_back`); leave while one is still in sight.

**NICE** light: the road board (`sign_orders`) on the kerb inside the frame, blank until shot 2.
**Reused:** arrow mesh, sign, violet pool, tint, dust.

## 7. Open rule questions
- FALSE ORDERS in the DMZ with a RADIO MAST reach every unit there and have no name (CROSSED LINES). Default: this film for the nearest squad; the rest turn violet on the map as shot 6 opens up, nearest first, 0.3 s in all.
- Units that walk back into others both stop (HEAD-ON, no name), on a later step. Default: map only, both symbols jolt, plain beads.

## 8. Checks
1. "What happened?" - "They were told to go back."
2. Stopped at 1.1 s: can they tell who has obeyed and who has not yet?
3. Stopped at 2.0 s: do bodies and arrows agree on the way they go?
4. Shown beside STAMPEDE without names, both are told apart at once.

## 9. Test entry
Close: `raid_found.json`, open at 1, show 2 (two troopers and a bike on the corner, trucks at a wall one street on). After: 3.
