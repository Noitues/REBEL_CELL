# RAID_R7 — raid on the real city: a painted grid, obvious effects

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: raid_r7. Follows RAID_R6 (fw1 f6e41858c
raid_r6_*; art-pass 502fd8fa5 RAID_IDEAS R6; base captures D:/rc_tmp/raidcity/*). Designer 2026-12-12 (DECISIONS "RAID_R6
rejected; a painted grid and much more obvious effects (RAID_R7)"):
> None of those look good. Need some semblence of a grid painted on so we can understand, need to make our new effects much more obvious.
Spec / standing rules / theme rule as in RAID_R1.md. Designer's earlier needs still hold (RAID_R6.md): execution shows
the real 3D city, the camera may move / zoom; planning is mostly overhead.

Targets:
1. A grid painted on the board: every road cell and perch (roof) cell of the site block and its surrounding roads gets a
   visible cell grid ON the surfaces (projected through the capture's camera json: lot squares split into the spec's
   cells; roofs at roof height, roads at ground). Readable at 1x in the overhead and the 3/4 shot. Show 3 grid
   treatments, A / B / C, e.g. A spray-painted chalk grid by the cell (hand-made, slightly uneven lines + cell tick marks),
   B the corp's printed survey grid (crisp cyan lines, cell coordinates at the edges, hazard corners), C taped grid
   (tape strips along cell edges on roofs, painted lines on roads). Same grid in planning and execution.
2. Focus: the site block and its roads lit / full colour, the rest of the city dimmed and desaturated (still 3D, still
   there), so the board reads first.
3. Obvious effects (much bigger and brighter than R6, roughly R5's sizes, but on the grid): stacks as the wheel's type
   stickers filling a cell; perch reach as filled cells; corp routes as chevrons running cell by cell (bright, but the
   grid stays visible under them); next-wave units at road entries; hits as big spray splats on the struck cell; an
   intel pull as a LEAKED blast on the spot's cell + the fall meter.
4. Frames on the real captures: planning overhead (planning.png) and execution 3/4 (execution.png) per grid treatment
   (6 frames), plus one action close-up (action_a) of a hit for the best-looking treatment.
5. Sheet D:/rc_tmp/critic/raid_r7/sheet.png (rows A / B / C: planning | execution); RAID_IDEAS.md R7 section.

Owns: fw1 tools/art_pipeline/raid/raid_r7_* (new, may import raid_r1-6), art-pass RAID_IDEAS.md (R7 section). Not: kit
refs, DECISIONS, STANDING_RULES, CARD_LOCK, wv1, D:/Godot/rebel_cell (read only). No Godot window, no suite, no installs,
no paid image tools. Existing worktrees only; explicit paths.

## Done when
Items 1-5, commits (`QUICK=1 git commit`, explicit paths). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
150 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, one line per treatment.
