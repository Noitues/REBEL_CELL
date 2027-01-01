# Group: opening, planning, walking
Seven boards, all on the map, camera still after arriving.

## Shared pieces
- **A. Cue list for the map**: marks and panels start in order, keyed to facts of the frame, never two at once; a press jumps to the end.
- **B. A red line that changes only where it changed**: wipe the old part (0.12), write the new (0.28), be used up from behind as they walk. In every board but crew_post.
- **C. Pips that land** in a card when the hand changes: crew_post, plan_place, turn_end.
- **D. Fresh corner**: a sticker that can still be taken back has a corner up; START presses all flat.
- **E. Streets as light**: where a piece may go is lit, the rest at 25 %.
- **F. Bits in a stream** from a card to a place: burn_card, also Backdoor and Leak (group 3).

## Pause, HQ and crew panels (ruling 2026-12-30)
Open in every phase; time stops, then goes on from the same frame. Spot kept free (proposal to that group): left edge between order and crew rows (x 16-200, y 340-525 at 1280x720).

## Rhythm over one raid
| Sequence | A raid | Length |
|---|---|---|
| raid_open | 1 | 5.0 s, later 3.0 |
| crew_post | 3-4 | 0.45 |
| plan_place | 10-14 | 0.22 / 0.65 |
| plan_extras | 0-4 | 0.3-0.9 |
| START | 3 | 1.5, later 1.0 |
| STEP | 28-45 | 0.45 |
| turn_end | 2 | 2.0 |
| burn_card | 0-1 | 1.3-2.2 |

Under 45 s in all.

## Conflicts
- A trap's glow and turn_end want the same moment: turn_end wins, the glow waits for START.
- burn_card and a close look: the close look ends first.
- raid_open starts on the last frame of `flow`'s city hand-over: the site must already wear its crosshair there.
- The crosshair knocks near the site (start_walk 7); `at_the_door` (group 4) must begin on that.

## Open rule questions
1. **Bridges in planning.** The task says yes, the rules no. Default: the rules.
2. **Group 3 is given away** from the start by order and map; the rules' own `known` hides it. Default: black bar and no ring until group 2 has come.
3. **START takes the first step.** Default: yes.
4. **RUN is missing** (browser build has it). Default: hold STEP.
5. **The line that brings the next group sooner** is not shown. Default: not shown.
6. **KILL SWITCH may hit a unit not on the map.** Default: allowed; its ring goes dark.

## Order to build
0. Two bugs: `report.visible` hides order, cards, crew and red line all raid (`raid_board_view.gd`, `_make_way`); burn cards flash at the top for one frame at START.
1. B, then start_walk and plan_place.
2. A, then turn_end and raid_open.
3. C, D, E with crew_post.
4. burn_card (F). 5. plan_extras; the bridge model last.
