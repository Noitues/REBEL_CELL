# BIO1 — the real biohazard symbol, one mask-free vector, everywhere VIRUS is drawn

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: bio1.
Designer 2026-12-07: "reference a real biohazard symbol, currently it looks a little off" + crisp, not blurry.
Today: fw1 tools/art_pipeline/fourwedge/fw13_lib.js bioPic13 (home-made lobes + SVG masks; Godot's ThorVG ignores masks,
so the port rebuilt it by hand: port-b/fw-lab tools/fw_lab/fw_bio_glyph.gd). The wheel (wv1, wheel/*.js) draws VIRUS on
wedges, status tags (statusWV) and the red SEND IT stamp.

Worktrees (edit in place, no new worktree, D: is nearly full): D:/rc_art/fw1 (art/fw1 @ eaae46e47),
D:/rc_art/wv1 (art/wv1 @ befeeb05b), D:/rc_art/art-pass (port kit). Owns: the VIRUS glyph code in fw1 / wv1,
docs/handoff/art_fw1/port/** and tools/art_pipeline/port_export/** in art-pass. Not: DECISIONS.md, CARD_LOCK.md,
D:/Godot/rebel_cell, any other pictogram. No godot, no test suite.

Items:
1. A script (tools/art_pipeline/port_export/bio_symbol.py, Python, shapely or pure geometry) builds the standard
   biohazard symbol (the 1966 Dow construction: three interlocking rings with the centre ring and the cut-outs, standard
   proportions; cite the proportions used in a comment) as ONE compound path, no masks, no clip paths: the white body,
   plus the ink outline as a second single path (the body grown by the current outline width). Writes
   port/refs/icons/biohazard.svg, biohazard_outline.svg and biohazard.json (path d, fill rule, viewBox, outline width).
2. Swap bioPic13 (cards) and the wheel's VIRUS glyphs to that path, same size, position, colours and spray / paint
   treatment as now. No masks left in the VIRUS glyph.
3. Rebuild the outputs and re-export the port kit: export_cards.py, export_wheel.py, export_wheel_layers.py,
   export_params.py, export_icons.py, then export_paint.py --only place (export_wheel.py drops `placements` from
   _state.json) and export_bands_v3.py. Restore refs/atlas/atlas.json from git if it loses atlas_cell / png_size.
4. Contact sheet D:/rc_tmp/critic/bio1/sheet.png: old | new at 3x for a VIRUS card, a wheel status tag, a VIRUS wedge
   and the red SEND IT stamp, plus a real biohazard reference drawn from the same script at 3x.

## Done when
Items 1-4; commits (`QUICK=1 git commit`, explicit paths) in fw1, wv1 and art-pass; README of port/ notes bio1.
Python only via script files, never with cwd D:/rc_tmp.

## Stop when
90 min, or 30 min without progress -> HANDOFF. Report: RESULT block <= 12 lines: the three shas, sheet path, the
proportions used, anything not swapped.
