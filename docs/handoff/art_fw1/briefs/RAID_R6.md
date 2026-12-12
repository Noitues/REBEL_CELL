# RAID_R6 — raid on the REAL city: tactics-genre looks (execution city-first, action cam, overhead planning)

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: raid_r6. Designer 2026-12-12 (DECISIONS "raid
look needs (before picking a direction) (RAID_R6)"):
> 1. During execution: need to clearly see the 3d city the raid is happening on. So lets shrink yhe icon sizes or find alternatives to visualize it. The route is very loud, and we can reduce the loudness of it. See xcom or other xcom like games for concepts.  Show me some xcom style looks
> 2. Execution: camera can move to zoom and frame the action better
> 3. Planning: can we see this view? Thinking we have a mostly overhead look to better visualize the strategic placement
Earlier rounds (stand-in block): RAID_IDEAS.md R1-R5, best R3b (torn zine page, 8/10), R5 (type stickers, one fall meter).
Spec + standing rules + theme rule as in RAID_R1.md. Tactics-genre conventions only (ground-projected thin overlays,
small floating unit plates, subtle path lines, action camera); our own art; nothing copied from a specific game's UI.

Base images (REAL city, from the port): D:/rc_tmp/raidcity/ (planning overhead, execution 3/4, action close-ups A / B,
camera json / masks if present). Overlays must sit on the real roofs and roads (use the masks / camera if given).

Items:
1. Execution, 3 looks on the 3/4 shot, city first (overlays small, the city carries the scene):
   X1 "projected" — thin ground-projected route lines (dashed, low alpha, only the next 1-2 cells bright), small unit
      plates floating above units (type icon chip + HP pips), cover / reach as a faint ground decal;
   X2 "in-world light" — no route lines while units move; routes only as faint road-surface glow ahead of each unit, our
      stacks as small sticker chips on roof edges, hits as spray splats + LEAKED on the building itself;
   X3 "minimal HUD" — only a tiny marker per unit and one countdown meter in a corner; everything else shown by the
      action camera (frames 3-4).
   Each: one wide frame + one action close-up frame (the camera moved in on a hit or an intel pull).
2. Action camera: a 4-frame storyboard (wide -> push in on the unit reaching an intel spot -> the pull / LEAKED beat ->
   pull back to wide) on the real shots, with camera notes (what triggers a move, how long, when it returns).
3. Planning, 2 looks on the overhead shot: P1 tactics grid (perch cells and reach as clean ground tiles, routes as
   arrows, stacks as type stickers, next-wave units at road entries), P2 the cell's zine page over the overhead (R3b's
   torn-page frame, grease-pen marks on the real block). Mostly overhead, placement-first.
4. Sheet D:/rc_tmp/critic/raid_r6/sheet.png (execution X1-X3 wide + close, storyboard, planning P1-P2); RAID_IDEAS.md R6.

Owns: fw1 tools/art_pipeline/raid/raid_r6_* (new, may import raid_r1-5), art-pass RAID_IDEAS.md (R6 section). Not: kit
refs, DECISIONS, STANDING_RULES, CARD_LOCK, wv1, D:/Godot/rebel_cell (read only). No Godot window, no suite, no installs,
no paid image tools. Existing worktrees only; explicit paths.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
150 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, one line per look.
