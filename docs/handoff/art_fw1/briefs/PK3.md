# PK3 — port kit pass 3: paint textures and splat stamps as Godot-composable assets

Rules: docs/process/agent_rules/common.md (skip if missing). Read: docs/handoff/art_fw1/port/README.md, UNREACHABLE.md.
Base: art-pass @ the commit adding this brief (PK2 = 11b1bc22). Round tag: pk3. Sources READ-ONLY: D:/rc_art/wv1
(art/wv1 @ 89aca5f49), D:/rc_art/fw1 (art/fw1 @ eaae46e47). Port pass 2: D:/rc_tmp/captures/fw2/parity_sheet.png +
parity.json (3/97 in band; painted-wedge edge SSIM 0.35-0.55 vs min 0.6-0.7 because Godot's SVG importer (ThorVG) skips
wvTorn, wvBlot, wvGrain and the f14 spray filters; the 58 "other" splat / stamp elements are not drawn).
Owns: docs/handoff/art_fw1/port/** and tools/art_pipeline/port_export/** in art-pass. Not: fw1 / wv1, DECISIONS.md,
D:/Godot/rebel_cell. No fonts download, no test suite, no godot.

Ruling (orchestrator, 2026-12-06): the port gets ASSETS it composites with its own seeds, not per-still baked composites
(a picture is not a hand-off; Godot must draw any wheel state, not only the 5 stills).
Items:
1. Filter outputs as reusable textures: the wvTorn torn-paper edge (as an edge-displacement / alpha mask texture plus
   the parameters to apply it to any wedge polygon), wvBlot and wvGrain (tileable, greyscale, with the blend mode and
   strength used), the f14 spray stencil roughness (tileable mask + params). PNG, 1x and 2x, in port/refs/textures/.
   Document the exact composite recipe per layer (order, blend, opacity, scale) in port/PAINT_RECIPE.md.
2. Proof: for 3 wedges of idle_clean (one ours, one corp, one with a pooled drip), rebuild the wedge from the polygon +
   these textures with a script that only does what a Godot shader can (sample, multiply, mask, offset), and report
   parity_v2.py numbers against the reference wedge region. Aim: inside the v2 bands.
3. The "other" elements (splats, stamps, flecks, scan / flash splats): a sprite atlas (each unique shape once, PNG +
   SVG) and per-still placement lists (id, sprite, x, y, scale, rot, colour, blend, alpha, z) in each _state.json,
   plus the rule that places them (what event spawns which splat, count, spread) in PAINT_RECIPE.md.
4. Outline check: list the white / yellow outline widths and alphas used per SEND IT still (the port's are too strong).

## Done when
Items 1-4 in port/, README updated (pk3). `QUICK=1 git commit` with explicit paths. Python only via script files,
never with cwd D:/rc_tmp.

## Stop when
2 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 12 lines: paths, the proof's numbers vs bands,
what could not be exported.
