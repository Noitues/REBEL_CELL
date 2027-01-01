# BUSY HANDS: storyboard
Drawn: `busy_hands.jpg`. t = 0 is the player's press on the OTHER trap.


## 0. As built (31 Dec, second round)
Two blind critics gave it 4.3: the lightning looked like fat blue paper, a grey star on the road looked unfinished. What is different, where it differs from the table below:
- **The body says it, not the lightning.** The cutting arm stays in the box; at contact the body is thrown back and up and the other limbs splay, and again as the name comes. In that jerk it stays, shaking, with the current at its peak, until it goes to pieces: the contact holds as long as the name stands. The bolt cutter stays where it was.
- A thin white thread runs exactly along the cable and ends in the box; 0.1 s of nothing; then a thin main arc from the box to its chest and out through two limbs into the road. Hard light from the box (`glow_at`), the shadow of body and limbs away from it on the road.
- No star on the road. A little dark smoke above it at the second jerk.
- The loop comes after the first jerk and holds box and body. All others wait where they stood until it goes to pieces.
- Code: `raid_board_busy.gd` (`jerk`, `_arc`, `_wait`), `raid_board_arcs.gd` (threads and shadow). Numbers: `blast.tres` BUSY_*.

## 1. Idea
The scout's moment: head down, deep in its work on one trap, while we set off the one behind it. The player turns a threat (it is cutting my trap) into bait. Understood: **while it cuts, spring another one close by: the scout is out, and the trap it was cutting is saved.**

## 2. From and to
- **Before:** map; a scout stands on trap A and cuts it (3 steps); trap B, within 1 block, is ready.
- **After:** map; scout gone, A still there and ready, B used. The eye rests on A.
- **Carries across:** trap A.

## 3. Today
Filmed (`work/f2.avi`): the scout is cut off by the left edge, its digits fall outside the frame, and the loop rings trap B's cars. Saved trap A gets nothing.

## 4. Shots (first time 4.7 s)
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.0-0.55 | Down to both: the scout crouched over A, B up the street behind it. A cable on the road joins them | Map to the distance between them + 120 m, at most 420 | Small blue sparks at the scout's cutters | Sparks brightest | Cutter sparks | A lies open, wires out; B flat, glints | Street |
| 2 | 0.55-0.8 | It works on, does not look up | Still | Cutters | Same | Sparks | none | All |
| 3 | 0.8-1.0 | B goes off, small and far: its own effect, any kind | Knock 5 px | B | B's own light | B's, at 60 % size | B peels | Scout works on |
| 4 | 1.0-1.45 | A blue-white spark runs down the cable from B to A | From there to 116 m, rides the spark, 0.45 s, ease in | The spark, away from B, to the scout | Spark the only bright thing | Spark front, 10 m tail | none | B |
| 5 | 1.45-1.55 | **Contact.** The arc goes through the cutters: the scout stiff, white, legs straight out | Stop 0.09, knock 9 px | Scout | Brightest instant | Arc, 3 hard branches | none | All |
| 6 | 1.55-2.0 | It breaks into 0s and 1s, falling in a ring round A. A's lid snaps shut, wires in | Still | Digits, in to A | A lit by its own colour | Digits | A flat, ready ring | All |
| 7 | 2.0-3.6 | BUSY HANDS slaps (2.0); loop round A alone (2.25-2.6) | Still | Name, A | City -32 % | none | Name, loop | All |
| 8 | 3.6-4.7 | Out | To map 0.55 | A ready, STEP | Calm | none | STEP full | Rest |

The other trap may be any of the five. The spark and the arc are the same for all: that is this combo's picture. What B does to others there shows as always (beads, signs), without a second look.

## 5. Repeats and skips
3 in 48 test raids; with traps close together up to once a raid. Later ones 3.3 s (no shot 2; shot 3 and 4 overlap by 0.15; name 1.0). A press ends it. Reduce motion: scout gone, A ready, B used, name.

## 6. Build list
- **MUST 1 (data, camera).** Two places in one event: B from the frame's corner, A = the corner of the scout in `us`. Keys as in FLASHOVER shots 6 and 8.
- **MUST 2 (effects).** Spark along a street course with a contact time; reuses the front of FLASHOVER with a blue-white tone. Arc at the end.
- **MUST 3 (acting).** Scout cutting: crouched, small sparks. Shared with `unit_signatures`.
- **MUST 4 (marks).** Trap being cut (`found`): on the map group 2's bites (`cut_left`); close, lid open and wires out. Saved: bites gone, lid shut.
- NICE: the cable on the road, thin, only between these two.
- Reused: B's effect, digits, loop, name.

## 7. Open rule questions
- Is A ready again at once? In the browser build the trap stays and the scout is gone, so yes. Default: ready ring at 2.0.
- Upgrade: those beside the scout are stuck 1 or 2 steps. Default: the arc jumps to them, beads.

## 8. Checks
1. Stopped at 0.7 s: "it is busy with something".
2. "What killed it?" What came down the cable from the other trap.
3. "Which trap do I still have?" The one inside the loop.
4. The spark is never confused with fire: no orange in the shot unless B is CAR FIRE.

## 9. Test entry
`fixtures/raid_busy.json`, frame 4, then 5.
