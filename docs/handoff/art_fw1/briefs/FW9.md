# FW9 — four-wedge round 9: three tracks (shape + position, colour + texture, lettering), no words, no plus signs

OPUS-BECAUSE: continues the Opus FW7-FW8 rounds; the designer judges these on taste (texture, lettering, composition),
where the earlier Sonnet rounds were rejected as flat.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at 5d2864804 (FW8). Round tag: fw9. Generators: tools/art_pipeline/fourwedge/
(build_fw8.py, fw8_*.js; FW7 emblem rendering in fw7_lib.js). FW7 / FW8 sheets: D:/rc_tmp/critic/fw7/, fw8/. Designer
reference: D:/rc_tmp/critic/fw7/designer_ref_emblems.jpg. Card text (READ-ONLY): D:/Godot/rebel_cell/.claude/worktrees/
four-wedge-proto-abf076/docs/handoff/fourwedge/CARD_FACE_TEXT.md. Rulings: art-pass DECISIONS "2026-12-05 FW8 review"
(designer's words + target) and the FW / red entries above it.
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW9 section), renders in D:/rc_tmp/critic/fw9/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell.

Fixed for every track:
- D-pad (ATTACK top, HEAL right, DEFEND bottom, STATUS left); the SWORD rotated 45 degrees; a CIRCLE drawn round the
  D-pad area, icons may extend past it. Buster sword / heater shield / virus orb / patch plus. ATTACK crimson #ff2a5f,
  DEFEND cyan, HEAL mint, STATUS UV purple.
- On the sticker: the TITLE and NUMBERS only. No lobe words: a word effect (IMMUNE, CLEANSE, MOVE, HURT FOES, HEAL SELF,
  BLOCK HEALS, WOUND, HAS BLOCK, ...) becomes a small pictogram on that emblem (design them: e.g. IMMUNE a crossed-out
  dot, CLEANSE a sparkle, MOVE an arrow pair). No plus signs ("1" not "+1"); a minus sign only on a negative value.
- FW8's spray / drips / paint grain are rejected: none of it.
- Cards: AMP, VIRUS, DRAIN, FOLLOW-UP (big x2 as a number). Unique stickers stay (RANGE fan with the number on it,
  OVERCLOCK loop, SPIKE star) and get the same rules.

Three tracks, each its own sheet, each varying ONLY its own thing (the other two held at a neutral default), so the
designer can pick one answer per track:
1. fw9_shapes.png — icon shape and position: at least 5 variants of the D-pad + circle (circle as a ring, a disc, a
   gauge with ticks, a target reticle; icons sitting on / breaking the circle; arm lengths; hub size; sword 45 degrees
   pointing NE vs NW). Flat neutral colour.
2. fw9_textures.png — colour and texture: at least 8 fills on the same shape: halftone dots (sizes, two-colour), caution /
   hazard stripes (diagonal, edge-only, one emblem only), risograph two-ink misregistration, photocopy grain / toner,
   cut-paper / collage layers, ransom-note cut-outs, screentone gradients, a mixed set (each category its own texture).
   Category colour must still read instantly at 1x.
3. fw9_lettering.png — words and lettering: numbers in at least 5 styles (stencil, chunky marker, LCD / segment,
   ransom-note cut-out, rubber stamp), and the TITLE as a stylized word / logotype for AMP, VIRUS, DRAIN, FOLLOW-UP
   (3 treatments each: e.g. glitch-sliced, sticker-bomb tag, ransom-note, stencil-on-tape). Plus the pictogram set for
   the word effects.
4. fw9_combo.png — your best pick from each track combined, the four cards at 2x and a 1x starter hand.

## Done when
The four sheets above in D:/rc_tmp/critic/fw9/, each labelled, readable shrunk to phone width (split if needed). View
every render and iterate before handing back. FW1_NOTES "FW9": your pick per track, <= 5 questions.
`QUICK=1 git commit` on art/fw1. Never run python with cwd D:/rc_tmp; python only via script files. No test suite run.

## Stop when
2.5 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: sheet paths, picks, weak spots, questions.
