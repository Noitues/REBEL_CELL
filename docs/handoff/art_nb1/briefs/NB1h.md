# Art slice NB1h: notebook art, eighth round (detailed painted images)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Worktree: D:/rc_art/notebook_nb1 (branch art/notebook-nb1, head 6120cdbd7 + this brief). Round tag: NB1h
Ruling (designer 2026-11-26, on D:/rc_tmp/critic/ui/nb1g/nb1g_sheet.png), verbatim:
"Drips look great. The big images need a ton of polish and definition. Look at the reference skull with the circuit
board lines and cracks. Its not basic shapes stitched together. We need the same. For the big robots/bot images we can
take inspiration from transformers and other scifi. Want any image to be more than just basic shapes"
Drips, marble, layout, words: accepted, do not change. Everything stays procedural (code, seeded, no image files).
IP: "inspiration" only: generic mech / robot heads in a transforming-robot / sci-fi spirit; no recognisable
character, faction insignia or logo from any franchise. No human faces (standing rule).
Owns / Not: as NB1g.md (patches only for build files).

## Items (one commit each where files allow)
- NB1h.1 Illustration method: build a small procedural painter for motifs (rendered once per (motif, seed, size) to a
  cached texture at 2x target size, then drawn): layered silhouette -> region shading (light from top-left, cast and
  ambient-occlusion darkening in recesses) -> rim light and specular highlights -> ink linework of varying weight
  (outer contour heavy, inner detail thin) -> detail layers (panel seams, bolts, vents, cracks, circuit traces with
  pads / vias) -> spray texture (overspray, speckle, a drip or two). Not flat polygons.
- NB1h.2 Skull like nb_ref_2: proper cranium / cheekbones / jaw / teeth anatomy, eye sockets with depth, a network of
  cracks and circuit-board traces with solder pads etched into the bone, shading in 3-4 tones plus highlights.
- NB1h.3 Robot / mech heads (at least 3 distinct designs, seeded variants): angular armour plates with bevels, visor
  or glowing eyes, faceplate / mouth grille, antennae / fins / crests, cables, panel lines, bolts; strong silhouette,
  readable at anchor size. Mech mask likewise.
- NB1h.4 Mid / small motifs (gear, chip, bolt, eye, padlock, spray can, terminal, antenna, circuit glyph) get the same
  treatment scaled down: shading, highlight, inner detail, linework.
- NB1h.5 Sheet D:/rc_tmp/critic/ui/nb1h/nb1h_sheet.png: reference skull crop | NB1g | NB1h for the skull; a row of the
  robot / mech designs at anchor size and at 2x; ROSTER and ARCHIVE covers; 4-seed ROSTER strip. In-place capture with
  patches in a throwaway state, reverted. Report cover generate time (ms) with the cache cold and warm. DECISIONS line.

Done when: QUICK `python tools/dev/check.py pre --base 2317a9558` green; test_nb1_notebook_art green via run_tests -j 2
--select (add: motif render deterministic per seed, cache hit); schema smoke + validate_content green; sheet exists;
tree clean.
Stop when: 3 h, or 30 min without progress -> HANDOFF. One windowed Godot under godot_slot3.lock, at most 2 headless.
Report: RESULT block, 12 lines or fewer, with the sheet path, motif list, generate times, and the patches in order.
