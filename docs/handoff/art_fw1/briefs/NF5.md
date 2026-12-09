# NF5 — VICTORY / DEFEAT end stamp: stencil stamp over the whole wheel, layered, with a motion recipe for Godot

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf5.
Designer 2026-12-09 (DECISIONS "morning review ... five rulings", item 3), verbatim:
> Make it a stencil stamp in the wedge art style. The animation of it should see the victory stencil letters go down, theb
> layers of paint go down, then peel away the stencil letters. All quite quick. It should cover the whole wheel and be slightly askew
Today the fight ends on a plain VICTORY / DEFEAT panel (capture D:/rc_tmp/captures/fwb_art/sheet.png, frame 6 = loss).

Target state: the word VICTORY (and DEFEAT) as a spray-stencil stamp in the wheel's wedge art style (the spray / splat /
stencil look of the wheel wedges and the SEND IT stamp, wv1 tools/art_pipeline/wheel/), sized to cover the whole wheel,
rotated a few degrees. Sequence, about 1 s in total: (1) the stencil sheet with cut-out letters drops onto the wheel;
(2) two or three paint layers spray down through it (overspray on the stencil, not past it); (3) the stencil peels off
(curling from one corner) leaving the painted word with stencil bridges. Not: a box or panel behind it, a new font look,
text beyond the one word, holo.

Worktrees in place (no new worktree): D:/rc_art/wv1 (@ 28030eb68), D:/rc_art/art-pass (@ c1e243d1).
Owns: new files in wv1 tools/art_pipeline/wheel/ (endstamp_*), art-pass tools/art_pipeline/port_export/export_endstamp.py,
docs/handoff/art_fw1/port/END_STAMP.md and port/refs/end_stamp/**. Not: port/README.md, cards, existing wheel / SEND IT
files (byte-equal), CARD_LOCK, DECISIONS, fw1, D:/Godot/rebel_cell. No godot, no suite, no installs.

Items:
1. Layers as Godot-drawable parts (vector SVG + PNG 1x/2x, no feTurbulence / displacement / masks Godot can't draw;
   grain as tiles like port/CARD_TEXTURES.md): stencil sheet with cut-outs, each paint layer, overspray, the painted word
   with bridges. VICTORY and DEFEAT (colours from port_params.json: ours vs corp).
2. Motion recipe end_stamp_motion.json: per phase t0 / t1 / easing, stencil drop (scale, offset, squash), per paint
   layer reveal, peel (curl axis, corner, angle over time), angle of the stamp, size relative to the wheel radius.
3. END_STAMP.md: files, layer order, blend, how to compose it over the wheel in Godot, what Godot draws itself.
4. Preview: storyboard D:/rc_tmp/critic/nf5/sheet.png (8 frames over the wheel still port/refs/wheel/idle) for VICTORY
   and DEFEAT, plus an animated preview (GIF or HTML at D:/rc_tmp/critic/nf5/) composed only from the kit layers + json.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in wv1 and art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
120 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet + preview paths, total duration, angle.
