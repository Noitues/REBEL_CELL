# The fight's room, as built (stage 2)
The ring is the lock on the back door of the room we flew into. It hangs there when the room is seen from the street, the fight is played on it, and when we win it breaks along the door's seam and the leaves take a half each away.
The wedges' art is not touched: today a PLACEHOLDER ring stands where the real fight screen goes.

## See it
`tools/fight_lab/fight_room.tscn -- --fight=router|elite|server_rack|lost|boss --from=<turn> [--out=<dir> [--only=<name>]]`
Real street, real ways in and out, recorded fights. `--out` writes stills of every moment.

## With group "rooms"
They paint a door that opens on a painted store, for today's fights in the running game (`win_room`). Where a `RoomLock` hangs it stands in for that; without one theirs plays. When the real screen joins, one of the two should go. Proposal: theirs, as only real leaves can carry the ring's halves.

## The one interface (`RoomLock`, `scripts/ui/fight_room/`)
| The fight screen needs | Call |
|---|---|
| Hang the lock | `RoomLock.hang(street_view, room_id, passages["in_fight"], bars, framed)`: `bars` = how often a boss changes, else 0; `framed` false = the screen brings its own frame, before the way in starts |
| Where to draw the ring | `ring_px()` gives `center`, `radius`: (640, 312) and 250 at 1280x720, in every room |
| Show the ring on the door | `face` = a square texture of the ring; `on_glass` = true while the screen draws it itself |
| Light, won, lost, boss phase | `put(LockTake.rest / won / lost / phase(...))` once a frame with the seconds since it began |
| The halves that part | `LockGlass` draws them from `face`: give it the ring's last picture |
| Things to take | `loot_px(n)`: rectangles as large as a hand card; from 4 things on two rows |
| A boss's bars | `set_bars(left, share)`: whoever knows the boss says when one falls |
| Leave | `take_down()` when the street view goes or is used for the next room |

`RoomLock` knows no rule: it is told the phase, the end and the ring's picture. Numbers: `rooms.lock` in `content/config/street_route.tres`. Ways in, camera, room light and the soft dark behind the ring are group "rooms"' (`passages.in_fight`, `in_elite`, `common.ring`).

## What is seen
| Moment | Seen |
|---|---|
| Rest | Solace's print and cyan band on dirty steel, a lamp over the ring, cabinets along the side walls. Light 0.42 of the full one |
| Elite, boss | red dark, the ring alone at 1.25, it settles |
| Won, 1.10 s | papers off, our lime runs out of the ring, a breath of nothing, the ring breaks, the store and what there is to take |
| Out | the door stands open and lit as long as the street shows it |
| Lost, 0.50 s | what was ours goes out from the top, the room to 0.16; the runner's photo, red cross, out of the hub |
| Boss's phase, 0.55 s | the room drops to 0.2, one of two bars falls off the door, the light comes back redder |

## One staging for five bosses
Same door, ring, camera and light for all. A bar on the door stands for "it will change once more" and falls when it does; nothing in it is AUTOCLAVE's. Read from the rules' one-line texts, seen for AUTOCLAVE only:
| Boss | What the lock needs that the recording does not show |
|---|---|
| THE BLOOM | One health for the whole mass, and it ends at 0 while the ring may still show theirs: the ring must turn all ours first, in one sweep, then break. When it changes, so how many bars, is not in the text |
| TRIAGE | Patients on their way to a wedge need a place outside the ring: the side walls, x 230-360 and 920-1050. TURN AWAY hits the corp's HQ: something of theirs outside the ring has to take it |
| INFORMED CONSENT | Phase 3 takes our weakest wedges at once, one for each offer we took: the bar falls first, then they turn, one after the other |
| HELIX | Pairs straight across: a line through the hub, on the ring (the screen's). When it changes is not in the text |
| All five | five powers, the lost ones as black bars on the memo (the screen's) |

A recording of each would settle the bars and the ends.

## Changed in files of group "rooms"
- `route_grade.gdshader` lost the view's tint: "rooms" and we mended it at the same time, the same way.
- `route_room.gdshader`: `locked` door, lamp, seam, print, band. Without a lock the picture is as before.
- `RouteRig.set_room_bare`, `StreetRoomKit.build_mesh(..., bare)`: a room without its props, which stood before the door.

## Not done
- Not joined to the game: the old fight still runs there. It joins with the real screen.
- AUTOCLAVE's phase 3 is in no recording: only its phase 2 has been seen. Barriers and SEALED belong to the screen.
- A boss stands in an elite's room: its own hall is not made.
- D3 from the photo on, sound, the forecast legend that folds away (the screen's).
- Speed on a real machine: only a software renderer here.

## After the approval (30 Dec)
- **Won:** our lime runs out of the ring along three bars across the door and round its posts (0 to 0.42 s, `take.run`), the lamp turns lime; the plates stay as dark as in the fight.
- **In the World:** the lock hangs in `WorldRoom` as its child and goes with it (`RoomLock.hang` with a `WorldRouteView` builds the hall itself); one lamp, the lock's, with the hall's light (`rooms.lock.hall_rest` = how much the door keeps outside its cone). The way out is World's lit street. The old street works as before (`--old=1` in the lab).
- **One store:** behind the leaves is "rooms"' own store; ours is gone. **Decided:** this door stays, their painted one plays until the real screen joins.
- **Changed in "rooms"' files for it:** `world_room.gd` (`set_bare`), `world_route_rig.gd` (`set_room_bare`), `route_room.gdshader` (`seat`, `door_lamp`, `lime_run`, `plate_k`; the store in a locked door).
- **Lost:** last frame: drained ring, shut dark door, empty hub; the photo is "runend"'s (agreed by the orchestrator; the lab still shows a stand-in photo).

## The ring's real drawing (30 December, in the lab)
The stand-in is gone from `tools/fight_lab`: ring, papers, needles, hand and SEND IT are drawn after the plates `fight_*.jpg`, behind the same `show_it`. The take, the lock and the room did not change, so the pieces of `port-campaign-b` go in one by one.

| Piece | File | From the plates |
|---|---|---|
| Wedges, spray, torn edge, signs, NULL | `look/ring.gdshader` | places of sign, number, health and chip measured on `fight_boss_start` |
| Numbers, chips, pen (TAKE, LOSE, struck health, arrows), hub | `fight_face.gd` | |
| Stencil, pen, torn paper, needle, card, SEND IT | `fight_parts.gd` | Anton with bridges cut in: the plates' stencil face is not in the repository |
| OPERATIVE, BENCH ASSIST, Solace's document with black bars | `fight_papers.gd` | the AUTOCLAVE's five lines and NOW / THEN / AFTER are the plate's own, not data |
| AMP, RANGE, VIRUS, FORTIFY, AIM | `look/card_*.png` | cut out of `fight_wedges_cards_close` |
| SPIKE, OVERCLOCK | `fight_parts.gd` | redrawn, too small on the plates to cut |
| All other cards | `fight_parts.gd` | the plate's plain card with a name |

- A wedge that turned ours carries cream tape with OURS (the plate `fight_turn_strip` has TAKEN in orange there); one we lost has the plate's red LOST stamp.
- Alone on dark, beside the plates, in seconds: `tools/fight_lab/fight_sheet.tscn -- --out=<dir>`.
- The room: `rooms.lock.hall_rest` 0.65, and `bar_rim`: the store's light on the edges of a boss's bars.
