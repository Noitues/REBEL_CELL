# Group "rooms": what is shared
Boards: `c1_door_in`, `c3_mainframe`, `c5_rest_workshop`, `c6_back_to_street`, `d2_next_block` (each `.md` + `.jpg`).

## The language
**In = through the window of the room you picked, to its back wall. The back wall is a door; how it opens says where you are.**

| Room | Its door | Length (s) |
|---|---|---|
| Fight | two leaves part | 0.95 |
| Elite | light goes out, red slit, leaves thrown open | 1.2 |
| Rack | shutter up, the whole building wakes | 1.2 |
| Mainframe | roll shutter, shop light, sign | 0.85 |
| Rest, workshop | no door: we stay in the room | 0.8 |
| Out, any room | backwards out of the window and on to the next block, one path | 0.8 |
| Out, after a win | leaves close behind us, lime window stays | 0.9 |

It is a push of a few metres, never a dive: the dive stays the jack-in's alone.

## Why it can work: tried on the real street
The pushes on the sheets are real frames: the camera of the street view driven into the room, nothing painted but the page in the door, arrows and marks. The test path brings the room to the middle too late (sheet C1, 3); the real one centres it by a third of the way. They also show the weak spot: from close by, the room is plain (few props, no ink on them). At 0.4 s of travel it holds; a stop inside (elite, rest, workshop) needs better props. That is a NICE for elite and a MUST for rest.

## Shared pieces, in building order
1. **The street stays alive in a room.** Today `_clear_route` frees it and every way back builds it again; the film shows two half-built frames and `CityView3D` needs about 12 frames to draw its blocks. Hidden and not drawn instead; freed with the scene. "runend" builds on this too, so it comes first. Cost to check: memory on a Deck.
2. **`RoomDoor`** (new, `scripts/ui/kit/room_door.gd`): one node on top of the page. It shows the street's picture with a four-cornered hole where the back wall is, draws leaves or shutter in it, and drives the street camera. The page below is the normal page, untouched. One clock 0..1, forwards or backwards; a press ends it (`MotionSkip`).
3. **The fight's place is ready before the press.** One Site close-up a run, kept, instead of one a fight.
4. C6 and D2 (most seen, least risk), then C1 fight, C3, C5, then elite, then rack.
5. `rooms_lab.tscn`, one flow test per edge.

The page is built in the first frame after the press has been answered. In our film that took about 0.24 s of this machine's time: it must fall while the door is shut, so the door may wait up to 0.4 s, never longer.

## Input
- **Way in:** a press ends it and does nothing else; otherwise a fast finger plays a card it has not seen.
- **Way out:** number keys pick that room at once and end it; any other press, Enter too, only ends it (nothing is chosen yet, so Enter has nothing to confirm).

## Conflicts
- **doors** (`SHARED.md` draft 1): we use their edge layer with cover `NONE` for the one thing we carry (key `kind`, the sticker, C5), their ease names (`answer` in and out) and `CameraRun`. Their path holds `CityPose`; the street camera has `NetrunPose` with a lens shift. **Wish:** a path over any pose with a `mix`. Else `RoomDoor` drives `CameraRun` as a plain share 0 to 1. A5 (Continue into a room) can call `RoomDoor` from the street: agreed end state is "the page, hole at full size".
- **runend** owns what comes after the last fight. The rack has a way in here and no way out; `_show_end` is theirs. **Their call:** `NetrunScene.street_alive() -> StreetRouteView`: the run's one view, prepared, hidden, camera where the last room left it; they show it and it stays until the scene goes. No rebuild, no wait of up to 600 frames. Any pose they need goes through the view.
- **panels:** their stickers (x 926 to 1078, y 0 to 52) lie over `RoomDoor` and never move. Opened on a way in: the edge ends at once, then the panel opens. Opened on a way out (C6, D2): the camera stands where it is and goes on after the panel closes (`group_panels.md`, 5). C3, C5, C6 and D2 keep the top bar still; if "panels" removes it, the Cycles stay wherever they put them.
- **C4** (event) keeps its paper. It gets no door; only its way back is C6.
- `combat_scene.gd`: only "start C2 when told". `combat_backdrop.gd`: keep the view between fights (approved).

## Not on the map
- **Cache** opens straight onto the loot page. No edge number. Default: way in as rest (no door), way out as D2.
- **HQ runs** have no street (compound view). Default: they keep today's fade; belongs to H1.
- **Event into a fight**, and runs whose street cannot be derived: today's fade.

## Open questions, with what we do meanwhile
| # | Question | Default |
|---|---|---|
| 1 | Is the elite's 0.23 s of dark, 25 to 35 times a campaign, still welcome late? | Yes, same length; it warns every time |
| 2 | ELITE FIGHT sticker stays by the enemy's name through the fight? | Yes, small |
| 3 | Lime light on every walked room, or on won fights only? | Every walked room, as the lime ring |
| 4 | May we change `combat_backdrop.gd` (one close-up a run)? | Yes, unless you name another owner |
| 5 | Cache: number and owner? | C8, ours, built as above |

## As approved and built (stage 2)
All five boards and all five defaults were approved, with these conditions:
- **No flat colour.** Door, walls and props carry plates, rivets, rust, scratches, stickers, a wobbly ink edge and a lamp with hard bands (`route_room.gdshader`, `StreetRoomKit.DETAILS`). A walked room wears our OVERTHROW sticker.
- **The city stays alive at the edges** during the push: power falls to `common.push_power`, never to black.
- **Panels:** ends a way in, holds a way out.
- **Rooms without a door** (rest, workshop, cache): the camera stops in the plane of the window, and bed, lamp and chest stay behind the page.
- **One close-up a run** (`BackdropCityStore`): built while the player looks at the first street, lent to the fight and the loot page.
- **The elite** is `in_elite` in `content/config/street_route.tres`; its word stays on the fight, top right.
- Times: `passages` in `street_route.tres`, lengths in `ui_motion.tres` (`room_*`). See it: `rooms_lab.tscn -- --edge=C1|C1e|C1r|C3|C5|C5w|C6|C8|D2`.
