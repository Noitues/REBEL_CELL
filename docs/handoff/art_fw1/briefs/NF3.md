# NF3 — card textures for B3d: baked tiles + a recipe, so Godot drops the SVG filters

Rules: docs/process/agent_rules/common.md (skip if missing). Round tag: nf3.
Designer 2026-12-07 (FW4 item 6, LOCK): the card texture gaps go to the fight screen build (B3); the port (local_675ea8e1) now builds
B3d and asks the art lane for the texture files. Orchestrator ruling 2026-12-06: filters reach Godot as reusable textures + a recipe,
never per-card baked composites. Godot's ThorVG ignores feTurbulence / feDisplacementMap / masks; port evidence: the clover zine's
full-size grain rect (feTurbulence) painted plain white (port FWB15b dropped it).

Worktrees in place (no new worktree): D:/rc_art/fw1 (art/fw1 @ bd457316d) read-only for filter params, D:/rc_art/art-pass. Owns:
tools/art_pipeline/port_export/** and docs/handoff/art_fw1/port/refs/textures/card_* + textures.json card entries + a new
port/CARD_TEXTURES.md. Not: existing wheel textures (byte-equal), any card face / layout / layers entry, fw1 generator code, DECISIONS,
CARD_LOCK, D:/Godot/rebel_cell. No godot, no test suite, no installs.

Items (find each filter in the fw1 fourwedge generators; one baked, seamlessly tiling texture each, 1x + @2x, with its params):
1. card_zine_grain: the clover zine's feTurbulence grain (the rect the port dropped) as a tile + blend recipe.
2. card_sticker_grain: the sticker / "1" cost sticker texture (die-cut sticker grain on cost and mark stickers).
3. card_newsprint: the dark newsprint behind VIRUS (and any other card that uses it).
4. card_wax: f12_wax (and spray14 stencil roughness if separate) as a displacement tile (RG = displacement, B 128, like torn_disp) + scale.
5. card_halftone: the dotPat9 halftone (1.6 px dots, 45 deg) as a tile in sticker UV, plus the black zine halftone if different.
6. FORTIFY chevron and gem dots: name which of 1-5 they need and any extra tile.
7. port/CARD_TEXTURES.md: per texture: file, size, source filter (file:line), params, how to composite (blend, alpha, colour, UV space),
   which card roles use it. textures.json entries. A check render: FORTIFY, VIRUS, DRAIN recomposed in Edge from the role SVGs with the
   filters replaced by the baked tiles, vs refs/cards (mean / p99), sheet D:/rc_tmp/critic/nf3/sheet.png (ref | tiles-recomposed).

## Done when
Items 1-7, commit (`QUICK=1 git commit`, explicit paths) in art-pass. Python only via script files, never with cwd D:/rc_tmp.

## Stop when
90 min, or 20 min without progress -> HANDOFF. Report: RESULT block <= 10 lines: sha, files, check numbers, sheet path.
