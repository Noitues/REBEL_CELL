# raid_open: the board arrives
## 1. Idea
The city they were just looking at turns into their table, and one red line says who is coming, from where, for which site.

## 2. From and to
**Before:** last frame of the hand-over: city camera (yaw 135, pitch 40, 1.5 times as wide as the raid), the raided site wearing its red crosshair. **After:** crew phase, map from above, still; the eye rests on the raided site's empty post, crew rows can be pressed. **Carries across:** the site with its crosshair. It never leaves the screen.

## 3. Today
`RaidBoardView.open(arrive)`, 1.3 s (fixture `hand`, frame 0). The turn of the camera is right and stays. Wrong:
- From 0.9 s everything fades in at once while the camera still moves. Pencil may not fade.
- The site is not there at the start.
- **Bug:** 0.25 s after arriving, order, cards, crew and red line slide away for good: `_make_way` (`raid_board_view.gd`) asks `report.visible`, which is always true. My panels take them from the older film.

## 4. Shots (5.0 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-1.3 | The city turns under us until we look down on it | 135/40 to 90/58, 1.5 to 1.0 wide, ease in-out (today's) | The site; it is the only mark | City as in the hand-over; blueprint streets rise from 0 to full in the last 0.4 | none | Site and crosshair only | All else |
| 2 | 1.4-1.9 | Their order slaps down; the stamp hits at 1.7 | Still, to the end | The name in large type: FALCON MAST | Paper the lightest thing | none | Order, 3 rows of units, FROM; INTERCEPTED | Map |
| 3 | 2.0-2.4 | The first group stands at its start | Still | Movement at the far edge | Red on dark street | none | Symbols pop 1.4 to 1.0, 0.15 s, the scout first | Paper dims to rest (0.88) |
| 4 | 2.4-3.3 | Red pencil writes their way, from them to the site | Still | The pencil's point | Red the only thing moving | none | Route, 0.9 s, whatever its length | Rest |
| 5 | 3.3-3.8 | The line arrives; crosshair knocks once | Still | Site | Site full strength | none | Crosshair 1.3 to 1.0 | 0.2 s of nothing after |
| 6 | 3.8-4.4 | Sheets leave the site and stack up at the top: what they want is lying there | Still | Up with the sheets | Paper white | 6 paper sprites on one arc | Fuse builds left to right, number last | Route |
| 7 | 4.5-5.0 | Crew rows slide in; the raided site's post opens first, then the others | Still | Back down to the site | Lime ring round the site | none | Empty posts, ring "2" where the next come in; cards grey | Fuse not lit yet |

One thing starts at a time. The pencil brings the eye back to the site.

**Last raid (two sites, then the HQ):** beat 4 writes one line per target, 0.6 s each, the HQ last; beat 6 sends sheets from all three. 6.0 s.

## 5. Repeats and skips
4 times a campaign. First raid 5.0 s. After that 3.0 s: beat 1 as it is, order and units together, line 0.5, crosshair, stack and crew together. A press at any time: the end state at once, and that press does nothing else. Reduce motion: end state from the first frame.

Pause, HQ or crew panel: time stops, then goes on from the same frame. Their button is there from 1.3 s.

## 6. Build list
- **Camera, timing. MUST:** a cue list for arriving (shared piece A in `group.md`); marks wait until the camera is still. Reuse `stage.arrive`.
- **Marks. MUST:** route written on over a given time (`PencilSet` stroke has a progress); the site and crosshair drawn from frame 0.
- **UI. MUST:** `report.visible` bug; order that lands, then stamps (`RaidPaper` stamp shown late).
- **Marks. MUST:** fuse that fills from sheets; reuse its falling page turned round.
- **NICE:** sound of paper and stamp.

## 7. Open rule questions
1. The order lists all three groups and the map shows where 2 and 3 come in. The rules say the player knows this group and the next only (`known` in `raid.js`). **Default:** row 3 is a black bar of redaction and ring 3 is not on the map until group 2 has come (see `turn_end`).

## 8. Checks
1. Stopped at 1.3 s: can they put a finger on the site they chose or were given in the city?
2. Sound off: "they come from there, along this line, for this place".
3. At 5.0 s, where do they press first? On a person or on the site.
4. Does the order still stand there at 8 s? (Today it does not.)

## 9. Test entry
Fixture `raid_hand`, frame 0, `open(model, 0, true)`. Last raid: `raid_last`, frame 0 (needs a frame in phase crew from the exporter).
