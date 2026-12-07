# PK2 — port kit pass 2: vector layers, icons, SEND IT lighting numbers, a band metric a seeded port can meet

Rules: docs/process/agent_rules/common.md, then combat.md (if missing, skip). Read: docs/handoff/art_fw1/port/README.md,
UNREACHABLE.md, PORT_HANDOFF.md. Base: art-pass @ the commit adding this brief (PK1 = 438cf24c). Round tag: pk2.
Sources READ-ONLY: D:/rc_art/fw1 (art/fw1 @ eaae46e47), D:/rc_art/wv1 (art/wv1 @ 89aca5f49). Port's first pass:
D:/rc_tmp/captures/fw1/parity_sheet.png + parity.json (0/91 regions in band).
Owns: docs/handoff/art_fw1/port/** and tools/art_pipeline/port_export/** in art-pass. Not: fw1 / wv1, CARD_LOCK.md,
DECISIONS.md, D:/Godot/rebel_cell, any font download. No test suite, no godot.

Port's gaps (pass 1): card shield shape, title tilt, sticker outline, halftone, rivets; wheel forecast pen layer missing
(TAKE / LOSE captions, chalk arches, struck numbers); SEND IT dim / corp flash glow / red splat scan ring / white
outline; wedge icons are placeholder polygons.

Items (all exported by the rerunnable exporter from the generators, never hand-copied):
1. Cards as vectors: the generator's SVG per card (65), and for each card its layers split (die-cut / sticker body /
   halftone / art items / number / marks / title with its transform) as separate SVGs + a layer list JSON. FORTIFY first.
2. Wheel per still: separate layer SVGs (paint per wedge, plates, forecast pen layer, SEND IT effects, tags), plus the
   pen layer as stroke data JSON (polyline points, width, colour, caption text + font + transform). Ruling (orchestrator,
   2026-12-06): the lab draws the pen layer from this data with the grease-pen kit, not from state guesses.
3. Wedge icons (sword, shield, cross, virus and every pictogram used on wedges / tags) as SVG + PNG at 1x / 2x.
4. SEND IT lighting per still as numbers in each _state.json: overlay alpha per wedge, glow radius / colour /
   intensity, flash ring radius / colour, white outline width, scan ring geometry.
5. Band metric: per region, compare after a Gaussian blur sigma 4 px at 1x, plus an edge-structure score (e.g. SSIM on
   the Sobel edges). Calibrate: re-render each reference with 3 different paint seeds and measure ref vs reseed; propose
   bands = worst reseed x 1.25. Write metric + bands to refs/bands.json (v2) and a short script the port can run
   (tools/art_pipeline/port_export/parity_v2.py, reads ref, test, mask; prints JSON verdicts).
6. Fonts: list in port/FONTS.md each family used, weights, where used, licence, and whether it is already in
   art-pass assets/fonts/ (Anton, Permanent Marker, IBM Plex Sans Condensed are). Do NOT download fonts.

## Done when
The six items are in port/, README.md updated (what's new in pk2). Spot-check FORTIFY layers recomposed = its PNG
(write the diff numbers). `QUICK=1 git commit` with explicit paths. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
2 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 12 lines: paths, calibrated band numbers, what
could not be exported.
