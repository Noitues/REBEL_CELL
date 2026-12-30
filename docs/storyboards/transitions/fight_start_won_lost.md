# Start, won, lost: one door, no cut
Drawn: `fight_start_won_lost.jpg` (real frames of the room, plates laid in; the one-sided rings are turned copies, for the board only).

## 1. Idea
**Start:** I see the lock from the street and go to it. **Won:** it was a lock, and now it is ours: it breaks in two and the door opens on what they kept there. **Lost:** the door stays shut and the last thing that comes out of it is a photo.

## 2. From and to
- **Start:** from the street, room chosen, press. To the fight at rest, eye on their name, then the hand.
- **Won:** from the last fall. To loot, three things in the store, one to pick. Then D2, the street.
- **Lost:** from the last hit. To D3, shot 2.
- **Carries across:** the ring on its door, in all three.

## 3. Today
The camera flies in and stops (rooms, second version); wheels slide in over the page. Won: a loot page lies on the shut door. Lost: FLATLINED on a grey wheel. Wrong: the fight is not in the place, and winning changes nothing in it.

## 4. Shots
**Start** (inside C1: no second added)
| # | Time | What happens | Camera | Eye | Light | Quiet |
|---|---|---|---|---|---|---|
| S1 | 0.00-0.20 | The street loses power; the room with the ring keeps it | sets off | the ring in the window | room full | street |
| S2 | 0.20-0.55 | In at the window | C1's flight | ring, only growing | full | |
| S3 | 0.55-0.75 | It stands | still from 0.60 | ring | falls to 0.42 in two steps | all |
| S4 | 0.75-0.95 | Needles bite; its name and rule; our hand | still | needle, name, hand | | room |
| S5 | 0.50-1.20 | Elite, boss instead of S3, S4: light out but for red, ring alone at 1.25, it settles, the word lands | still | ring, word | darkest | all |

First turn: their wedges are JAMMED (rule), so the start reads as a machine asleep.

**Won**
| # | Time | What happens | Camera | Eye | Light | Quiet |
|---|---|---|---|---|---|---|
| W1 | 0.00-0.50 | The last wedge turns ours; papers and hand drop; needles let go; 0.25 s nothing | still | the last wedge | room up in our lime, two steps | all |
| W2 | 0.50-0.85 | The ring breaks along the door's seam; each leaf slides into the wall with its half | still | the gap | light from the store falls on the floor | |
| W3 | 0.85-1.10 | Three things stand there; the pay counts up at the frame | still | the middle one | store is the lightest place | ring halves |
| - | wait | Pick one, or take nothing | | | | |
| W4 | D2, 0.8 | Backwards out of the window; door open, light on | D2's | our lit room getting small | | |

**Lost**
| # | Time | What happens | Eye | Light |
|---|---|---|---|---|
| L1 | 0.00-0.50 | The hit that ends it; what is still ours drains from the top; the ring stands | hub | room to a third of the rest's |
| L2 | 0.50 | The photo comes up out of the hub, already in the middle: D3 shot 2 | photo | photo lightest |

From there D3 as approved; at its shot 3 ring, collar and hand fall as bits and the camera's way out shows the street, no cut.

## 5. Repeats and skips
Start and won about 8 times a run. Start 0.95 s (C1's length, elite 1.2); won 1.10 s, then the player's own time. A press ends the move and does nothing else; after won it never picks. **A panel in the middle:** start ends first, then the panel; won and lost stand still and go on. Reduce motion: end states.

## 6. Build list
- MUST staging: leaves that slide, one shallow store behind them ("rooms").
- MUST effects: the ring in two halves (the same picture drawn twice, each half cut at the seam).
- MUST light: lime up in two steps; the store's light.
- MUST UI: loot as things in the store instead of the page on the wall (D1, "runend").
- MUST acting: photo from the ring's hub (D3).
- NICE: rack: every floor's window lights as its door opens.
- Reused: C1, D2, elite heartbeat, drain, bits.

## 7. Open questions
1. "Rooms" keeps those doors shut as scenery. Default: they open here only, by winning; that is no cut, somebody opens them.
2. A boss that ends in its own way (one mass; no twelve wedges): default W2 the same, from its last hit.
3. Loot of more than three things: default two rows on the same shelf.

## 8. Checks
1. Stopped at S2: where does the fight happen? (points at the ring)
2. Won, sound off: what did I open?
3. Every frame between press and loot, and between loot and street: no frame without room or street in it.
4. W3 and L2 side by side, small and grey: light door, dark door.
5. The ring's middle does not move from S3 to L2.

## 9. Test entry
`rooms_lab.tscn -- --edge=C1`, `C1e`, `D2`; fights `solace_router` turn 4 (won), `solace_lost` turn 3 (lost).
