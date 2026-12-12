# RAID_R5 — raid look round 5: one layer at a time, cell markup on the map (critic-moderated)

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: raid_r5. Follows RAID_R4 (fw1 3dc41a559
raid_r4_plates.py; art-pass e13529844 RAID_IDEAS R4; sheet D:/rc_tmp/critic/raid_r4/sheet.png). Same rules as RAID_R1.md.
Critic scores so far (best per round): R1 7, R2 7, R3 8 (R3b), R4 7 (read 6, clutter 5, stakes 8). The overnight stop
rule: if this round does not beat 8, the loop stops and 3 alternative directions get written instead.

Base = R4 (torn zine page frame, bigger map). Fixes:
1. Density: one layer pops at a time. Plan: routes + next-wave units ON their routes (the corp's units drawn at the
   road entry, large) pop; reach footprints of perches you are not acting on fade. Resolve: stacks and hits pop, routes
   fade. The four stack types get distinct silhouettes + colours = the wheel's own type icons as white-rim die-cut
   stickers (no outline), one sticker per stack type; no icon pairs to decode.
2. Stakes: one big fall meter: the HQ bar + 5 intel slots merged, the 5th slot clearly "SITE FALLS" (big, marked, not
   typewriter text); threat numbers tied to their road (the plate sits on the road it counts).
3. Cell markup on the map: the 3D block stays the corp's printed world; our layer is visibly hand-made: grease-pen
   reach and arrows, spray for uncovered roads, tape on perch polaroid, stickers for stacks. LEAKED, the torn card and
   the boss CLOSED road carry the same hand-made attitude (the corp's stamp may stay printed).
Keep: the torn page frame, the red pen line from the fall meter to the intel spot, the calm resolve, the boss frame.

Items: R5 plan + resolve + boss plan at 1920x1080; sheet D:/rc_tmp/critic/raid_r5/sheet.png (R3b | R4 | R5 plan row
+ resolve row); RAID_IDEAS.md R5 section.

Owns: fw1 tools/art_pipeline/raid/raid_r5_* (new, may import raid_r1-4), art-pass RAID_IDEAS.md (R5 section). Not: kit
refs, DECISIONS, STANDING_RULES, CARD_LOCK, wv1, D:/Godot/rebel_cell (read only). No Godot window, no suite, no installs,
no paid image tools. Existing worktrees only; explicit paths.

## Done when
Items done, commits (`QUICK=1 git commit`, explicit paths). Python only via script files, never with cwd D:/rc_tmp.

## Stop when
120 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 8 lines: shas, sheet path, what changed.
