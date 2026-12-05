# FW3 — four-wedge round 3: category marks round the sticker edge, no marble, pen on our wedges, clinical corp

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at 0efaa6878 (FW2). Round tag: fw3. Generators: tools/art_pipeline/fourwedge/
(build_fw2.py; regenerate as in FW1_NOTES "FW2"). FW2 sheets: D:/rc_tmp/critic/fw2/. Rulings: art-pass DECISIONS
"2026-12-04 FW2 review" (designer's words + target) and the two FW2 reference entries above it (slap stickers, DV8 fill).
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW3 section), renders in D:/rc_tmp/critic/fw3/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell (read-only there).

Items:
1. Card stickers: the four category marks (ATTACK, DEFEND, HEAL, STATUS) go around the sticker's edge, each at a FIXED
   position identical on every card (default: ATTACK at 12 o'clock, DEFEND 3, HEAL 6, STATUS 9; move the cost coin, icon
   and slot chip into the gaps between). Each mark is a small die-cut badge on the burst edge: category glyph + its value,
   big enough to read at hand size (1x). A category the card does nothing for shows an empty / struck badge in the same
   spot. NOW / POWER cards: show what they do in the same system or say why not in the notes. Drop the row of tiny marks.
   Sheet: the nine cards, the three states, and a 1x hand strip.
2. Drop the composition-notebook marble behind the wheel. Use a plain dark ground (the game's combat background tone).
3. Our wedges = chaotic netrunner: DV8 paint stencil (make it as vivid and multicolor as the DV8 sheet,
   D:/rc_tmp/critic/dv8/dv8_sheet.png; less amber wash) PLUS grease pencil on the wedge: values and health hand-written
   or circled in pen, tally or scribble marks, a pen underline or arrow; small tags (AMP, VIR, ...) on our wedges are
   slap stickers. Paint + stickers + pen together.
4. Corp wedges = clean, crisp, clinical: flat precise plate, thin rules, a clean geometric / monospace corporate font for
   numbers and tags, no texture, no wobble; corp tags are printed labels, not stickers.
5. Keep from FW2: grease-pen forecast arcs through the hub, docked corp plate, hand fully on screen. Fix: the STATUS bug
   stencil reads as a spider (fewer legs / clearer bug), and calm the hub so arcs do not pile into a knot.

## Done when
Sheets in D:/rc_tmp/critic/fw3/: fw3_cards.png (FW2 | FW3 for two cards, then all), fw3_wheel.png (mock | pen on | pen
off, plus 1920x1080 frames), fw3_wedges.png (4 types x ours / corp at 3x, then on the wheel). FW1_NOTES "FW3" section
with the edge-position key and <= 5 questions with defaults. `QUICK=1 git commit` on art/fw1. Never run python with cwd
D:/rc_tmp; python only via script files.

## Stop when
2 h, or 40 min without progress, or a design answer you cannot take from the files -> HANDOFF with the question.
Report: RESULT block <= 15 lines: sheet paths, what changed, questions.
