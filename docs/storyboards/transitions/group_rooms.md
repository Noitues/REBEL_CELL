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
The pushes on the sheets are real frames: the camera of the street view driven into the room, nothing painted but the page in the door, arrows and marks. They also show the weak spot: from close by, the room is plain (few props, no ink on them). At 0.4 s of travel it holds; a stop inside (elite, rest, workshop) needs better props. That is a NICE for elite and a MUST for rest.

## Shared pieces, in building order
1. **The street stays alive in a room.** Today `_clear_route` frees it and every way back builds it again; the film shows two half-built frames and `CityView3D` needs about 12 frames to draw its blocks. Hidden and not drawn instead; freed at the run's end. Cost to check: memory on a Deck.
2. **`RoomDoor`** (new, `scripts/ui/kit/room_door.gd`): one node on top of the page. It shows the street's picture with a four-cornered hole where the back wall is, draws leaves or shutter in it, and drives the street camera. The page below is the normal page, untouched. One clock 0..1, forwards or backwards; a press ends it (`MotionSkip`).
3. **The fight's place is ready before the press.** One Site close-up a run, kept, instead of one a fight.
4. C6 and D2 (most seen, least risk), then C1 fight, C3, C5, then elite, then rack.
5. `rooms_lab.tscn`, one flow test per edge.

The page is built in the first frame after the press has been answered. In our film that took about 0.24 s of this machine's time: it must fall while the door is shut, so the door may wait up to 0.4 s, never longer.

## Input
- **Way in:** a press ends it and does nothing else; otherwise a fast finger plays a card it has not seen.
- **Way out:** number keys and Enter work at once and end it; other presses only end it.

## Conflicts
- **doors** builds a camera path for the city's poses. Ours is made of `NetrunPose` on the street camera. If theirs takes any pose with a `mix`, we use it; if not, `RoomDoor` has its own eight lines. A5 (Continue into a room) can call `RoomDoor` from the street: agreed end state is "the page, hole at full size".
- **runend** owns what comes after the last fight. The rack has a way in here and no way out; `_show_end` is theirs. They may use the closing leaves for D3.
- **C4** (event) keeps its paper. It gets no door; only its way back is C6.
- `combat_scene.gd`: only "start C2 when told". `combat_backdrop.gd`: keep the view between fights; not in our file list, so please confirm.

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
