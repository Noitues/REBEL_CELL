# FW7 — four-wedge round 7: real cyberpunk emblem rendering for the card leaves (concept round)

OPUS-BECAUSE: the designer rejected two rounds as "not cyberpunk" and "you didn't try very hard"; this round is about
rendering quality and taste (bevel, material, glow, composition), where Sonnet's flat-vector default is what failed.

Rules: docs/process/agent_rules/common.md, then combat.md (in your worktree D:/rc_art/fw1).
Base: worktree D:/rc_art/fw1, branch art/fw1 at 3d3401190 (FW6). Round tag: fw7. Generators: tools/art_pipeline/fourwedge/
(build_fw6.py, fw6_lib.js, fw6_cyber.js). FW6 sheets: D:/rc_tmp/critic/fw6/. Card text (READ-ONLY):
D:/Godot/rebel_cell/.claude/worktrees/four-wedge-proto-abf076/docs/handoff/fourwedge/CARD_FACE_TEXT.md.
**Designer's reference (study it closely): D:/rc_tmp/critic/fw7/designer_ref_emblems.jpg.**
Rulings: art-pass DECISIONS "2026-12-04 FW6 review" (designer's words + target) and the FW entries above it.
Owns: tools/art_pipeline/fourwedge/*, FW1_NOTES.md (add an FW7 section), renders in D:/rc_tmp/critic/fw7/.
Not: game code, scenes, content, rules, anything in D:/Godot/rebel_cell.

What the reference does that FW6 did not: every icon is a dimensional emblem: bevelled edges with a light top edge and
dark bottom edge, glossy enamel or brushed / chrome metal, a thick dark outer rim plus a white die-cut border, emissive
neon rim light and soft outer glow, inner detail (grip wraps, rivets, hazard stripes, circuit traces with pads), a dark
gunmetal hub disc with a bevelled ring behind the name. Rich, saturated, high-contrast on dark. Build that: layered SVG
(linear / radial gradients, inner shadows, specular highlights, feGaussianBlur glows, noise), not flat fills.

Shapes (designer's picks): ATTACK = a BUSTER SWORD (big, wide, notched blade, heavy guard, wrapped grip; from FW6 S3,
pushed further); DEFEND = the HEATER SHIELD of arrangement A (add a rim, boss / rivets, a panel line); STATUS = the S1
VIRUS ORB (spiked); HEAL = the S1 PATCH PLUS. Colours: ATTACK orange / amber (NOT red: red is reserved), DEFEND cyan,
HEAL mint / green, STATUS UV purple. Values stay big and readable on each emblem at 1x.

Items:
1. Four compositions from the reference, each with our shapes and our values (AMP, VIRUS, DRAIN, FOLLOW-UP at 2x + 1x
   strip): (1) D-pad: four emblems on the four arms of a cross round the hub, fixed directions; (3) sticker-bomb pile: the
   emblems as glossy vinyl stickers overlapping a bevelled hub, hazard-stripe accents; (5) circuit sigil: emblems wired to
   the hub by glowing circuit traces; (9) street-samurai emblem: sword across the hub, shield behind. Untouched category
   = no emblem. Same place per category within a composition.
2. Unique stickers in the same rendering: SPIKE = the S3 status symbol (spiked chip orb / star) as its sticker shape with
   "2 DMG"; RANGE = three wedges side by side, each slightly smaller left to right, with REACH +1. FOLLOW-UP big x2 / x3.
3. A 1x starter hand (AMP x3, RANGE x3, OVERCLOCK, SPIKE x2, one signature) in your best composition, on the dark ground
   (no notebook page this round, so the rendering is judged clean).

## Done when
D:/rc_tmp/critic/fw7/: fw7_compositions.png (side by side with the reference crop at top), fw7_unique.png, fw7_hand.png;
each readable shrunk to phone width (split if needed). Look at every render yourself and compare to the reference
before you hand back; iterate until it holds up next to it. FW1_NOTES "FW7": pick, <= 5 questions.
`QUICK=1 git commit` on art/fw1. Never run python with cwd D:/rc_tmp; python only via script files.

## Stop when
2 h, or 40 min without progress -> HANDOFF. Report: RESULT block <= 15 lines: sheet paths, pick, honest weak spots, questions.
