# C3: room choice to the Mainframe shop
> **Superseded in part** (2026-12-30, evening): no door opens or shuts onto another picture. See "One room, no cut" in `group_rooms.md`.

Drawn: `c3_mainframe.jpg`. Length 0.85 s (ceiling 1.0).

## 1. Idea
A friendly door in a hostile street: the shutter goes up for me. I feel "I can breathe and spend", and I know my Cycles before I see a price.

## 2. From and to
- **From:** the street, shop room selected, press.
- **To:** the Mainframe page, everything can be pressed. Eye on the sign, then the first card.
- **Carries across:** the top bar with the Cycles does not move or blink.

## 3. Today
Film, kind mainframe: a cut to the shop street with its sign dark; one frame later the board of goods slides in over it (0.22 s) and the sign, the wheel and the notes settle until about 1.4 s. The page is lovely; nothing says that we walked in. Building it held this slow machine for 1.4 s in one frame, the longest of all rooms: here the shut door matters most.

## 4. Shots
| # | Time | What happens | Camera | Eye, led by | Light and value | Effects | Marks, UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.00-0.10 | Press, the room answers | Starts at once | The shop window | Room 1.35 to 1.8, 2 frames | none | Pencil, ROUTE, file, legend out | Street |
| 2 | 0.10-0.50 | In at the window, up to a roll shutter | As C1, a little slower at the end | The shutter: slats catch the light | Dark slats, a bright line at the floor | none | Cycles steady | Shelves pass at the sides |
| 3 | 0.50-0.72 | Shutter rolls up | Slows to a stop | The bright line rising: goods come in feet first | Shop light spills forward | none | Goods stand in place already | No page slide |
| 4 | 0.72-0.85 | The sign catches | Still | MAINFRAME sign, top left | Sign on in 2 hard steps | none | Price tags last | All else |

## 5. Repeats and skips
About 9 times a campaign (0.4 a run, counted as in C1). Same length. A press ends it; the press does nothing else. PAUSE, HQ or CREW (sticker or key): the edge ends at once, then the panel opens. Reduce motion: the shop stands there, sign lit. The page builds behind the shut shutter.

## 6. Build list
- **MUST 1.** `RoomDoor` with the shutter (shared).
- **MUST 2.** The page does not also slide in (`panel_in` off when a door brought it).
- NICE: the sign waits for the shutter; small slat ring-down (0.1 s).
- **Reused:** `MainframeFacade`, `MainframeSign` warm-up, its painted shutters set the look of ours.

## 7. Open rule questions
None. The page shows the shop from outside (locked facade, bible 4.10) though we went in. Default: the shutter is the back way out into the shop's alley; nobody will ask at this speed.

## 8. Checks for a stranger
1. Stopped at 0.6 s: is it a shop?
2. "How many Cycles did you have?" asked right after: they know.
3. Does it feel lighter than the way into a fight?

## 9. Test entry
`rooms_today.tscn -- --kind=mainframe`; stage 2 `rooms_lab.tscn -- --edge=C3`.
