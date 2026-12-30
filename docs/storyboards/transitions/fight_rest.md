# The fight at rest: the ring is the lock on the room's door
Drawn: `fight_rest.jpg` (real frames of a router's and an elite's room, the approved plates laid in).

## 1. Idea
I flew in at a window and in front of me is a door, and on it hangs their lock: twelve wedges, some already sprayed ours. When all are ours it opens. The player stays in one place and always knows which.

## 2. From and to
- **From:** the last frame of C1: camera in the room, still.
- **To:** the same frame, with needles, papers and hand. Nothing moves the camera until the way out.
- **Carries across:** the ring. It hangs on that door already when the room is seen from the street.

## 3. Today
The built four-wedge screen (plates `fight_*`) stands on plain dark. In the game (branch `claude/helper-rooms`, commit 16af44ba, C1 filmed off screen) the camera flies in, but behind the wheels a blue grid covers the room. Wrong: the room is arrived at and then gone.

## 4. Stagings
| | Where | For | Against |
|---|---|---|---|
| **A, the lock (recommended)** | on the back wall's double door, camera square to it, wall 825 px wide | the room is a room (door, frame, both walls); ring and place are one thing; winning opens it | a quarter less wall than the whole room |
| B, as the camera first stopped | wall fills the picture | nothing to change | two plates and rivets: no room |
| C, the whole room | camera in the window | most room | the ring hangs in the air before the door it should be |

Tried in grey-box and dropped: ring as a table (camera above it, the room is a floor), ring between us and the window (its back first, 1 s more).

**Numbers for A, at 1280x720**
| What | Value |
|---|---|
| Ring | middle (640, 312), radius 250; collar to 276; the same in every room |
| Camera | square, pitch 0, the street's lens; wall's middle at (640, 312); still from 0.60 s (0.50 elite, 0.80 rack) to the way out |
| Room's light | 0.42 of full, a quarter of its colour gone, half of the rest off behind the ring (radius 330, soft) |
| New on the ring | steel collar, 24 bolts, a shadow under it: it is screwed on. The plates' ring itself stays as it is |
| Small print | a soft dark (7 px) under every word that lies on the wall |

**Depth:** needles, tags, papers, hand lie on the glass; only ring and collar are in the room. A wedge's drips may run over the collar.
**Quiet:** no traffic, no flicker, no moving lamp in the room while the player thinks. One lamp may answer: it drops a step when a THREAT lands.
**The place of PAUSE, HQ, CREW** (x 926-1078, y 0-52) is free but for the head of the forecast legend: it should start at y 62 or fold away.

## 5. Repeats and skips
Every fight. No way in of its own: it is C1's last frame. **A panel opened here:** the game stands on this frame, the plan and the card in hand stay as they are. Reduce motion: the same picture.

## 6. Build list
- MUST camera: pose A in every fight room ("rooms", offset agreed).
- MUST light: level, drain and pool as numbers in `passages` ("rooms").
- MUST staging: ring and collar as a thing in the room, so that it can be seen from the street and split.
- MUST marks: the dark under the small print.
- NICE: the lamp's step at a THREAT.
- Reused: the built screen, all of it; the room of the street view.

## 7. Open questions
1. The sticker with the room's kind hangs on that door. Default: in fight rooms it moves to the window's marker; the ring says "fight".
2. Boss: which room? Default: the boss's own hall with the same wall, ring and pose.

## 8. Checks
1. One second, then covered: where are we? ("in front of a door, in a room")
2. In grey, blurred by 5 px: count ours. Right within one.
3. Point at the thing that opens when we win. (the ring)
4. Read every number on the wedges at 1280x720 from a metre.
5. Router beside elite: same places for every part, other room.

## 9. Test entry
`rooms_lab.tscn -- --edge=C1` and `C1e`, last still. Stand-in: `tools/fight_lab/fight_stand.tscn`.
