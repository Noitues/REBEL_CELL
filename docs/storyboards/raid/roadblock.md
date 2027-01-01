# ROADBLOCK: they turn away, a truck breaks it, it is moved
Drawn: `roadblock.jpg`. Facts: `raid_hand.json` 12-15, `raid_wall.json` 4-7. Metres = picture width.

## 0. Set down, as built (1 Jan 2027)
On the map (`RaidBoardSlam`). In the picture in which it lands the red line through it breaks: a gap at the block, its two ends spring aside and lie there for 0.6 s, with a small thud of dust and a jolt of the map. The way round is written at once, in one go, and stands about 0.4 s later. A car brakes late and nudges the block. Nothing waits for it.

## 1. Idea
The same wall says: *not this way* (they turn), *not for long* (the truck), *not here any more* (we moved it). Only the second is a scene: their own wall dies; it cost the truck time, and now the street is open for all.

## 2. From and to
**From:** map, mark on its street. **To:** map, STEP ready, the mark elsewhere, or rubble in its place. **Carries across:** the stripes: on mark, wall and pieces.

## 3. Today
`wall.avi` 1.2-4.4 s. Good: weight, dust, striped pieces.
- The camera lands on a truck at the wall, which only then backs off.
- After the crash it stands in its dust for 1.7 s. It should drive on.
- The wall looks whole until its last blow; on the map its mark is then simply gone.
- Nothing shows that a late wall turned somebody.

## 4. Shots
### A. They meet it and turn away: map only, inside their step, 0.45 s
For a wall that went up right before them; the others they plan round.
| # | Time | What happens | Eye |
|---|---|---|---|
| A1 | 0.0-0.22 | The wall slaps down across their street | Stripes |
| A2 | 0.22-0.45 | The white tick of each unit that wanted this street swings to its new one, nearest first | Tick |

If the rules hold them for it: symbols jolt back, **lime** beads, +0.3 s.

### B. A truck breaks it: close look, first of the turn, 3.2 s
| # | Time | What happens | Camera | Eye, and what leads it | Light and value | Effects | Marks and UI | Quiet |
|---|---|---|---|---|---|---|---|---|
| B1 | 0.0-0.6 | STEP. The truck reverses from the wall | Map to 230 m, truck left, wall right, open street beyond | The truck: it moves | Lamps of the barrier blink | none | Blueprint out; panels away | Those behind it |
| B2 | 0.6-0.8 | Headlamps go up onto the wall: stripes glare | Still | The gap between them | Wall is the brightest thing | none | none | All |
| B3 | 0.8-1.15 | It charges: nose down, 60 m | Still | With the truck, left to right | Light on the wall narrows | Spray from the wheels | none | Shops |
| B4 | 1.15-1.35 | Crash: two frames held, then slabs fly the way it drove | Knock 14 px | The plough | 2 frames white, hard | Pieces, sparks forward; dust low, to both sides | Mark breaks on the map too | none |
| B5 | 1.35-2.1 | It drives on over the last slab, a bump, and brakes with its tail past the wreck | Pans 25 m with it | Red square coming out of the dust | Tail lamps red-lit dust | Dust settles behind it | none | Pieces lie |
| B6 | 2.1-2.6 | The gap. One barrier lamp blinks twice and dies | Still | Down the open street | Street lamps beyond | Dust thins | none | Truck |
| B7 | 2.6-3.2 | Out | To map, 0.6 s | The street, cyan and open again | City back | Rubble stays | STEP back | The rest |

**The steps before it** (two; four with a GARAGE): map, one blow a STEP, 0.3 s: the square nudges, the mark jumps and loses a stripe.
**A second wall in the same turn:** map, 0.7 s: nudge, mark breaks in halves, dust puff; the square goes on with its next step.

### C. Moved while they walk: map only, 0.6 s after the drop
| # | Time | What happens | Eye |
|---|---|---|---|
| C1 | 0.0-0.22 | It slaps down in the new street; the old outline wipes off | New place |
| C2 | 0.22-0.6 | Ticks swing where their way changed; a truck that was ramming the old one rocks forward and stops | Ticks |

### D. It comes down (planning): map only, 2.5 s, blocks nothing. Built in `raid_board_slam.gd`, numbers `SLAM_*`
| Time | What happens | Eye |
|---|---|---|
| 0.0-0.22 | It falls and lands: knock, dust to both sides, the edges of the street jump | The bar |
| 0.36-0.62 | A car on its way there brakes late (tail lamps, tyre marks, it slews) and touches it; the bar gives 6 px and swings back | The car, then the bar |
| 0.8-1.0 | The rest of their line is wiped; the line stands flat against the bar | Red against the stripes |
| 1.0-1.5 | It feels to the wrong side, takes that back, feels to the right one | The feeler |
| 1.5-1.8 | It is written on from its corner, in one direction | Along the red line |
| 1.5-2.5 | The car backs off and is gone | none |

A street too short for a car has none; a street their line did not use has no line. Reduce motion: bar and line are there.

## 5. Repeats and skips
A: several a raid. B: about one; later in the same raid 2.3 s (B2 and B6 go). C: once a round, more with a GUNNER. A press ends any. Reduce motion: rubble, mark gone.

## 6. Build list
**MUST**
1. Camera and timing: the truck backs up while the camera comes down (`ram_charge` split into back, aim, charge).
2. Acting: the truck drives on (B5) and stays beyond the wreck until the camera is out.
3. UI: wall mark wears: one stripe less per step, then broken in two.
4. UI: ticks swing (A, C).
5. Data: `smash_left`, `smash_of` per truck.

**NICE** effects: cracked wall model. **NICE** light: headlamps on the stripes.
**Reused:** `_burst`, debris, dust, sparks, `barrier` mark.

## 7. Open rule questions
- After the crash the rules have the truck at its corner, and it may next go another way (`raid_wall` 7: it does). Default: it drives through in the film; the map shows it at its corner.
- Beads for holds without a trap are JAM yellow today. Default: lime.

## 8. Checks
1. "What is different now?" - "The street is open."
2. Does the truck drive on before the camera leaves?
3. Stopped at 0.7 s: can they say what will hit what?
4. One step before it breaks: can they see it on the map?

## 9. Test entry
A: `raid_hand.json` 14 to 15. B: `raid_wall.json` 5 to 6. Steps before: `raid_found.json` 1-5. C: `raid_hand.json` 12 to 13.
