# BIO2 — red SEND IT stamp: crisp real biohazard, bigger and bolder

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: bio2.
Designer 2026-12-07: "A, crisp and bold" (the red stamp in a ring that lands on a wedge during SEND IT; see
D:/rc_tmp/critic/fw6_sendit_row.png: ours = torn solid red blob, Godot = thin crisp symbol, both too weak).
BIO1 (art-pass 1218c3a4, fw1 822c023c7, wv1 3f418804d) put the real symbol in port/refs/icons/biohazard.json; the
wheel's SEND IT stamp still renders a torn blob (outline + body under the wvTornP filter) in mid_sendit_corp_attack.

Worktrees in place (no new worktree): D:/rc_art/wv1 (art/wv1), D:/rc_art/art-pass. Owns: the SEND IT stamp code in
wv1 tools/art_pipeline/wheel/*.js, docs/handoff/art_fw1/port/** and tools/art_pipeline/port_export/** in art-pass.
Not: DECISIONS.md, cards (fw1), other glyphs, D:/Godot/rebel_cell. No godot, no test suite, no installs.

Items:
1. The stamp draws the BIO1 body path crisp: no wvTornP / torn / blur filter on the glyph (the ring may keep its look).
   Bigger: glyph about 75% of the ring's inner diameter. Bolder: body grown so arms read at 1x (e.g. the body plus a
   same-colour stroke of ~25% of outline_width; pick by eye at 1x and 2x). Same red, same ring.
2. Export the bold stamp glyph as one path too: port/refs/icons/biohazard_stamp.svg + an entry in biohazard.json
   (stamp_d, grow px, size ratio to ring). Godot draws it from there.
3. Rebuild + re-export: export_wheel.py, export_wheel_layers.py, export_params.py, then export_paint.py --only place
   and export_bands_v3.py (export_wheel.py drops placements). If atlas.json loses atlas_cell / png_size, re-run
   export_paint_sprites.py.
4. Sheet D:/rc_tmp/critic/bio2/sheet.png: the mid_sendit_corp_attack wheel at 1x, old | new, plus both stamps at 3x.

## Done when
Items 1-4, commits (`QUICK=1 git commit`, explicit paths) in wv1 and art-pass, port README notes bio2.
Python only via script files, never with cwd D:/rc_tmp.

## Stop when
60 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: shas, sheet path, size + grow used.
