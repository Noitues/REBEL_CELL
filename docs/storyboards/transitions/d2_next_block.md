# D2: reward to the next room choice
> **Superseded in part** (2026-12-30, evening): no door opens or shuts onto another picture. See "One room, no cut" in `group_rooms.md`.

Drawn: `d2_next_block.jpg`. Length 0.9 s (ceiling 1.2). The most seen edge of the game.

## 1. Idea
C6, with a win in it: the room behind us is ours, its light stays on, and the street pulls us on. The player feels a step nearer to the TARGET, not a menu closing.

## 2. From and to
- **From:** the reward page; last pick taken, or PROCEED pressed.
- **To:** as C6: DECISION on the won room, next rooms numbered, keys live.
- **Carries across:** the won room; the top bar with the new Cycles.

## 3. Today
Film, kind router: from the loot page (on near black in our film) a cut to the street, two half-built frames as in C6, then all is there at once. After a win the same as after leaving a shop.

## 4. Shots
| # | Time | What happens | Camera | Eye, led by | Light and value | Marks, UI | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.15 | The loot sheet drops out at the bottom; the won Site stands alone | Starts at once | OURS NOW, the last thing left | Site at 62 % | OURS NOW wipes; top bar steady | No fade |
| 2 | 0.15-0.32 | The door's two leaves close over the Site | Already backwards, in the room | The closing crack, middle of the frame | Room light on the leaves: lime, not the kind's colour | none | No sound of a slam |
| 3 | 0.32-0.65 | Out of the window and along the street | One path to the new DECISION, long soft end | The lime window, getting smaller | Street power back in 2 steps; the won room stays lit lime | Lime ring closes, token beside it | Next rooms still dim |
| 4 | 0.65-0.90 | What is next | Last 5 % | Lime ring, along the link, to the numbers | Next rooms light as the link arrives | Link writes on, numbers pop; the TARGET arrow is a step nearer | The rest |

## 5. Repeats and skips
About 110 times a campaign (after every fight but the last; counted as in C1). Keys and panels as in C6. Reduce motion: the end state.
**Every fight's street is one longer line of lime windows:** the run's progress is visible in the world. That is the only reward this edge needs.

## 6. Build list
- **MUST 1 to 3.** As C6 (same code).
- **MUST 4.** The sheet's drop and the closing leaves.
- **MUST 5.** Walked rooms rest at a lime light (look data; view only).
- NICE: after an elite, the crown on that room stays, tipped over.
- **Reused:** everything of C6; `RoomDoor` leaves of C1.

## 7. Open rule questions
- Lime light on won rooms: may only follow "visited" (all rooms walked), or fights only? Default: all walked rooms, the same rule as the lime ring.

## 8. Checks for a stranger
1. "Did you win that room?" Yes, and they show how they know.
2. Stopped at 0.9 s: where do you go next? They point at a number.
3. PROCEED then 1, as fast as possible: always works.
4. Ten in a row: nobody waits.

## 9. Test entry
`rooms_today.tscn -- --kind=router` (the second half); stage 2 `rooms_lab.tscn -- --edge=D2`.
