# C5: room choice to rest and workshop
Drawn: `c5_rest_workshop.jpg`. Length 0.8 s (ceiling 1.0).

## 1. Idea
Nobody shoots at me in here. **Rest** is the one door that does not open: we just stop in the room and its lamp is enough. **Workshop** is a bench under a work light that snaps on.

## 2. From and to
- **From:** the street, the room selected, press.
- **To:** the page: terminal left, title sticker and kind sticker right. Eye on the first choice.
- **Carries across:** the kind sticker. It leaves the map and lands as the stamp on the page (today the page already uses the same art).

## 3. Today
Film, kind rest: a cut from the street to a terminal on **black**; it slides in over 0.22 s, the sticker REST and the house beside it. The room we chose, violet with its lamp, is gone. Workshop: the same, on black. (Workshops start at tier 2; the tool turned the demo run's rest room into one.)

## 4. Shots
| # | Time | What happens | Camera | Eye, led by | Light and value | Marks, UI | Quiet |
|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | Press, the room answers; its sticker lifts off | Starts at once | The sticker | Room up, 2 frames | Other pencil and UI out | Street |
| 2 | 0.10-0.55 | In at the window. The camera stops INSIDE, before the back wall | Slowest end of the four | The lamp (rest), the bench (workshop) | Rest: warm, half the frame dark. Workshop: work light snaps on at 0.45 | Sticker flies along, grows to the stamp's size | No door, no shake |
| 3 | 0.55-0.80 | The terminal comes on over the room; the sticker lands | Still; the room stays behind the page, soft and at 0.35 | Sticker lands at 0.62, then the terminal's first line | Room steps back behind the page | Page lines are readable at 0.8 | Room still |

## 5. Repeats and skips
Rest about 9 times a campaign (counted as in C1); workshops start at tier 2, at most one a run. Same length. A press ends it and does nothing else. PAUSE, HQ or CREW (sticker or key): the edge ends at once, then the panel opens. Reduce motion: the page, sticker in place.

## 6. Build list
- **MUST 1.** `RoomDoor` with "no door": the path ends in the room, the street view stays as the page's background, its drawing stopped after the last frame.
- **MUST 2.** The sticker's flight from map to stamp (carry `kind`, an `EdgeCarry.picture` of the shared layer, cover `NONE`).
- NICE: rest, the lamp breathes once; workshop, two sparks at the bench.
- **Reused:** the room kit's rest and workshop dressing, `NodePage`, `_node_side`.

## 7. Open rule questions
None. There is no dressed still for these two rooms (`assets/backdrops/netrun` has fight, elite, event, shop, rack): the live room fills that gap.

## 8. Checks for a stranger
1. Without words: which of the two is the resting place?
2. Can they say where the big sticker on the page came from?
3. Is the first choice readable at 0.8 s, with the room behind it?

## 9. Test entry
`rooms_today.tscn -- --kind=rest|workshop`; stage 2 `rooms_lab.tscn -- --edge=C5|C5w`.
