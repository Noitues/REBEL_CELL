# The fight's room, as built (stage 2)
The ring is the lock on the back door of the room we flew into. It hangs there when the room is seen from the street, the fight is played on it, and when we win it breaks along the door's seam and the leaves take a half each away.
The wedges' art is not touched: today a PLACEHOLDER ring stands where the real fight screen goes.

## See it
`tools/fight_lab/fight_room.tscn -- --fight=router|elite|server_rack|lost|boss --from=<turn> [--out=<dir> [--only=<name>]]`
Real street, real ways in and out, recorded fights. `--out` writes stills of every moment.

## The one interface (`RoomLock`, `scripts/ui/fight_room/`)
| The fight screen needs | Call |
|---|---|
| Hang the lock | `RoomLock.hang(street_view, room_id, passages["in_lock"], is_boss)`, before the way in starts |
| Where to draw the ring | `ring_px()` gives `center`, `radius`: (640, 312) and 250 at 1280x720, in every room |
| Show the ring on the door | `face` = a square texture of the ring; `on_glass` = true while the screen draws it itself |
| Light, won, lost, boss phase | `put(LockTake.rest / won / lost / phase(...))` once a frame with the seconds since it began |
| The halves that part | `LockGlass` draws them from `face`: give it the ring's last picture |
| Things to take | `loot_px(n)`: rectangles as large as a hand card; from 4 things on two rows |
| A boss's bars | `set_bars(left, share)` |
| Leave | `take_down()` when the street view goes or is used for the next room |

`RoomLock` knows no rule: it is told the phase, the end and the ring's picture. Numbers: `rooms.lock` in `content/config/street_route.tres`. Ways in: `passages.in_lock`, `in_lock_elite`.

## What is seen
| Moment | Seen |
|---|---|
| Rest | Solace's print and cyan band on dirty steel, a lamp over the ring, cabinets along the side walls. Light at 0.55 of the arriving light |
| Elite, boss | red dark, the ring alone at 1.25, it settles |
| Won, 1.10 s | papers off, room ours in two steps, 0.25 s nothing, the ring breaks, the store with three stands |
| Out | the door stands open and lit as long as the street shows it |
| Lost, 0.50 s | what was ours goes out from the top, the room to 0.16; the runner's photo, red cross, out of the hub |
| Boss's phase, 0.55 s | the room drops to 0.2, one of two bars falls off the door, the light comes back redder |

## Changed in files of group "rooms"
- `route_grade.gdshader`: it overwrote the view's tint, so `still_level` and the elite's dark had never reached the screen. **Every room is darker behind its page now, as `passages` always said.**
- `route_room.gdshader`: `locked` door, lamp, seam, print, band. Without a lock the picture is as before.
- `RouteRig.set_room_bare`, `StreetRoomKit.build_mesh(..., bare)`: a room without its props, which stood before the door.

## Not done
- Not joined to the game: the old fight still runs there. It joins with the real screen.
- Phase 3 of the boss is in no recording: only phase 2 has been seen. Barriers and SEALED belong to the screen.
- A boss stands in an elite's room: its own hall is not made.
- D3 from the photo on, sound, the forecast legend that folds away (the screen's).
- Speed on a real machine: only a software renderer here.
