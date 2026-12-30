# C6: any room back to the street
Drawn: `c6_back_to_street.jpg`. Length 0.8 s (ceiling 1.0). From shop, rest, workshop, event.

## 1. Idea
Out the way I came, and the street has moved on by one room. The player sees where they stand and what is next without reading.

## 2. From and to
- **From:** the room's page, press on LEAVE (or the last choice).
- **To:** the street, DECISION on the room just left, next rooms numbered. All keys live from the first frame.
- **Carries across:** the room we were in. It is the last thing seen from inside and the lime ring outside.

## 3. Today
Film (after shop and rest): a cut. The street is built again each time: about 11 frames pass before it is ready, and the first two shown have dark, half-built houses. Then the camera simply stands at the new room; the token has jumped, the lime link is there. The player has to find themselves.

## 4. Shots
| # | Time | What happens | Camera | Eye, led by | Light and value | Marks, UI | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.12 | Press. The page goes, the room round it is there | Starts at once | The page's middle | Page off in one step, room up | Page out; top bar steady | Street unlit |
| 2 | 0.12-0.50 | Backwards out of the window | Back wall to the new DECISION; fastest at 0.2, long soft end | The window getting smaller, us beside it | Street power comes back in 2 steps at 0.25 | Our token stands at the room; its ring closes in lime | No pencil yet |
| 3 | 0.50-0.80 | What is next | Last 5 % of the move | From the lime ring along the new link to the numbers | Next rooms light up as the link reaches them | Orange link writes on (0.25 s), numbers pop at its end | Everything not next |

The move out of the window and the move on to the next block are ONE path: no stop in between.

## 5. Repeats and skips
About 30 times a campaign (shop, rest, event; counted as in C1). **Never in the way:** a number key or Enter during it works at once (the move ends, the room is selected). A click or any other key ends it. PAUSE, HQ or CREW (sticker or key): the edge ends at once, then the panel opens. Reduce motion: the end state.

## 6. Build list
- **MUST 1.** The street stays alive while we are in a room: hidden, not drawn, never rebuilt.
- **MUST 2.** `RoomDoor` backwards, ending on the new DECISION.
- **MUST 3.** Number keys pass through (`StreetRouteView` input while the move runs).
- NICE: the link writes on (the entry's `entry_reveal_write` drawing).
- **Reused:** `set_run_state`, the overlay's write-on and markers from the entry.

## 7. Open rule questions
None. Heat or an event may close a node: it is drawn cut off from the start, no show here.

## 8. Checks for a stranger
1. "Which room did you come from?" They point at it.
2. Pressing LEAVE then 1 as fast as possible selects room 1, ten times of ten.
3. No frame shows a street half built.
4. Stopped at 0.8 s: they name the next choices.

## 9. Test entry
`rooms_today.tscn -- --kind=mainframe|rest|workshop|terminal` (the second half); stage 2 `rooms_lab.tscn -- --edge=C6`.
